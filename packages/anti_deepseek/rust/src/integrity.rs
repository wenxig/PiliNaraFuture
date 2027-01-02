//! Verify a staged or previously installed file without loading the graph
//! or allocating memory proportional to its size.
use sha2::{Digest, Sha256};
use std::{
    ffi::c_char,
    fs::File,
    io::{self, ErrorKind, Read},
    panic::catch_unwind,
};

use super::string;

fn matches(path: &str, size: u64, expected: &str) -> io::Result<bool> {
    if size == 0 || expected.len() != 64 {
        return Ok(false);
    }
    let file = match File::open(path) {
        Ok(file) => file,
        Err(e) if e.kind() == ErrorKind::NotFound => return Ok(false),
        Err(e) => return Err(e),
    };
    let meta = file.metadata()?;
    if !meta.is_file() || meta.len() != size {
        return Ok(false);
    }
    let mut input = file.take(size.saturating_add(1));
    let mut block = vec![0u8; 64 * 1024];
    let mut digest = Sha256::new();
    let mut count = 0;
    loop {
        match input.read(&mut block) {
            Ok(0) => break,
            Ok(n) => {
                count += n as u64;
                digest.update(&block[..n]);
            }
            Err(e) if e.kind() == ErrorKind::Interrupted => continue,
            Err(e) => return Err(e),
        }
    }
    Ok(count == size && hex::encode(digest.finalize()) == expected)
}

/// 1 = complete and verified, 0 = missing or invalid, -1 = cannot read.
/// # Safety
/// Both pointers must reference live NUL-terminated UTF-8 for this call.
/// No pointers are retained. Run this blocking call on a worker isolate.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn pili_review_verify(
    path: *const c_char,
    size: u64,
    expected: *const c_char,
) -> i32 {
    catch_unwind(|| {
        // SAFETY: the caller keeps the two strings alive until we return.
        let (Ok(path), Ok(expected)) = (unsafe { string(path) }, unsafe { string(expected) })
        else {
            return -1;
        };
        matches(path, size, expected).map(i32::from).unwrap_or(-1)
    })
    .unwrap_or(-1)
}
