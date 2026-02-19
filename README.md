# SynthSR

This gear runs SynthSR, a deep learning–based tool for synthesizing high-resolution T1-weighted images from heterogeneous MRI inputs.

SynthSR is part of the SynthSeg framework (https://github.com/BBillot/SynthSeg) and is designed to produce standardized, 1 mm isotropic T1-weighted volumes from scans of varying contrast, resolution, and quality.

---

## Overview

[Usage](#usage)

[Inputs](#inputs)

[Outputs](#outputs)

[Cite](#cite)

---

## Summary

This gear takes a structural MRI volume (any contrast, any resolution) and generates:

- A synthesized 1 mm isotropic T1-weighted image
- Optionally, a brain mask
- Optional QC outputs (if enabled)

SynthSR harmonizes resolution and contrast across datasets, making it particularly useful for:

- Low-resolution scans
- Multi-site datasets
- Non-standard contrasts
- Clinical or ultra-low-field MRI data
- Preprocessing prior to segmentation or morphometry workflows

The output is suitable for downstream processing with FreeSurfer, recon-any, SynthSeg, or other structural pipelines.

---

## Inputs

- One 3D MRI volume (NIfTI format recommended)
- Any contrast (T1w, T2w, FLAIR, mixed contrast)
- Any voxel resolution
- Whole-brain coverage recommended

No prior skull-stripping is required.

---

## Outputs

Output filenames follow BIDS-style conventions based on the input filename.

For example, if the input file is:

sub-01_ses-01_T2w.nii.gz

The gear will generate:

- sub-01_ses-01_T2w_synthsr.nii.gz — Synthesized 1 mm T1-weighted image
- sub-01_ses-01_T2w_brainmask.nii.gz — Brain mask (if enabled)
- sub-01_ses-01_T2w_qc.csv — Quality control metrics (if enabled)

The synthesized image is:

- 1 mm isotropic resolution
- Bias-field corrected
- Intensity normalized
- Aligned to a canonical orientation

---

## Usage

This gear is intended to be run at the acquisition level.

Recommended input characteristics:

- Full brain coverage
- Minimal motion artifacts
- 3D acquisition preferred (2D inputs are supported but may yield lower fidelity)

Runtime depends on:
- Input resolution
- CPU vs GPU configuration
- Available memory

---

## Notes

- SynthSR performs contrast-agnostic super-resolution and synthesis.
- The output is not a simple interpolation — it is generated via a trained convolutional neural network.
- Extremely low SNR inputs may affect output quality.
- The synthesized image should be visually inspected before downstream analysis.

---

## Cite

If using SynthSR in published work, please cite:

Billot et al., SynthSR: A Generative AI Approach for MRI Super-Resolution and Contrast Harmonization.

And cite the SynthSeg repository:
https://github.com/BBillot/SynthSeg


### Classification

*Category:* analysis

*Gear Level:*

* [ ] Project
* [x] Subject
* [x] Session
* [ ] Acquisition
* [ ] Analysis

----

### Inputs

* api-key
  * **Name**: api-key
  * **Type**: object
  * **Optional**: true
  * **Classification**: api-key
  * **Description**: Flywheel API key.

### Config

* input
  * **Base**: file
  * **Description**: input file (usually isotropic reconstruction)
  * **Optional**: false

### Outputs
* output
  * **Base**: file
  * **Description**: super-resolved file 
  * **Optional**: false



#### Metadata

No metadata currently created by this gear

### Pre-requisites

- Three dimensional structural image

#### Prerequisite Gear Runs

This gear runs on BIDS-organized data. To have your data BIDS-ified, it is recommended
that you run, in the following order:

1. ***dcm2niix***
    * Level: Any
2. ***file-metadata-importer***
    * Level: Any
3. ***file-classifier***
    * Level: Any

#### Prerequisite

## Usage

This section provides a more detailed description of the gear, including not just WHAT
it does, but HOW it works in flywheel

### Description

This gear is run at either the `Subject` or the `Session` level. It downloads the data for that subject/session and then runs the
`recon-all-clinical` pipeline on it.

After the pipeline is run, the output folder is zipped and saved into the analysis
container.


#### File Specifications

This section contains specifications on any input files that the gear may need

### Workflow

A picture and description of the workflow

```mermaid
  graph LR;
    A[T2w]:::input --> FW;
    FW((file-classifier)):::gear --> D2N;
    D2N((dcm2niix)):::gear --> MRR;
    MRR((recon)):::gear --> SynthSR;
    SynthSR((freesurfer)):::gear --> ANA;
    ANA[Analysis]:::container;
    
    classDef container fill:#57d,color:#fff
    classDef input fill:#7a9,color:#fff
    classDef gear fill:#659,color:#fff
```

Description of workflow

1. Upload data to container
2. Prepare data by running the following gears:
   1. file classifier
   2. dcm2niix
   3. Multi-Resolution Reconstruction (MRR) {for Hyperfine Swoop data}
3. Run the SynthSR gear
4. Output data is saved in the acquisition container

### Use Cases

## FAQ

[FAQ.md](FAQ.md)

## Contributing

[For more information about how to get started contributing to that gear,
checkout [CONTRIBUTING.md](CONTRIBUTING.md).]
