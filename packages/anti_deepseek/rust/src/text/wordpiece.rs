use super::required;
use anyhow::{Context, Result, ensure};
use ort::session::ModelMetadata;
use tokenizers::{EncodeOptions, Tokenizer, TruncationParams};

pub(super) struct WordPiece {
    tokenizer: Tokenizer,
    length: usize,
}

impl WordPiece {
    pub(super) fn load(meta: &ModelMetadata<'_>) -> Result<Self> {
        ensure!(
            meta.custom("linear").is_none() && meta.custom("gates").is_none(),
            "unsupported hybrid"
        );
        let length: usize = required(meta, "length")?.parse()?;
        ensure!(
            (4..=128).contains(&length)
                && meta.custom("format").as_deref() == Some("anti-deepseek-wordpiece-v1"),
            "invalid tokenizer metadata"
        );
        let tokenizer = tokenizers::from_str(&required(meta, "tokenizer")?)
            .map_err(|_| anyhow::anyhow!("invalid tokenizer"))?;
        Ok(Self { tokenizer, length })
    }

    pub(super) fn encode(&self, raw: &str) -> Result<Vec<i64>> {
        let options = EncodeOptions::default()
            .without_padding()
            .with_truncation(TruncationParams::new(self.length))
            .with_add_special_tokens(true);
        let batch = self
            .tokenizer
            .encode(raw.chars().take(256).collect::<String>(), &options)
            .wait()
            .map_err(|_| anyhow::anyhow!("tokenization failed"))?;
        let ids = batch.first().context("missing tokens")?.ids();
        ensure!(ids.len() <= self.length, "unexpected token count");
        Ok(ids.iter().copied().map(i64::from).collect())
    }
}
