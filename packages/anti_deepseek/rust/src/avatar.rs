//! Single-image CLIP classifier. Reuse one input tensor across the whole
//! image and four overlapping crops, then calibrate the strongest response.
use anyhow::{Context, Result, ensure};
use image::{
    DynamicImage, ImageDecoder, ImageReader, Limits, Rgb, RgbImage,
    imageops::{self, FilterType::CatmullRom},
};
use ndarray::{Array0, Array1, Array2};
use ndarray_npy::NpzReader;
use ort::{session::Session, value::TensorRef};
use serde::Serialize;
use std::{io::Cursor, path::Path};

const N: usize = 224;
const DIM: usize = 512;
const MEAN: [f32; 3] = [0.48145466, 0.4578275, 0.40821073];
const STD: [f32; 3] = [0.26862954, 0.2613026, 0.2757771];

pub struct Avatar {
    graph: Session,
    anchors: Array2<f32>,
    weights: Array1<f64>,
    bias: f64,
    slope: f64,
    offset: f64,
    pixels: Vec<f32>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Prediction {
    contains_character: bool,
    present: f64,
    absent: f64,
}

fn load(path: &Path) -> Result<RgbImage> {
    let mut reader = ImageReader::open(path)?.with_guessed_format()?;
    let mut limits = Limits::default();
    limits.max_image_width = Some(8192);
    limits.max_image_height = Some(8192);
    limits.max_alloc = Some(64 * 1024 * 1024);
    reader.limits(limits);
    let mut decoder = reader.into_decoder()?;
    let orientation = decoder.orientation()?;
    let mut image = DynamicImage::from_decoder(decoder)?;
    image.apply_orientation(orientation);
    let rgba = image.into_rgba8();
    let rgb = RgbImage::from_fn(rgba.width(), rgba.height(), |x, y| {
        let p = rgba.get_pixel(x, y);
        let a = u32::from(p[3]);
        Rgb(std::array::from_fn(|i| {
            ((u32::from(p[i]) * a + 255 * (255 - a) + 127) / 255) as u8
        }))
    });
    Ok(imageops::resize(&rgb, N as u32, N as u32, CatmullRom))
}

impl Avatar {
    pub fn new(graph: Session, bytes: Vec<u8>) -> Result<Self> {
        let mut data = NpzReader::new(Cursor::new(bytes))?;
        let anchors: Array2<f32> = data.by_name("anchors")?;
        let weights: Array1<f64> = data.by_name("weight")?;
        ensure!(
            anchors.ncols() == DIM
                && weights.len() == DIM + anchors.nrows()
                && anchors.iter().all(|v| v.is_finite())
                && weights.iter().all(|v| v.is_finite()),
            "invalid classifier"
        );
        let mut scalar = |key: &str| -> Result<f64> {
            let a: Array0<f64> = data.by_name(key)?;
            let n = a.into_scalar();
            ensure!(n.is_finite(), "invalid constant");
            Ok(n)
        };
        Ok(Self {
            graph,
            anchors,
            weights,
            bias: scalar("bias")?,
            slope: scalar("slope")?,
            offset: scalar("offset")?,
            pixels: vec![0.; 3 * N * N],
        })
    }

    fn score(&mut self, img: &RgbImage) -> Result<f64> {
        for (i, pixel) in img.pixels().enumerate() {
            for c in 0..3 {
                self.pixels[c * N * N + i] = (f32::from(pixel[c]) / 255. - MEAN[c]) / STD[c];
            }
        }
        let tensor = TensorRef::from_array_view(([1, 3, N, N], self.pixels.as_slice()))?;
        let output = self.graph.run(ort::inputs!["pixel_values"=>tensor])?;
        let (shape, vector) = output
            .get("image_embeds")
            .context("missing embedding")?
            .try_extract_tensor::<f32>()?;
        ensure!(shape.as_ref() == [1, DIM as i64], "invalid embedding shape");
        let norm = vector.iter().map(|x| x * x).sum::<f32>().sqrt();
        ensure!(norm.is_finite() && norm > 0., "invalid embedding");
        let unit: [f32; DIM] = std::array::from_fn(|i| vector[i] / norm);
        let similarity = self
            .anchors
            .rows()
            .into_iter()
            .map(|row| 4. * row.iter().zip(&unit).map(|(a, v)| a * v).sum::<f32>());
        let score = self.bias
            + unit
                .into_iter()
                .chain(similarity)
                .zip(&self.weights)
                .map(|(x, w)| f64::from(x) * w)
                .sum::<f64>();
        ensure!(score.is_finite(), "invalid image score");
        Ok(score)
    }

    pub fn validate(&mut self) -> Result<()> {
        self.score(&RgbImage::from_pixel(N as u32, N as u32, Rgb([255; 3])))?;
        Ok(())
    }

    pub fn predict(&mut self, path: &Path) -> Result<Prediction> {
        let whole = load(path)?;
        let mut best = self.score(&whole)?;
        for (x, y) in [(0, 0), (88, 0), (0, 88), (88, 88)] {
            let tile = imageops::crop_imm(&whole, x, y, 136, 136);
            let scaled = imageops::resize(&*tile, N as u32, N as u32, CatmullRom);
            best = best.max(self.score(&scaled)?);
        }
        let logit = best * self.slope + self.offset;
        ensure!(logit.is_finite(), "invalid calibration");
        let present = 1. / (1. + (-logit.clamp(-60., 60.)).exp());
        Ok(Prediction {
            contains_character: present >= 0.5,
            present,
            absent: 1. - present,
        })
    }
}
