
# ECE 351 - Week 9-10 Task 1
## Sobel Pipeline Verification and BRAM Sequencing Correction

**Author:** Alexander Freeman  
**Date:** November 29, 2026  
**Project:** FPGA-Based Sobel Edge Detection  
**Development Environment:** Ubuntu WSL, Icarus Verilog, Vivado  
**Target FPGA:** Basys 3  

## 1. Objective

Conduct independent verification of the integrated four-stage
Sobel edge-detection pipeline, investigate previously identified
integration defects, and evaluate proposed corrections against
the independent C software reference model.

All experimental RTL development was performed in an isolated
workspace outside the shared GitHub repository.

No original teammate RTL files were overwritten or modified.

## 2. Original Technical Problems

Week 8 verification identified the following limitations:

- One-pixel displacement in the BRAM output stream.
- Incorrect X and Y coordinate synchronization.
- Border flag synchronization errors.
- 5,206 nominal Sobel image pixel mismatches.
- Incomplete output coverage of the 320 x 240 image.

The original integrated pipeline generated 76,158 output
pixels out of 76,800 total image positions.

Diagnostic software alignment compensation previously produced
exact pixel agreement but did not correct the underlying RTL
sequencing defect.

## 3. Independent BRAM Reader Verification

A self-checking Verilog testbench, tb_bram_reader.v, was
developed to independently evaluate the original BRAM reader
using a single-cycle synchronous memory model.

The testbench verified:

- BRAM read address sequencing.
- Pixel value sequencing.
- Horizontal coordinate alignment.
- Vertical coordinate alignment.
- Border flag generation.
- Total input and output pixel counts.

### Original and Corrected Results

| Measurement | Original | Corrected |
|---|---:|---:|
| Expected pixels | 76,800 | 76,800 |
| Received pixels | 76,800 | 76,800 |
| BRAM read requests | 76,800 | 76,800 |
| Address errors | 0 | 0 |
| Pixel errors | 76,799 | 0 |
| X coordinate errors | 76,800 | 0 |
| Y coordinate errors | 240 | 0 |
| Border errors | 476 | 0 |
| Overall result | FAIL | PASS |

## 4. Experimental BRAM Reader Correction

The original BRAM reader contained an additional startup
valid delay that was incompatible with the single-cycle
synchronous BRAM simulation model.

An experimental corrected implementation was developed in
bram_reader_corrected.v.

The proposed correction:

- Synchronizes valid output with registered BRAM data.
- Preserves the first requested pixel.
- Prevents duplicate valid output during frame completion.
- Synchronizes X and Y coordinates with pixel data.
- Generates border flags from the aligned coordinates.
- Preserves the existing continuous-mode restart condition.

The original implementation remains preserved in
bram_reader_original.v.

The proposed correction requires confirmation against the
actual Vivado BRAM IP read latency before permanent adoption.

## 5. Continuous-Mode Verification

A second independent testbench, tb_bram_continuous.v,
verified three consecutive image frames.

| Measurement | Result |
|---|---:|
| Expected frames | 3 |
| Completed frames | 3 |
| Expected pixels | 230,400 |
| Received pixels | 230,400 |
| BRAM read requests | 230,400 |
| Address errors | 0 |
| Pixel errors | 0 |
| X coordinate errors | 0 |
| Y coordinate errors | 0 |
| Border errors | 0 |
| Valid timing errors | 0 |
| Frame completion errors | 0 |
| Overall result | PASS |

These results verify continuous operation of the corrected
BRAM reader under the behavioral memory model.

Continuous operation of the entire Sobel pipeline has not
yet been certified.

## 6. Integrated Sobel Pipeline Verification

The original and corrected BRAM reader implementations
were independently integrated with identical copies of
the existing Sobel processing modules.

Only the BRAM reader implementation was changed between
the two simulation experiments.

All other RTL modules, testbench procedures, image data,
and processing settings remained unchanged.

### Experimental Configuration

- Image: Portland State University logo.
- Image dimensions: 320 x 240.
- Total image positions: 76,800.
- Sobel threshold: 50.
- Pixel inversion: Disabled.
- Memory model: Single-cycle synchronous BRAM.

### Integrated Verification Results

