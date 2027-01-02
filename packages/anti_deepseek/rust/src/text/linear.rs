use anyhow::{Result, ensure};
use base64::{Engine, engine::general_purpose::STANDARD};
use indexmap::IndexMap;
use serde::Deserialize;
use std::collections::HashMap;

use regex::Regex;
use std::sync::LazyLock;
use unicode_normalization::UnicodeNormalization;

use super::space;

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
}

fn normalized(units: &[u16]) -> String {
    String::from_utf16_lossy(units)
        .nfkc()
        .collect::<String>()
        .to_lowercase()
}

fn window(units: &[u16], bins: u32, width: usize, counts: &mut IndexMap<u32, u32>) {
    static NAMES: LazyLock<Regex> =
        LazyLock::new(|| Regex::new("chatgpt|openai|deepseek|深度求索").unwrap());
    static CLEAN: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"[0-9]+|[ \t]+|\r\n?").unwrap());
    // The feature windows were cut in UTF-16. Preserve lone surrogate units
    // at either boundary when normalizing the complete Unicode inside.
    let first = usize::from(matches!(units.first(), Some(0xdc00..=0xdfff)));
    let last = units.len() - usize::from(matches!(units.last(), Some(0xd800..=0xdbff)));
    let text = normalized(&units[first..last]);
    let text = NAMES.replace_all(&text, "");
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
        for &unit in grams[i..].iter().take(width) {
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

fn features(raw: &str, bins: u32, width: usize) -> Features {
    let utf16: Vec<_> = raw.encode_utf16().collect();
    let mut counts = IndexMap::new();
    let chars = if utf16.len() <= 480 {
        window(&utf16, bins, width, &mut counts);
        normalized(&utf16)
    } else {
        let center = (utf16.len() - 160) / 2;
        let slices = [
            &utf16[..160],
            &utf16[center..center + 160],
            &utf16[utf16.len() - 160..],
        ];
        for slice in slices {
            window(slice, bins, width, &mut counts);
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
    }
}

#[derive(Deserialize)]
struct Folded {
    chars: String,
    scores: String,
}
#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Model {
    bins: u32,
    weights: String,
    scale: f64,
    bias: f64,
    #[serde(default)]
    length_prior: f64,
    max_ngram: Option<usize>,
    folded: Option<Folded>,
}

pub(super) struct Linear {
    bins: u32,
    width: usize,
    weights: Vec<u8>,
    lookup: HashMap<i64, f64>,
    bias: f64,
    scale: f64,
    prior: f64,
}
impl Linear {
    pub(super) fn load(bytes: &[u8]) -> Result<Self> {
        let m: Model = serde_json::from_slice(bytes)?;
        let weights = STANDARD.decode(m.weights)?;
        let width = m.max_ngram.unwrap_or(3);
        ensure!(
            m.bins.is_power_of_two()
                && weights.len() == m.bins as usize + MARKERS.len()
                && (1..=5).contains(&width),
            "invalid linear weights"
        );
        let mut lookup = HashMap::new();
        if let Some(table) = m.folded {
            let bytes = STANDARD.decode(table.scores)?;
            ensure!(
                bytes.len() == table.chars.chars().count() * 4,
                "invalid character table"
            );
            for (ch, chunk) in table.chars.chars().zip(bytes.chunks_exact(4)) {
                let value = f32::from_le_bytes(chunk.try_into()?);
                ensure!(value.is_finite(), "invalid character weight");
                lookup.insert(ch as i64, value.into());
            }
        }
        Ok(Self {
            bins: m.bins,
            width,
            weights,
            lookup,
            bias: m.bias,
            scale: m.scale,
            prior: m.length_prior,
        })
    }
    pub(super) fn score(&self, raw: &str) -> f64 {
        let f = features(raw, self.bins, self.width);
        let margin = f
            .ids
            .iter()
            .zip(f.weights)
            .map(|(&id, v)| f64::from(self.weights[id as usize] as i8) * v)
            .sum::<f64>();
        let mut hits = 0;
        let mut sum = 0.;
        for ch in f.chars {
            if let Some(value) = self.lookup.get(&ch) {
                sum += value;
                hits += 1;
            }
        }
        self.bias + self.scale * margin + sum / f64::from(hits.max(1)) + self.prior * f.direction
    }
}
