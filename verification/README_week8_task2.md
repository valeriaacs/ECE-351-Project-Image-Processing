# Week 8 Task 2 – Sobel Pixel Export and Alignment Verification

## Objective

Develop and verify processed pixel-export functionality for the integrated four-stage Sobel edge-detection pipeline using Vivado XSim and Verilog's `$fwrite` function.

## Completed Work

- Developed an independent C Sobel software reference model.
- Passed all 16 software unit tests.
- Generated a complete 76,800-pixel software reference image.
- Executed Jose's Sobel ALU testbench with 16 successful RTL tests.
- Generated 1,024 independent C-based verification vectors.
- Completed 1,024 Sobel magnitude comparisons and 1,024 output pixel comparisons with zero errors.
- Integrated the official `top_image_processor.v` module.
- Developed `tb_top_pixel_export.v` to export valid processed pixels.
- Successfully generated and validated `output_image.txt`.
- Developed `check_sobel_alignment.py` to evaluate pixel ordering and alignment.

## Simulation Configuration

- Simulator: Vivado XSim 2026.1
- FPGA target: xc7a35tcpg236-1
- Image dimensions: 320 × 240
- Simulation clock: 100 MHz
- Algorithm: Four-stage Sobel with Manhattan magnitude
- Threshold: 50
- Scaled threshold: 400
- Inversion: Disabled
- Memory: Behavioral BRAM simulation model

## Pixel Export Results

| Measurement | Result |
|---|---:|
| Original image pixels | 76,800 |
| Valid windows | 76,158 |
| Exported pixels | 76,158 |
| Black pixels | 67,705 |
| White pixels | 8,453 |
| Invalid pixels | 0 |
| Valid timing errors | 0 |
| Missing output positions | 642 |

Export verification result: **PASS**

## Software-to-RTL Alignment Results

| Starting index | Relative shift | Pixel mismatches |
|---|---:|---:|
| 318 | -3 | 11,446 |
| 319 | -2 | 10,938 |
| 320 | -1 | 9,356 |
| 321 | 0 | 5,206 |
| 322 | +1 | 0 |
| 323 | +2 | 5,206 |
| 324 | +3 | 9,356 |

Nominal pixel agreement: 93.1642%

Pixel agreement at offset 322: 100%

All 76,158 exported RTL pixels matched the independent software reference at the observed shifted alignment.

## Technical Findings

The integrated Sobel processor successfully generated and exported binary edge-detected pixel values with no invalid values or valid-signal timing errors.

Both software and RTL produced exactly 8,453 white edge pixels.

The pixel alignment diagnostics confirmed a one-pixel displacement consistent with the previously identified BRAM reader sequencing defect.

For the current sample image, diagnostic reconstruction requires 322 leading black pixels and 320 trailing black pixels. All omitted reference positions are black for this image.

This reconstruction method compensates for the observed displacement and does not constitute a hardware correction or establish correctness for other images.

## Remaining Integration Issues

- Correct BRAM reader pixel and coordinate synchronization.
- Verify border synchronization during pipeline draining.
- Establish correct full-frame output coverage.
- Repeat integrated verification after RTL corrections.
- Verify additional images, thresholds, and inversion settings.

## Conclusion

Week 8 Task 2 successfully established processed Sobel pixel-export functionality and confirmed exact agreement between the exported pixel values and the independent software reference at the observed shifted alignment.

The original exported pixel stream remains unchanged. Final end-to-end system acceptance remains pending hardware sequencing corrections and full-frame verification.

No teammate hardware RTL modules were modified.


## Portable Simulation Verification

The machine-specific Windows file path was removed from `tb_sobel_reference.v`. The testbench now accesses `sobel_test_vectors.txt` using a relative path.

To reproduce the independent verification in Vivado:

1. Import Jose's Sobel `edge_threshold_alu.v` as a design source.
2. Import `tb_sobel_reference.v` as a simulation source.
3. Import `sobel_test_vectors.txt` as a simulation text file and ensure it is available in the XSim working directory.
4. Set `tb_sobel_reference` as the simulation top.
5. Launch behavioral simulation and execute `run all`.

The portable testbench was successfully retested with the following results:

- Input vectors: 1,024
- Magnitude comparisons: 1,024
- Output pixel comparisons: 1,024
- Magnitude errors: 0
- Pixel errors: 0
- Valid timing errors: 0
- Invalid pixel errors: 0
- Total errors: 0
- Simulation duration: 11,016 ns
- Overall result: PASS

The updated simulation evidence is preserved in `verification/results/sobel_portable_verification.log`.