| Measurement | Original | Corrected |
|---|---:|---:|
| Exported pixels | 76,158 | 76,158 |
| Black pixels | 67,705 | 67,705 |
| White pixels | 8,453 | 8,453 |
| Nominal mismatches | 5,206 | 0 |
| Nominal exported pixel agreement | 93.1642% | 100% |
| Best alignment offset | 322 | 321 |
| Relative pixel displacement | +1 | 0 |
| Invalid pixels | 0 | 0 |
| Valid timing errors | 0 | 0 |
| Missing output positions | 642 | 642 |

The corrected implementation eliminated all 5,206
previously observed nominal pixel mismatches for the
PSU sample image.

Empirical software alignment compensation was no longer
required for agreement at the expected starting index.

## 7. Downstream Window and Border Verification

The testbench tb_sobel_border_check.v independently
evaluated the corrected integrated Sobel pipeline.

| Measurement | Result |
|---|---:|
| Input pixels | 76,800 |
| Valid windows | 76,158 |
| Interior windows | 75,684 |
| Generated border windows | 474 |
| Output pixels | 76,158 |
| First center index | 321 |
| Last center index | 76,478 |
| Reader errors | 0 |
| Window errors | 0 |
| Border flag errors | 0 |
| Border clamp errors | 0 |
| Output pixel errors | 0 |
| Timing errors | 0 |
| Position errors | 0 |
| Overall result | PASS |

All generated interior windows and output pixels passed
the verification checks for the tested image.

No additional modifications to the existing line buffer,
sliding-window generator, datapath, or Sobel ALU were
required for this single-frame simulation.
A preliminary experimental frame-output formatter was created
but was not integrated or functionally verified. Further
formatter development was deferred pending team coordination.

The experimental formatter is excluded from this GitHub
verification package.
## 8. Remaining Frame Coverage Limitation

The current streaming architecture generates:

76,800 - (2 x 320) - 2 = 76,158 output pixels.

The remaining 642 positions are outer-boundary positions
under the verified nominal stream mapping.

| Coverage Measurement | Result |
|---|---:|
| Total image positions | 76,800 |
| Interior positions | 75,684 |
| Total border positions | 1,116 |
| Generated border positions | 474 |
| Missing border positions | 642 |
| RTL output coverage | 99.1641% |

All interior positions are accounted for in the verified
stream mapping.

The missing boundary positions must be addressed by the
final system architecture.

Potential solutions include explicit hardware border
generation or appropriate output-memory or VGA addressing.

No additional frame-output formatter was implemented as
part of this verification effort.

The final boundary-handling architecture requires team
coordination.

## 9. Verification Evidence

### Independent BRAM Verification

- bram_reader_original.v
- bram_reader_corrected.v
- tb_bram_reader.v
- tb_bram_continuous.v
- bram_reader_original_results.log
- bram_reader_corrected_results.log
- bram_reader_continuous_results.log
- bram_reader_correction.diff
- bram_reader_verification_comparison.diff

### Integrated Pipeline Verification

- compare_pipeline_alignment.py
- integration/testbench/tb_sobel_border_check.v
- integration/results/original/simulation.log
- integration/results/corrected/simulation.log
- integration/results/pipeline_alignment_comparison.log
- integration/results/border_check/border_verification.log

## 10. Remaining Week 9-10 Tasks

- Coordinate the verified BRAM correction with teammates.
- Confirm the actual Vivado BRAM IP read latency.
- Verify integrated threshold adjustment.
- Verify integrated pixel inversion.
- Measure complete pipeline latency and throughput.
- Evaluate at least three distinct 320 x 240 images.
- Perform experiments across multiple threshold settings.
- Generate final experimental comparison figures.
- Complete verification and performance report sections.
- Repeat verification using the final agreed RTL.
- Confirm final boundary handling and hardware operation.

## 11. Conclusion

Independent regression testing successfully reproduced
the original BRAM sequencing defect and demonstrated
the effectiveness of a proposed RTL correction.

The corrected reader passed both single-frame and
three-frame continuous-mode verification with zero errors.

Integrated Sobel simulation subsequently eliminated all
5,206 nominal pixel mismatches for the PSU sample image.

Downstream verification confirmed correct interior window
generation, border suppression, output pixel values,
and modeled pipeline timing for the tested configuration.

The experimental correction provides a validated candidate
for team review. Final system acceptance remains pending
hardware BRAM configuration confirmation, complete boundary
handling, additional functional testing, and verification
of the final integrated architecture.



