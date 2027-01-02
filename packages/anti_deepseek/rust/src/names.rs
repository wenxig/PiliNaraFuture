use anyhow::{Context, Result, ensure};
use caseless::Caseless;
use ort::{session::Session, value::Tensor};
use regex::Regex;
use serde::{Deserialize, Serialize};
use std::{fs, path::Path, sync::LazyLock};
use unicode_normalization::UnicodeNormalization;

#[derive(Deserialize)]
struct Features {
    grams: Vec<String>,
    labels: Vec<String>,
}

pub struct Names {
    graph: Session,
    features: Features,
}

#[derive(Serialize)]
pub struct Prediction<'a> {
    label: &'a str,
    username: &'a str,
}

fn normalize(input: &str) -> Result<String> {
    static RUN: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"[\s\x1c-\x1f]{2,}").unwrap());
    let name = input.nfkc().collect::<String>();
    let trimmed =
        name.trim_matches(|c: char| c.is_whitespace() || ('\u{1c}'..='\u{1f}').contains(&c));
    ensure!(!trimmed.is_empty(), "empty username");
    let folded = trimmed.chars().default_case_fold().collect::<String>();
    Ok(RUN.replace_all(&folded, " ").into_owned())
}

impl Names {
    pub fn new(graph: Session, path: &Path) -> Result<Self> {
        let features: Features = serde_json::from_slice(&fs::read(path)?)?;
        ensure!(
            !features.grams.is_empty()
                && features.grams.len() <= 65_536
                && features.grams.iter().all(|s| !s.is_empty())
                && features.labels.len() == 2
                && features.labels[0] != features.labels[1]
                && features
                    .labels
                    .iter()
                    .all(|s| s == "control" || s == "avatar_match"),
            "invalid name features"
        );
        Ok(Self { graph, features })
    }
    pub fn predict<'a>(&'a mut self, input: &'a str) -> Result<Prediction<'a>> {
        let text = normalize(input)?;
        let flags: Vec<bool> = self
            .features
            .grams
            .iter()
            .map(|gram| text.contains(gram))
            .collect();
        let output = self
            .graph
            .run(ort::inputs!["features"=>Tensor::from_array(([flags.len()],flags))?])?;
        ensure!(output.len() == 1, "unexpected name outputs");
        let index = usize::try_from(output[0].try_extract_scalar::<i64>()?)?;
        let label = self
            .features
            .labels
            .get(index)
            .context("invalid label index")?;
        Ok(Prediction {
            label,
            username: input,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn username_nfkc_then_full_case_fold() {
        assert_eq!(normalize(" \u{1c} Ａß \t  𝟟 鱼 ").unwrap(), "ass 7 鱼");
        assert!(normalize("\n　").is_err());
    }
}
