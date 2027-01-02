//! Feature contract for the published v1.3 graph. Scoring and calibrated
//! thresholds live in text-personas.onnx, never in the app binary.
use anyhow::{Context, Result, ensure};
use indexmap::IndexMap;
use ort::{session::Session, value::Tensor};
use regex::Regex;
use std::sync::LazyLock;
use unicode_normalization::UnicodeNormalization;

use super::{Prediction, space};

const MARKERS: [&str; 24] = [
    "首先",
    "其次",
    "最后",
    "总之",
    "因此",
    "例如",
    "举个例子",
    "建议",
    "你可以",
    "如果你",
    "简单来说",
    "取决于",
    "需要注意",
    "具体",
    "通常",
    "其实",
    "可能",
    "我觉得",
    "一般来说",
    "当然",
    "更适合",
    "换句话说",
    "比如",
    "总结",
];

struct Features {
    ids: Vec<i64>,
    weights: Vec<f64>,
    chars: Vec<i64>,
    direction: f64,
    length: i64,
}

fn normalized(units: &[u16]) -> String {
    String::from_utf16_lossy(units)
        .nfkc()
        .collect::<String>()
        .to_lowercase()
}

fn window(units: &[u16], bins: u32, counts: &mut IndexMap<u32, u32>) {
    static CLEAN: LazyLock<Regex> = LazyLock::new(|| {
        Regex::new(r"chatgpt|openai|deepseek|深度求索|[0-9]+|[ \t]+|\r\n?").unwrap()
    });
    // The feature windows were cut in UTF-16. Preserve lone surrogate units
    // at either boundary when normalizing the complete Unicode inside.
    let first = usize::from(matches!(units.first(), Some(0xdc00..=0xdfff)));
    let last = units.len() - usize::from(matches!(units.last(), Some(0xd800..=0xdbff)));
    let text = normalized(&units[first..last]);
    let clean = CLEAN.replace_all(&text, |parts: &regex::Captures<'_>| {
        match parts[0].as_bytes()[0] {
            b'0'..=b'9' => "0",
            b'\t' | b' ' => " ",
            b'\r' => "\n",
            _ => "",
        }
    });
    let mut body = clean.as_ref();
    if first == 0 {
        body = body.trim_start_matches(space);
    }
    if last == units.len() {
        body = body.trim_end_matches(space);
    }
    let grams: Vec<_> = units[..first]
        .iter()
        .copied()
        .chain(body.encode_utf16())
        .chain(units[last..].iter().copied())
        .collect();
    for i in 0..grams.len() {
        let mut hash = 2_166_136_261_u32;
        for &unit in grams[i..].iter().take(3) {
            hash = (hash ^ u32::from(unit)).wrapping_mul(16_777_619);
            *counts.entry(hash & (bins - 1)).or_default() += 1;
        }
    }
    for (i, key) in MARKERS.iter().enumerate() {
        if body.contains(key) {
            counts.insert(bins + i as u32, 3);
        }
    }
}

fn features(raw: &str, bins: u32) -> Features {
    let utf16: Vec<_> = raw.encode_utf16().collect();
    let mut counts = IndexMap::new();
    let chars = if utf16.len() <= 480 {
        window(&utf16, bins, &mut counts);
        normalized(&utf16)
    } else {
        let center = (utf16.len() - 160) / 2;
        let slices = [
            &utf16[..160],
            &utf16[center..center + 160],
            &utf16[utf16.len() - 160..],
        ];
        for slice in slices {
            window(slice, bins, &mut counts);
        }
        normalized(&slices.concat())
    };
    let (ids, mut weights): (Vec<_>, Vec<_>) = counts
        .into_iter()
        .map(|(key, n)| (i64::from(key), f64::from(n).ln_1p()))
        .unzip();
    let norm = weights.iter().map(|n| n * n).sum::<f64>().sqrt();
    for w in &mut weights {
        *w /= norm;
    }
    let visible = raw.chars().filter(|&ch| !space(ch)).take(16).count() as i32;
    Features {
        ids,
        weights,
        chars: chars.chars().map(|ch| ch as i64).collect(),
        direction: f64::from((visible - 15).signum()),
        length: raw.chars().count() as i64,
    }
}

pub(super) fn predict(session: &mut Session, bins: u32, raw: &str) -> Result<Prediction> {
    let f = features(raw, bins);
    let scalar: [i64; 0] = [];
    let result = session.run(ort::inputs! {
        "feature_ids"=>Tensor::from_array(([f.ids.len()],f.ids))?,
        "feature_values"=>Tensor::from_array(([f.weights.len()],f.weights))?,
        "codepoints"=>Tensor::from_array(([f.chars.len()],f.chars))?,
        "length_direction"=>Tensor::from_array((scalar,vec![f.direction]))?,
        "raw_length"=>Tensor::from_array((scalar,vec![f.length]))?,
    })?;
    let read = |key: &str| -> Result<f64> {
        Ok(result
            .get(key)
            .context("missing v3 output")?
            .try_extract_scalar::<f64>()?)
    };
    let value = Prediction::new(read("score")?, read("threshold")?)?;
    ensure!(
        result
            .get("like_deep_seek")
            .context("missing label")?
            .try_extract_scalar::<bool>()?
            == value.like_deep_seek,
        "inconsistent v3 label"
    );
    Ok(value)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn raw_length_precedes_nfkc_and_window_sampling() {
        let s = format!("{}😀 {}", "甲".repeat(159), "ﬃ".repeat(330));
        let f = features(&s, 4096);
        assert_eq!(f.length, 491);
        assert!(f.chars.contains(&0xfffd));
        assert!(f.chars.len() > 480);
        assert_eq!(f.direction, 1.);
        assert!((f.weights.iter().map(|n| n * n).sum::<f64>() - 1.).abs() < 1e-12);
    }
    #[test]
    fn clean_may_have_no_grams() {
        let f = features("DeepSeek", 1024);
        assert!(f.ids.is_empty() && f.weights.is_empty());
        assert_eq!(f.chars.len(), 8);
    }
}