## 12. Integrated Threshold and Inversion Verification

A configurable self-checking Verilog testbench,
tb_sobel_controls.v, was developed from the previously
verified downstream testbench.

Six integrated control configurations were evaluated
using the 320 x 240 PSU sample image and the independent
C Sobel reference model.

A preliminary experimental frame-output formatter was created
but was not integrated or functionally verified. Further
formatter development was deferred pending team coordination.

The experimental formatter is excluded from this GitHub
verification package.| Threshold | Inversion | Output Comparisons | Errors | Result |
|---:|---:|---:|---:|---|
| 50 | 0 | 76,158 | 0 | PASS |
| 0 | 0 | 76,158 | 0 | PASS |
| 100 | 0 | 76,158 | 0 | PASS |
| 255 | 0 | 76,158 | 0 | PASS |
| 50 | 1 | 76,158 | 0 | PASS |
| 100 | 1 | 76,158 | 0 | PASS |
| Total | | 456,948 | 0 | PASS |

All six configurations passed reader sequencing, window
generation, border synchronization, border suppression,
output pixel correctness, position alignment, and
valid timing verification.

Border suppression remained correct when inversion
was enabled.

Control settings were held constant throughout each
individual frame. Dynamic control changes during
processing were not evaluated.

## 13. Integrated Pipeline Performance Evaluation

An independent performance testbench,
tb_sobel_performance.v, was developed to measure
pipeline latency and output throughput.

### Experimental Configuration

- Image dimensions: 320 x 240
- Simulated clock frequency: 100 MHz
- Clock period: 10 ns
- Threshold: 50
- Inversion: Disabled
- Memory model: Single-cycle synchronous BRAM
- BRAM reader: Experimental corrected implementation

### Measured Clock Cycles

| Event | Clock Cycle |
|---|---:|
| First valid input | 5 |
| Last valid input | 76,804 |
| First valid window | 651 |
| Last valid window | 76,808 |
| First valid output | 655 |
| Last valid output | 76,812 |
| Frame done | 76,805 |

### Performance Results

| Measurement | Result |
|---|---:|
| Startup latency | 650 cycles |
| Startup latency time | 6.50 us |
| Input-to-first-window latency | 646 cycles |
| Window-to-output latency | 4 cycles |
| Window-to-output latency time | 40 ns |
| Input-to-last-output duration | 76,808 cycles |
| Inclusive frame processing duration | 768.08 us |
| Output stream duration | 761.58 us |
| Output gap cycles | 0 |
| Steady-state throughput | 1 pixel per cycle |
| Simulated steady-state throughput | 100 MP/s |
| Valid processed pixels | 76,158 |
| Output coverage | 99.1641% |
| Verification errors | 0 |
| Overall verification result | PASS |

The inclusive frame duration counts both the first
input cycle and the final output cycle. The elapsed
time between those two clock edges is 768.07 us.

The pipeline sustained one valid processed pixel per
clock cycle after the initial startup latency.

### Frame Completion Timing

The frame_done signal was observed at cycle 76,805,
while the final processed output arrived at cycle
76,812.

The downstream pipeline therefore requires seven
additional clock cycles after frame_done to deliver
its final processed pixel.

The final system architecture must account for this
pipeline drain interval when managing completed frames.

### Performance Limitations

These results were obtained through behavioral RTL
simulation at a modeled 100 MHz clock frequency.

They do not establish physical FPGA maximum operating
frequency, post-implementation timing closure, actual
VGA refresh rate, or sustained full-frame throughput
during continuous integrated operation.

The 642 omitted border positions remain a documented
system integration limitation.

## 14. Updated Verification Status

The independently achievable portions of Week 9-10
Task 1 have been substantially completed.

The experimental corrected pipeline has passed:

- Single-frame BRAM reader verification.
- Three-frame continuous BRAM reader verification.
- Integrated nominal pixel alignment verification.
- Interior sliding-window verification.
- Generated border synchronization and suppression.
- Six integrated threshold and inversion experiments.
- Integrated pipeline latency and throughput testing.

Final system acceptance remains pending confirmation
of the actual BRAM IP latency, agreed boundary handling,
and regression testing of the final team-approved RTL.

No original teammate RTL files were modified.
