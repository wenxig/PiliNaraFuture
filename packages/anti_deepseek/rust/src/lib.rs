//! On-device comment models. Weights always come from the user's model store.
#![deny(unsafe_op_in_unsafe_fn)]

mod avatar;
mod integrity;
mod names;
mod text;

use anyhow::{Context, Result, bail, ensure};
use ort::{environment::Environment, session::Session, sys::OrtApiBase};
use std::{
    ffi::{CStr, CString, c_char, c_void},
    fs,
    panic::{AssertUnwindSafe, catch_unwind},
    path::Path,
    ptr,
    sync::OnceLock,
};

enum Detector {
    Text(text::Text),
    Username(names::Names),
    Image(avatar::Avatar),
}

static ENV: OnceLock<Option<Environment>> = OnceLock::new();

// The SDK loads the platform-specific runtime as a code asset. Ask for the
// oldest supported ABI so this Rust library is identical across targets.
unsafe fn runtime(base: &OrtApiBase) -> Result<&'static Environment> {
    let env = ENV.get_or_init(|| {
        // SAFETY: base comes from OrtGetApiBase in a process-lifetime asset.
        let table = unsafe { (base.GetApi)(ort::sys::ORT_API_VERSION).as_ref() }?;
        if !ort::set_api(table.clone()) {
            return None;
        }
        ort::init()
            .with_telemetry(false)
            .with_name("pili_review")
            .build()
            .ok()
    });
    env.as_ref().context("runtime unavailable")
}

fn load_graph(env: &Environment, bytes: &[u8]) -> ort::Result<Session> {
    Session::builder(env)?
        .with_intra_threads(2)?
        .with_inter_threads(1)?
        .with_intra_op_spinning(false)?
        .with_inter_op_spinning(false)?
        .with_log_level(ort::logging::LogLevel::Fatal)?
        .commit_from_memory(bytes)
}

impl Detector {
    fn new(env: &Environment, kind: u8, model: &Path, sidecar: &Path) -> Result<Self> {
        ensure!((1..=3).contains(&kind), "unexpected model");
        // Only self-contained graphs are accepted. Loading bytes, not a path,
        // prevents resolving external tensors next to downloaded weights.
        let bytes = fs::read(model)?;
        let graph = load_graph(env, &bytes)?;
        drop(bytes);
        Ok(match kind {
            1 => Self::Text(text::Text::new(graph)?),
            2 => Self::Username(names::Names::new(graph, sidecar)?),
            3 => Self::Image(avatar::Avatar::new(graph, sidecar)?),
            _ => bail!("unknown kind"),
        })
    }

    fn validate(&mut self) -> Result<()> {
        match self {
            Self::Text(model) => {
                model.predict("预热", "用户")?;
            }
            Self::Username(model) => {
                model.predict("用户")?;
            }
            Self::Image(model) => model.validate()?,
        }
        Ok(())
    }

    fn predict(&mut self, input: &str, name: &str) -> Result<CString> {
        let json = match self {
            Self::Text(model) => serde_json::to_vec(&model.predict(input, name)?)?,
            Self::Username(model) => serde_json::to_vec(&model.predict(input)?)?,
            Self::Image(model) => serde_json::to_vec(&model.predict(Path::new(input))?)?,
        };
        Ok(CString::new(json)?)
    }
}

// SAFETY: callers own a NUL-terminated buffer for the duration of the call.
unsafe fn string<'a>(input: *const c_char) -> Result<&'a str> {
    ensure!(!input.is_null(), "missing input");
    Ok(unsafe { CStr::from_ptr(input) }.to_str()?)
}

/// # Safety
/// Pass a live ORT API base, NUL-terminated paths (an empty second path is
/// allowed for text), and an exclusive output slot. Close a successful handle
/// exactly once. No caller buffer is retained. 1 = runtime, 2 = format.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn pili_review_open(
    base: *const OrtApiBase,
    kind: u8,
    model: *const c_char,
    sidecar: *const c_char,
    validate: bool,
    output: *mut *mut c_void,
) -> i32 {
    if base.is_null() || output.is_null() {
        return 1;
    }
    // SAFETY: the caller provided an exclusive slot and live pointers above.
    unsafe { *output = ptr::null_mut() };
    catch_unwind(|| {
        let Ok(env) = (unsafe { runtime(&*base) }) else {
            return 1;
        };
        let load = || -> Result<Detector> {
            let path = unsafe { string(model)? };
            let extra = unsafe { string(sidecar)? };
            let mut handle = Detector::new(env, kind, Path::new(path), Path::new(extra))?;
            if validate {
                handle.validate()?;
            }
            Ok(handle)
        };
        match load() {
            Ok(handle) => {
                unsafe { *output = Box::into_raw(Box::new(handle)).cast() };
                0
            }
            Err(_) => 2,
        }
    })
    .unwrap_or(2)
}

/// # Safety
/// The handle must be live and exclusively borrowed by this call. Both strings
/// must be valid NUL-terminated UTF-8. Release a non-null result once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn pili_review_predict(
    handle: *mut c_void,
    input: *const c_char,
    name: *const c_char,
) -> *mut c_char {
    let Some(detector) = (unsafe { handle.cast::<Detector>().as_mut() }) else {
        return ptr::null_mut();
    };
    catch_unwind(AssertUnwindSafe(|| -> Result<CString> {
        detector.predict(unsafe { string(input)? }, unsafe { string(name)? })
    }))
    .ok()
    .and_then(Result::ok)
    .map_or(ptr::null_mut(), CString::into_raw)
}

/// # Safety
/// The string must be null or a result from pili_review_predict, never freed before.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn pili_review_free(output: *mut c_char) {
    if !output.is_null() {
        drop(unsafe { CString::from_raw(output) });
    }
}

/// # Safety
/// A non-null handle must come from pili_review_open. No use after close.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn pili_review_close(handle: *mut c_void) {
    if !handle.is_null() {
        drop(unsafe { Box::from_raw(handle.cast::<Detector>()) });
    }
}
