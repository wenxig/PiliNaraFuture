mod linear;
mod wordpiece;

use anyhow::{Context, Result, bail, ensure};
use ort::{
    session::{ModelMetadata, Session},
    value::Tensor,
};
use serde::Serialize;
use sha2::{Digest, Sha256};
use wordpiece::WordPiece;

pub struct Text {
    engine: Engine,
    threshold: f64,
}
enum Engine {
    Linear(linear::Linear),
    Neural(Session, Box<WordPiece>),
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

impl Text {
    pub fn load(env: &ort::environment::Environment, zip: &mut super::Bundle) -> Result<Self> {
        let paths: Vec<_> = zip
            .file_names()
            .filter(|p| {
                p.starts_with("models/text/")
                    && (p.ends_with("/compact.onnx") || p.ends_with("/style.json"))
            })
            .map(str::to_owned)
            .collect();
        let [path] = paths.as_slice() else {
            bail!("expected one text model")
        };
        let linear = path.ends_with(".json");
        let bytes = super::member(zip, path, if linear { 64 << 20 } else { 1800 << 20 })?;
        let digest = hex::encode(Sha256::digest(&bytes));
        let cuts: serde_json::Value = serde_json::from_slice(&super::member(
            zip,
            "inference/text_thresholds.json",
            1 << 20,
        )?)?;
        let threshold = cuts[&digest]["threshold"]
            .as_f64()
            .context("missing calibrated threshold")?;
        let engine = if linear {
            Engine::Linear(linear::Linear::load(&bytes)?)
        } else {
            let graph = super::load_graph(env, &bytes)?;
            let encoder = WordPiece::load(&graph.metadata()?)?;
            Engine::Neural(graph, Box::new(encoder))
        };
        Ok(Self { engine, threshold })
    }
    pub fn predict(&mut self, comment: &str) -> Result<Prediction> {
        let raw = comment.trim_matches(space);
        ensure!(!raw.is_empty(), "empty comment");
        let (graph, tokens) = match &mut self.engine {
            Engine::Linear(model) => return Prediction::new(model.score(raw), self.threshold),
            Engine::Neural(graph, encoder) => (graph, encoder.encode(raw)?),
        };
        let output =
            graph.run(ort::inputs!["ids"=>Tensor::from_array(([1,tokens.len()],tokens))?])?;
        let (_, scores) = output
            .get("score")
            .context("missing score")?
            .try_extract_tensor::<f32>()?;
        let &[score] = scores else {
            bail!("expected a single score")
        };
        Prediction::new(score.into(), self.threshold)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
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
