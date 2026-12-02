
# Week 9-10 Task 2: Multi-Image Sobel Evaluation

## 1. Objective

The objective of this task was to evaluate the integrated
four-stage Sobel edge-detection pipeline using three distinct
320 x 240 grayscale images across multiple threshold settings.

The evaluation included independent software reference
comparisons, RTL simulation, pixel alignment verification,
image reconstruction, quantitative image quality analysis,
threshold sensitivity analysis, and processing performance
measurements.

All experiments were conducted in an isolated verification
workspace. No existing teammate RTL files were modified.

## 2. Experimental Environment

- Target FPGA: Digilent Basys 3
- FPGA device: XC7A35T
- Operating environment: Ubuntu 24.04 / WSL
- RTL simulator: Icarus Verilog 12.0
- Software compiler: GCC 13.3.0
- Python version: 3.12.3
- Image processing library: Pillow
- Simulated clock frequency: 100 MHz
- Clock period: 10 ns
- Image resolution: 320 x 240
- Pixel representation: 8-bit grayscale
- Pixels per input frame: 76,800

The experiments used the proposed BRAM reader correction
developed during Week 9-10 Task 1.

The correction remains experimental and requires team
approval and physical BRAM IP compatibility verification.

## 3. Experimental Test Images

Three distinct images were selected to evaluate different
edge-detection characteristics.

### 3.1 Portland State University Logo

The original project baseline image contains high-contrast
text, complex boundaries, curved edges, and diagonal edges.

All 76,800 original pixel values were independently verified
against the existing BRAM initialization data.

### 3.2 Geometric Shapes

A reproducible synthetic grayscale image containing:

- Rectangular objects
- A circular object
- A triangular object
- A diagonal line
- Objects with different intensity levels
- An object touching the image boundary

This image evaluates directional edges, curved boundaries,
contrast sensitivity, and boundary handling.

### 3.3 Grayscale Gradients

A synthetic image containing a gradually changing grayscale
background and lower-contrast geometric objects.

This image evaluates weak intensity transitions and the
suppression of low-magnitude edges.

## 4. Experimental Methodology

Each image was evaluated using three threshold settings:

| Threshold | Scaled threshold | Inversion |
|---:|---:|---:|
| 25 | 200 | Disabled |
| 50 | 400 | Disabled |
| 100 | 800 | Disabled |

A total of nine independent experimental configurations
were evaluated.

Inversion was held constant to isolate the effect of
threshold variation.

For each configuration:

1. Generate or retrieve the grayscale input image.
2. Convert the input image into BRAM-compatible memory data.
3. Execute the independent C Sobel reference model.
4. Execute the integrated Verilog simulation.
5. Verify BRAM reader sequencing and sliding-window behavior.
6. Verify border suppression and output pixel correctness.
7. Measure pipeline latency and throughput.
8. Export actual processed RTL pixel values.
9. Compare exported pixels against the C reference.
10. Reconstruct software and RTL output images.
11. Calculate quantitative image quality metrics.
12. Generate visual comparison figures.

## 5. Verification Programs

### generate_test_images.py

Generates three reproducible grayscale PNG images and
corresponding hexadecimal BRAM initialization files.

### tb_sobel_experiment.v

Extends the previously verified performance testbench with
processed RTL pixel export functionality.

The testbench retains integrated verification of reader
sequencing, sliding-window correctness, border handling,
pixel correctness, position alignment, and timing.

### analyze_experiments.py

Reconstructs software and RTL output images and calculates:

- Pixel agreement
- Matching and mismatched pixel counts
- Mean squared error (MSE)
- Root mean squared error (RMSE)
- Peak signal-to-noise ratio (PSNR)
- Detected edge pixel counts
- RTL output coverage
- Software-padded positions

Results are exported to a consolidated CSV file.

### create_report_figures.py

Generates three technical report comparison figures using
actual experimental image data.

Each figure contains twelve panels covering the original
grayscale image, C software reference, reconstructed RTL
output, and difference map at three threshold settings.

## 6. Quantitative Verification Results

| Image | Threshold | Edge pixels | RTL mismatches | RTL agreement |
|---|---:|---:|---:|---:|
| PSU logo | 25 | 10,911 | 0 | 100% |
| PSU logo | 50 | 8,453 | 0 | 100% |
| PSU logo | 100 | 4,327 | 0 | 100% |
| Geometric shapes | 25 | 3,547 | 0 | 100% |
| Geometric shapes | 50 | 2,665 | 0 | 100% |
| Geometric shapes | 100 | 1,576 | 0 | 100% |
| Grayscale gradients | 25 | 245 | 0 | 100% |
| Grayscale gradients | 50 | 0 | 0 | 100% |
| Grayscale gradients | 100 | 0 | 0 | 100% |

### Aggregate Verification Results

