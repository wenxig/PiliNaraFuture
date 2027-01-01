use super::{required, threshold};
use anyhow::{Context, Result, bail, ensure};
use ort::session::ModelMetadata;
use tokenizers::{EncodeOptions, Tokenizer, TruncationParams};

pub(super) struct WordPiece {
    tokenizer: Tokenizer,
    length: usize,
    normal: f64,
    short: f64,
    named: bool,
}

impl WordPiece {
    pub(super) fn load(meta: &ModelMetadata<'_>) -> Result<Self> {
        ensure!(
            meta.custom("linear").is_none() && meta.custom("gates").is_none(),
            "unsupported hybrid"
        );
        let length: usize = required(meta, "length")?.parse()?;
        let normal = threshold(meta, "threshold")?;
        let short = threshold(meta, "shortThreshold")?;
        ensure!(
            (4..=128).contains(&length) && short >= normal,
            "invalid calibration"
        );
        let named = match (
            meta.custom("usernameLimit").as_deref(),
            meta.custom("usernameSeparator").as_deref(),
        ) {
            (None, None) => false,
            (Some("16"), Some(": ")) => true,
            _ => bail!("unsupported username prefix"),
        };
        let tokenizer = tokenizers::from_str(&required(meta, "tokenizer")?)
            .map_err(|_| anyhow::anyhow!("invalid tokenizer"))?;
        Ok(Self {
            tokenizer,
            length,
            normal,
            short,
            named,
        })
    }

    fn ids(&self, value: String, special: bool) -> Result<Vec<i64>> {
        let options = EncodeOptions::default()
            .without_padding()
            .with_truncation(TruncationParams::new(self.length))
            .with_add_special_tokens(special);
        let batch = self
            .tokenizer
            .encode(value, &options)
            .wait()
            .map_err(|_| anyhow::anyhow!("tokenization failed"))?;
        let ids = batch.first().context("missing tokens")?.ids();
        ensure!(ids.len() <= self.length, "unexpected token count");
        Ok(ids.iter().copied().map(i64::from).collect())
    }

    pub(super) fn encode(&self, raw: &str, username: &str) -> Result<(Vec<i64>, f64)> {
        // Determine the short-comment threshold before tokenization and
        // independently of the optional sender prefix.
        let threshold = if raw.chars().nth(24).is_none() {
            self.short
        } else {
            self.normal
        };
        let mut ids = self.ids(raw.chars().take(256).collect(), true)?;
        if self.named {
            let name: String = username
                .trim_matches(|ch: char| ch.is_whitespace() || ('\u{1c}'..='\u{1f}').contains(&ch))
                .chars()
                .take(16)
                .collect();
            if !name.is_empty() {
                let prefix = self.ids(format!("{name}: "), false)?;
                if !prefix.is_empty() {
                    ids = prepend(&ids, &prefix, self.length)?;
                }
            }
        }
        ensure!(!ids.is_empty(), "empty token stream");
        Ok((ids, threshold))
    }
}

fn prepend(ids: &[i64], prefix: &[i64], length: usize) -> Result<Vec<i64>> {
    let [start, body @ .., end] = ids else {
        bail!("missing boundaries")
    };
    Ok(std::iter::once(start)
        .chain(prefix.iter().chain(body).take(length - 2))
        .chain([end])
        .copied()
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn prefix_cannot_replace_special_tokens() {
        assert_eq!(
            prepend(&[101, 4, 5, 102], &[7, 8], 5).unwrap(),
            [101, 7, 8, 4, 102]
        );
        assert_eq!(
            prepend(&[101, 102], &[7, 8, 9, 10], 4).unwrap(),
            [101, 7, 8, 102]
        );
        assert!(prepend(&[1], &[2], 4).is_err());
    }
}
