# Week 8 Task 3 – Sobel Image Reconstruction and Quantitative Verification

## Objective

Develop a Python-based image reconstruction and verification workflow to convert processed pixel data exported from Vivado XSim into PNG images, compare RTL-generated Sobel edge detection results against an independent C software reference, and produce visual and quantitative evidence for the final technical report.

## Development Environment

- Python 3.12.3
- Pillow 10.2.0
- Ubuntu through Windows Subsystem for Linux (WSL)
- Vivado XSim 2026.1
- FPGA target: Basys 3 (xc7a35tcpg236-1)

## Simulation Configuration

- Image dimensions: 320 × 240 pixels
- Total image positions: 76,800
- Algorithm: Four-stage Sobel edge detection with Manhattan magnitude
- Threshold: 50
- Scaled threshold: 400
- Inversion: Disabled
- Input image: Portland State University grayscale logo
- RTL-generated output pixels: 76,158

## Developed Programs

### txt_to_png.py

Reconstructs the original grayscale image, independent software reference image, nominal RTL image, and alignment-compensated RTL image.

The program validates input pixel counts, pixel intensity ranges, PNG dimensions, grayscale encoding, and lossless pixel storage. It also generates difference maps and performs pixel-by-pixel comparisons.

### create_sobel_comparison.py

Generates a six-panel comparison figure containing the original grayscale image, software reference, nominal RTL reconstruction, alignment-compensated RTL reconstruction, and both difference maps.

The generated figure has dimensions of 2060 × 1400 pixels with 300 DPI metadata and is intended for inclusion in the final technical report.

### sobel_image_metrics.py

Calculates pixel agreement, mean squared error (MSE), root mean squared error (RMSE), peak signal-to-noise ratio (PSNR), and hardware output coverage.

The program separately evaluates the complete reconstructed images and the actual exported RTL pixel stream.

## Generated Images

All image files are stored in `verification/results/images/`.

| Filename | Description |
|---|---|
| original_grayscale.png | Original grayscale input image |
| sobel_software.png | Independent C Sobel reference |
| sobel_rtl_nominal.png | Nominal RTL reconstruction |
| sobel_rtl_aligned.png | Diagnostic alignment-compensated reconstruction |
| sobel_difference_nominal.png | Nominal reconstruction mismatch map |
| sobel_difference_aligned.png | Alignment-compensated mismatch map |
| sobel_comparison.png | Six-panel technical report comparison figure |

## Quantitative Verification Results

| Metric | Nominal RTL | Alignment-compensated RTL |
|---|---:|---:|
| Compared pixels | 76,800 | 76,800 |
| Matching pixels | 71,594 | 76,800 |
| Mismatched pixels | 5,206 | 0 |
| Pixel agreement | 93.2214% | 100.0000% |
| MSE | 4407.814453 | 0 |
| RMSE | 66.391373 | 0 |
| PSNR | 11.6886 dB | Infinite |

The alignment-compensated reconstruction achieved exact agreement with the software reference for the current sample image.

## Independent Exported Pixel Verification

- Exported RTL pixels: 76,158
- Matching reference pixels at observed alignment: 76,158
- Pixel mismatches: 0
- Pixel agreement: 100%
- MSE: 0
- RMSE: 0
- PSNR: Infinite

These results exclude software-generated padding and demonstrate exact agreement between the exported RTL pixel values and the corresponding software reference values at the observed alignment.

## Hardware Output Coverage

| Measurement | Result |
|---|---:|
| Full image positions | 76,800 |
| RTL-generated pixels | 76,158 |
| Software-padded positions | 642 |
| Hardware output coverage | 99.1641% |
| Leading black padding | 322 |
| Trailing black padding | 320 |
| Omitted reference edge pixels | 0 |

## Technical Findings

The nominal RTL reconstruction contained 5,206 pixel mismatches despite appearing visually similar to the software reference.

The earlier pixel alignment investigation identified a one-pixel displacement consistent with the previously observed BRAM reader sequencing defect.

Applying the experimentally established alignment offset of 322 and inserting 642 black padding pixels produced exact agreement with the software reference for the current sample image.

The nominal difference map visually demonstrates the alignment discrepancies, while the alignment-compensated difference map contains no white mismatch pixels.

## Reproduction Instructions

Install Pillow if necessary:

    sudo apt install python3-pil

From the repository root, execute:

    python3 verification/txt_to_png.py
    python3 verification/create_sobel_comparison.py
    python3 verification/sobel_image_metrics.py

## Verification Evidence

The following logs are preserved in `verification/results/`:

- sobel_png_reconstruction.log
- sobel_comparison_figure.log
- sobel_image_metrics.log

## Remaining Hardware Limitations

- BRAM reader pixel sequencing correction remains pending.
- Border synchronization requires final integrated verification.
- Complete hardware-generated output coverage has not been achieved.
- Alignment compensation and black padding are diagnostic software operations, not hardware corrections.
- The observed reconstruction agreement applies to the current sample image and simulation configuration.
- Final end-to-end hardware acceptance remains pending.

## Conclusion

Week 8 Task 3 successfully established a complete image reconstruction, visualization, and quantitative verification workflow for the integrated Sobel edge-detection processor.

All six individual PNG images and the combined comparison figure were successfully generated and verified. The exported RTL pixels achieved 100% agreement with the independent software reference at the experimentally observed alignment.

The generated programs, images, metrics, and verification logs provide reproducible experimental evidence for the final technical report.

The original RTL output stream remains unchanged. No teammate hardware RTL modules were modified.

**Individual Task 3 verification result: PASS**

**Final hardware acceptance: Pending integration corrections.**
