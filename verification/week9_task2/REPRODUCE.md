
# Week 9-10 Task 2 - Reproduction Guide

## 1. Required Software

- Ubuntu 24.04 / WSL
- Icarus Verilog 12.0
- GCC 13.3.0
- Python 3.12.3
- Python Pillow library
- DejaVu fonts

Required Ubuntu packages can be installed using:

```bash
sudo apt install iverilog gcc python3 python3-pil fonts-dejavu-core
```

## 2. Source Version

The experiments extend the verification infrastructure
developed during Week 9-10 Task 1.

Original RTL baseline commit:

242af4bf27829202214a029901fdd0b22767e0ff

Week 9-10 Task 1 verification commit:

3c9c103

The proposed BRAM reader correction is obtained from:

verification/week9_task1/proposed_corrections/
bram_reader_corrected.v.txt

The official teammate RTL must not be overwritten.

## 3. Experimental Configuration

- Image dimensions: 320 x 240
- Input pixels: 76,800 per frame
- Pixel depth: 8 bits
- Simulated clock frequency: 100 MHz
- Threshold settings: 25, 50, 100
- Inversion: disabled
- Nominal output starting index: 321
- Expected RTL output pixels: 76,158 per frame

Three experimental images are evaluated:

- psu_logo
- geometric_shapes
- grayscale_gradients

Nine experimental configurations are evaluated in total.

## 4. Prepare an Isolated Workspace

Follow Section 4 of:

verification/week9_task1/REPRODUCE.md

This retrieves the pinned baseline RTL, simulation
dependencies, reference data, independent C reference
model, and experimental BRAM reader correction.

Use a fresh experimental workspace.

After completing the Task 1 workspace preparation,
the REPO and WORK shell variables must identify the
shared repository and isolated workspace respectively.

The following commands assume the Task 2 package has
been uploaded to verification/week9_task2/.

```bash
TASK2="$REPO/verification/week9_task2"

cd "$WORK"

mkdir -p task2/{images,scripts,results,figures}

cp "$TASK2/scripts/"*.py task2/scripts/

cp "$TASK2/scripts/tb_sobel_experiment.v" \
task2/scripts/
```

## 5. Generate the Experimental Images

```bash
cd "$WORK"

python3 task2/scripts/generate_test_images.py

wc -l task2/images/*.mem

file task2/images/*.png
```

Expected results:

- Three PNG images
- Three hexadecimal memory files
- 76,800 pixels per image
- 230,400 total input pixels

## 6. Compile the Independent C Reference

```bash
cd "$WORK"

gcc -std=c11 -Wall -Wextra -Wpedantic \
sobel_reference.c -o sobel_reference

./sobel_reference
```

Expected result: 16 software unit tests passed.

## 7. Compile the RTL Experiment Testbench

```bash
cd "$WORK"

iverilog -g2012 -Wall \
-s tb_sobel_experiment \
-o task2/scripts/sobel_experiment.vvp \
bram_reader_corrected.v \
integration/rtl/*.v \
integration/testbench/bram_image_sim.v \
task2/scripts/tb_sobel_experiment.v
```

The testbench includes downstream verification,
performance measurements, and RTL pixel export.

## 8. Execute All Nine Experiments

The experiment directory name below is deliberately
retained because the image analysis program expects
this directory name.

Run these commands only inside a fresh isolated
workspace.

```bash
(
    set -euo pipefail

    cd "$WORK"

    RESULTS="$WORK/task2/results/experiment.RDXrWC"

    mkdir "$RESULTS"

    for IMAGE in psu_logo geometric_shapes grayscale_gradients
    do
        for THRESHOLD in 25 50 100
        do
            CASE="$RESULTS/${IMAGE}_t${THRESHOLD}"

            mkdir "$CASE"

            cp "$WORK/task2/images/$IMAGE.mem" \
            "$CASE/image_data.mem"

            cd "$CASE"

            "$WORK/sobel_reference" \
            image_data.mem sobel_expected.txt \
            "$THRESHOLD" 0 \
            | tee reference.log

            grep -q "^RESULT: PASS" reference.log

            test "$(wc -l < sobel_expected.txt)" \
            -eq 76800

            vvp "$WORK/task2/scripts/sobel_experiment.vvp" \
            +THRESHOLD="$THRESHOLD" \
            +INVERT=0 \
            | tee simulation.log

            grep -q "DOWNSTREAM RESULT: PASS" \
            simulation.log

            test "$(wc -l < rtl_output.txt)" \
            -eq 76158
        done
    done

    echo "ALL NINE EXPERIMENTS PASSED"
)
```

## 9. Reconstruct and Analyze the Output Images

```bash
cd "$WORK"

python3 task2/scripts/analyze_experiments.py
```

Expected results:

- Nine experiments analyzed
- Twenty-seven PNG files generated
- 685,422 exported RTL pixels compared
- Zero RTL pixel mismatches
- Zero reconstructed image mismatches
- One quantitative metrics CSV file

## 10. Generate Technical Report Figures

```bash
cd "$WORK"

python3 task2/scripts/create_report_figures.py
```

Expected results:

- Three comparison figures
- Twelve panels per figure
- Thirty-six total panels
- Figure dimensions of 2712 x 2050
- Resolution metadata of 300 DPI

The figure generation program expects exactly one
analysis directory containing the metrics CSV file.

## 11. Expected Performance Results

| Measurement | Expected result |
|---|---:|
| Startup latency | 650 cycles |
| Window-to-output latency | 4 cycles |
| Inclusive processing duration | 76,808 cycles |
| Output gap cycles | 0 |
| Steady-state throughput | 1 pixel/cycle |
| Exported RTL agreement | 100% |
| RTL output coverage | 99.1641% |

## 12. Verification Limitations

The current pipeline omits 642 boundary positions
per frame.

The reconstructed images contain software-generated
black padding at these positions.

No diagnostic alignment compensation was required.

All performance measurements are behavioral RTL
simulation results rather than physical FPGA
measurements.

The experimental BRAM reader correction remains
subject to team approval and physical BRAM IP
compatibility verification.

This guide consolidates the commands used during
the successful Task 2 experiments. The consolidated
procedure has not been independently rerun from
a fresh workspace.

No existing teammate RTL files were modified.
