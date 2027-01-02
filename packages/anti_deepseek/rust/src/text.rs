//! Model metadata selects the tokenizer. Unknown or partially calibrated
//! exports must fail validation before they can replace a working model.
mod legacy;
mod wordpiece;

use anyhow::{Context, Result, bail, ensure};
use ort::{
    session::{ModelMetadata, Session},
    value::Tensor,
};
use serde::Serialize;
use std::collections::HashMap;
use wordpiece::WordPiece;

pub struct Text {
    graph: Session,
    encoder: Encoder,
}

enum Encoder {
    WordPiece(Box<WordPiece>),
    Sequence {
        vocabulary: HashMap<char, i64>,
        threshold: f64,
    },
    Personas(u32),
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Prediction {
    like_deep_seek: bool,
    score: f64,
    threshold: f64,
}
impl Prediction {
    fn new(score: f64, threshold: f64) -> Result<Self> {
        ensure!(
            score.is_finite() && threshold.is_finite(),
            "non-finite output"
        );
        Ok(Self {
            like_deep_seek: score >= threshold,
            score,
            threshold,
        })
    }
}

fn space(c: char) -> bool {
    (c.is_whitespace() && c != '\u{85}') || c == '\u{feff}'
}

fn required(meta: &ModelMetadata<'_>, key: &str) -> Result<String> {
    meta.custom(key).context("incomplete text metadata")
}
fn threshold(meta: &ModelMetadata<'_>, key: &str) -> Result<f64> {
    let value: f64 = required(meta, key)?.parse()?;
    ensure!(value.is_finite(), "invalid threshold");
    Ok(value)
}

impl Encoder {
    fn load(graph: &Session) -> Result<Self> {
        let meta = graph.metadata()?;
        let inputs = graph.inputs().iter().map(|x| x.name()).collect::<Vec<_>>();
        let format = meta.custom("format");
        match (format.as_deref(), inputs.as_slice()) {
            (Some("anti-deepseek-wordpiece-v1"), ["ids"]) => {
                Ok(Self::WordPiece(Box::new(WordPiece::load(&meta)?)))
            }
            (Some("anti-deepseek-sequence-v3"), ["ids"]) => {
                ensure!(
                    required(&meta, "head")? == "80" && required(&meta, "length")? == "128",
                    "invalid sequence shape"
                );
                let chars = required(&meta, "chars")?;
                let vocabulary: HashMap<_, _> = chars
                    .chars()
                    .enumerate()
                    .map(|(i, ch)| (ch, i as i64 + 5))
                    .collect();
                ensure!(
                    !chars.is_empty() && chars.chars().count() == vocabulary.len(),
                    "invalid vocabulary"
                );
                Ok(Self::Sequence {
                    vocabulary,
                    threshold: threshold(&meta, "threshold")?,
                })
            }
            (
                None,
                [
                    "feature_ids",
                    "feature_values",
                    "codepoints",
                    "length_direction",
                    "raw_length",
                ],
            ) => {
                let bins = required(&meta, "bins")?.parse::<u32>()?;
                ensure!(bins.is_power_of_two(), "invalid bins");
                Ok(Self::Personas(bins))
            }
            _ => bail!("unsupported model"),
        }
    }
}

impl Text {
    pub fn new(graph: Session) -> Result<Self> {
        let encoder = Encoder::load(&graph)?;
        Ok(Self { graph, encoder })
    }
    pub fn predict(&mut self, comment: &str, username: &str) -> Result<Prediction> {
        let raw = comment.trim_matches(space);
        ensure!(!raw.is_empty(), "empty comment");
        let (tokens, threshold) = match &self.encoder {
            Encoder::Personas(bins) => return legacy::predict(&mut self.graph, *bins, raw),
            Encoder::WordPiece(wordpiece) => wordpiece.encode(raw, username)?,
            Encoder::Sequence {
                vocabulary,
                threshold,
            } => (sequence(raw, vocabulary), *threshold),
        };
        let output = self
            .graph
            .run(ort::inputs!["ids"=>Tensor::from_array(([1,tokens.len()],tokens))?])?;
        let (_, scores) = output
            .get("score")
            .context("missing score")?
            .try_extract_tensor::<f32>()?;
        let &[score] = scores else {
            bail!("expected a single score")
        };
        Prediction::new(score.into(), threshold)
    }
}

fn sequence(raw: &str, vocab: &HashMap<char, i64>) -> Vec<i64> {
    let id = |ch| vocab.get(&ch).copied().unwrap_or(1);
    let mut ids = Vec::with_capacity(128);
    ids.push(2);
    let len = raw.chars().count();
    if len > 126 {
        ids.extend(raw.chars().take(80).map(id));
        ids.push(4);
        ids.extend(raw.chars().skip(len - 45).map(id));
    } else {
        ids.extend(raw.chars().map(id));
    }
    ids.push(3);
    ids.resize(128, 0);
    ids
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn head_and_tail_are_codepoints() {
        let vocab = HashMap::from([('甲', 5), ('🦀', 6)]);
        let short = sequence("甲🦀?", &vocab);
        assert_eq!(&short[..6], &[2, 5, 6, 1, 3, 0]);
        let long = sequence(&format!("{}乙{}", "甲".repeat(81), "🦀".repeat(45)), &vocab);
        assert_eq!(&long[80..83], &[5, 4, 6]);
        assert_eq!(&long[126..], &[6, 3]);
        assert_eq!(long.len(), 128);
    }
    #[test]
    fn whitespace_and_comparison_match_model_contract() {
        assert_eq!(
            "\u{feff}\u{3000}💬 \u{85}  ".trim_matches(space),
            "💬 \u{85}"
        );
        assert!(Prediction::new(-1., -1.).unwrap().like_deep_seek);
        assert!(Prediction::new(f64::NAN, 0.).is_err());
    }
}