| Metric | Result |
|---|---:|
| Experimental images | 3 |
| Threshold configurations | 3 |
| Software experiments passed | 9/9 |
| RTL experiments passed | 9/9 |
| Software reference pixels | 691,200 |
| Exported RTL pixels compared | 685,422 |
| RTL pixel mismatches | 0 |
| Exported RTL pixel agreement | 100% |
| Reconstructed image mismatches | 0 |
| MSE | 0 |
| RMSE | 0 |
| PSNR | Infinite |
| RTL output coverage per frame | 99.1641% |
| Software-padded positions per frame | 642 |
| Total software-padded positions | 5,778 |

No diagnostic alignment shift was required.

The exported RTL pixels matched the independent software
reference at the established nominal starting index of 321.

## 7. Threshold Sensitivity Analysis

Increasing the threshold reduced the number of detected
edge pixels across all three experimental images.

### PSU Logo

The detected edge count decreased from 10,911 pixels at
threshold 25 to 4,327 pixels at threshold 100.

This corresponds to an approximately 60.34% reduction in
detected edge pixels.

Strong image boundaries remained visible at higher
threshold settings.

### Geometric Shapes

The detected edge count decreased from 3,547 pixels at
threshold 25 to 1,576 pixels at threshold 100.

This corresponds to an approximately 55.57% reduction.

Higher threshold settings suppressed weaker boundaries
while retaining stronger intensity transitions.

### Grayscale Gradients

A total of 245 edge pixels were detected at threshold 25.

Thresholds 50 and 100 produced zero detected edge pixels.

These results demonstrate the suppression of weak
intensity transitions at higher threshold settings.

The all-black output images are consistent with the
independent software reference and are not simulation
failures.

## 8. Pipeline Performance Evaluation

The integrated RTL pipeline produced consistent timing
measurements across all nine experimental configurations.

| Performance metric | Result |
|---|---:|
| Simulated clock frequency | 100 MHz |
| Input pixels per frame | 76,800 |
| Exported output pixels | 76,158 |
| Startup latency | 650 cycles |
| Startup latency time | 6.50 us |
| Window-to-output latency | 4 cycles |
| Window-to-output latency time | 40 ns |
| Inclusive processing duration | 76,808 cycles |
| Inclusive processing duration | 768.08 us |
| Output stream cycles | 76,158 |
| Output gap cycles | 0 |
| Steady-state throughput | 1 pixel/cycle |
| Simulated steady-state throughput | 100 MP/s |

The tested processing latency and steady-state throughput
remained independent of image content and threshold
configuration.

These measurements were obtained through behavioral RTL
simulation and do not establish physical FPGA timing
closure or maximum operating frequency.

## 9. Generated Experimental Images

The evaluation generated:

- Three original grayscale PNG images
- Three BRAM initialization files
- Nine software output PNG images
- Nine reconstructed RTL output PNG images
- Nine difference-map PNG images
- Three technical report comparison figures
- One consolidated quantitative metrics CSV file

The three report comparison figures are:

- psu_logo_comparison.png
- geometric_shapes_comparison.png
- grayscale_gradients_comparison.png

Each comparison figure has:

- Twelve image panels
- Dimensions of 2712 x 2050 pixels
- 300 DPI resolution metadata
- Threshold and scaled-threshold annotations
- Detected edge pixel counts
- Reconstructed image mismatch counts
- RTL output coverage disclosures

All reconstructed difference maps contain zero pixel
differences.

## 10. Frame Reconstruction and Output Coverage

The current streaming pipeline produces 76,158 processed
output pixels from a 76,800-pixel input frame.

The remaining 642 positions are reconstructed in software
using black padding:

- Leading padding: 321 pixels
- Trailing padding: 321 pixels

These omitted positions are located on the outer image
boundary and correspond to zero-valued reference pixels
under the tested boundary suppression policy.

Consequently, the reconstructed images achieve complete
agreement with the software reference.

However, the actual RTL-generated output coverage remains
99.1641%.

The software padding must not be interpreted as additional
pixels generated by the RTL implementation.

## 11. Remaining Limitations

- The experimental BRAM reader correction requires
  team approval before integration into the official RTL.

- Actual Vivado BRAM IP read latency remains unverified.

- The current streaming pipeline omits 642 outer-boundary
  positions per frame.

- Full-frame output reconstruction requires software
  padding or an agreed hardware boundary-handling method.

- Performance measurements were obtained through
  behavioral simulation at a modeled 100 MHz clock.

- Physical FPGA timing closure, VGA operation, and
  sustained continuous integrated processing remain
  outside the scope of these experiments.

- The three test images provide representative
  verification cases but do not establish correctness
  for every possible input image.

## 12. Conclusion

Week 9-10 Task 2 successfully evaluated the experimental
integrated Sobel pipeline across three distinct grayscale
images and three threshold settings.

All nine software experiments and all nine RTL experiments
passed.

A total of 685,422 actual exported RTL pixels were
independently compared against the C software reference
with zero mismatches.

The pipeline demonstrated consistent simulated processing
performance, correct threshold sensitivity, and complete
agreement for the exported RTL pixel stream.

Three technical report comparison figures and consolidated
quantitative results were generated to support the final
technical report.

The independently achievable objectives of Task 2 have
been completed.

Final system acceptance remains pending team integration
and physical FPGA verification.

No existing teammate RTL files were modified.
