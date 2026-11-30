
# Week 9-10 Task 1 - Verification Reproduction Guide

## 1. Verification Environment

- Ubuntu 24.04 / WSL
- Icarus Verilog 12.0
- Python 3.12.3
- GCC 13.3.0
- Target FPGA: Basys 3
- Simulated clock frequency: 100 MHz
- Image dimensions: 320 x 240

## 2. Verified Source Version

All original RTL dependencies and baseline image data
were compared byte-for-byte against Git commit:

242af4bf27829202214a029901fdd0b22767e0ff

All 12 source and data comparisons passed.

### Valeria's RTL Dependencies

From valeria_pipeline/:

- bram_reader_fsm.v
- bram_image_wrapper.v
- pipeline_datapath.v
- sliding_window_3x3.v
- top_image_processor.v

### Jose's RTL Dependencies

From Jose's ECE_351_Image_Edge_Detction/rtl/:

- line_buffer.v
- edge_threshold_alu.v

The Sobel ALU from Jose's directory must be used.
Do not substitute an earlier edge detection ALU.

### Existing Simulation Dependencies

From testbench/:

- bram_image_sim.v
- tb_top_pixel_export.v

### Existing Reference Data

From verification/:

- image_data.mem
- sobel_expected.txt
- output_image.txt
- sobel_reference.c

## 3. Experimental BRAM Correction

The proposed corrected BRAM reader is stored in:

proposed_corrections/bram_reader_corrected.v.txt

The .txt extension deliberately prevents accidental
inclusion in normal Verilog compilation.

Copy this file into a separate experimental workspace
and rename the copy to bram_reader_corrected.v.

Do not overwrite the official bram_reader_fsm.v.

The proposed correction assumes a single-cycle
synchronous BRAM read latency.

Actual Vivado BRAM IP compatibility remains pending.

## 4. Prepare an Isolated Workspace

Run the following commands from the root of the
shared GitHub repository using Bash.

The pinned Git commit must be available locally.

```bash
REPO=$(git rev-parse --show-toplevel)

PACKAGE="$REPO/verification/week9_task1"

BASE="242af4bf27829202214a029901fdd0b22767e0ff"

WORK=$(mktemp -d "$HOME/ECE351_reproduction.XXXXXX")

mkdir -p "$WORK/integration/"{rtl,testbench,data}

mkdir -p "$WORK/integration/results/"{original,corrected}
```

Retrieve the original BRAM reader:

```bash
git -C "$REPO" show \
"$BASE:valeria_pipeline/bram_reader_fsm.v" \
> "$WORK/bram_reader_original.v"
```

Retrieve the remaining original RTL dependencies:

```bash
for FILE in bram_image_wrapper.v \
            pipeline_datapath.v \
            sliding_window_3x3.v \
            top_image_processor.v
do
    git -C "$REPO" show \
    "$BASE:valeria_pipeline/$FILE" \
    > "$WORK/integration/rtl/$FILE"
done

for FILE in line_buffer.v edge_threshold_alu.v
do
    git -C "$REPO" show \
    "$BASE:Jose's ECE_351_Image_Edge_Detction/rtl/$FILE" \
    > "$WORK/integration/rtl/$FILE"
done
```

Retrieve the existing simulation dependencies:

```bash
for FILE in bram_image_sim.v tb_top_pixel_export.v
do
    git -C "$REPO" show \
    "$BASE:testbench/$FILE" \
    > "$WORK/integration/testbench/$FILE"
done
```

Retrieve the reference data:

```bash
for FILE in image_data.mem sobel_expected.txt
do
    git -C "$REPO" show \
    "$BASE:verification/$FILE" \
    > "$WORK/integration/data/$FILE"
done

git -C "$REPO" show \
"$BASE:verification/output_image.txt" \
> "$WORK/integration/data/week8_original_output.txt"

git -C "$REPO" show \
"$BASE:verification/sobel_reference.c" \
> "$WORK/sobel_reference.c"
```

Copy the new verification contributions:

```bash
cp "$PACKAGE/proposed_corrections/bram_reader_corrected.v.txt" \
"$WORK/bram_reader_corrected.v"

cp "$PACKAGE/compare_pipeline_alignment.py" "$WORK/"

cp "$PACKAGE/testbench/"*.v \
"$WORK/integration/testbench/"

cd "$WORK"
```

All subsequent experiments must be performed inside
this isolated workspace.

Stop and investigate any failed source retrieval,
compilation, or simulation command.

## 5. Independent BRAM Reader Verification

Compile and test the original reader:

```bash
iverilog -g2012 -Wall \
-s tb_bram_reader \
-o original_test.vvp \
bram_reader_original.v \
integration/testbench/tb_bram_reader.v

vvp original_test.vvp
```

Expected result: FAIL.

The original failure reproduces the sequencing defect.

Compile and test the corrected reader:

```bash
iverilog -g2012 -Wall \
-s tb_bram_reader \
-o corrected_test.vvp \
bram_reader_corrected.v \
integration/testbench/tb_bram_reader.v

vvp corrected_test.vvp
```

Expected result: PASS, with 76,800 received pixels
and zero verification errors.

Test continuous reader operation:

```bash
iverilog -g2012 -Wall \
-s tb_bram_continuous \
-o continuous_test.vvp \
bram_reader_corrected.v \
integration/testbench/tb_bram_continuous.v

vvp continuous_test.vvp
```

Expected result: PASS, with three completed frames
and 230,400 received pixels.

## 6. Integrated Pipeline Alignment Verification

From the isolated workspace, compile and simulate
both reader implementations:

```bash
(
    set -euo pipefail

    cd "$WORK"

    for MODE in original corrected
    do
        CASE="$WORK/integration/results/$MODE"

        cp integration/data/image_data.mem "$CASE/"

        iverilog -g2012 -Wall \
        -s tb_top_pixel_export \
        -o "$CASE/pipeline_test.vvp" \
        "bram_reader_${MODE}.v" \
        integration/rtl/*.v \
        integration/testbench/bram_image_sim.v \
        integration/testbench/tb_top_pixel_export.v

        (
            cd "$CASE"
            vvp pipeline_test.vvp | tee simulation.log
        )
    done

    python3 compare_pipeline_alignment.py
)
```

Expected alignment results:

| Measurement | Original | Corrected |
|---|---:|---:|
| Nominal mismatches | 5,206 | 0 |
| Best starting offset | 322 | 321 |
| Exported pixels | 76,158 | 76,158 |

## 7. Downstream Verification

```bash
cd "$WORK"

mkdir -p integration/results/border_check

cp integration/data/image_data.mem \
integration/data/sobel_expected.txt \
integration/results/border_check/

iverilog -g2012 -Wall \
-s tb_sobel_border_check \
-o integration/results/border_check/border_test.vvp \
bram_reader_corrected.v \
integration/rtl/*.v \
integration/testbench/bram_image_sim.v \
integration/testbench/tb_sobel_border_check.v

(
    cd integration/results/border_check
    vvp border_test.vvp
)
```

Expected result: DOWNSTREAM RESULT: PASS.

The corrected pipeline should generate 75,684
interior windows and 474 border windows with zero
verification errors.

## 8. Threshold and Inversion Verification

Compile the independent C reference model:

```bash
cd "$WORK"

gcc -std=c11 -Wall -Wextra -Wpedantic \
sobel_reference.c -o sobel_reference

./sobel_reference
```

Expected result: 16 tests passed, zero failures.

Compile the configurable controls testbench:

```bash
iverilog -g2012 -Wall \
-s tb_sobel_controls \
-o integration/controls_test.vvp \
bram_reader_corrected.v \
integration/rtl/*.v \
integration/testbench/bram_image_sim.v \
integration/testbench/tb_sobel_controls.v
```

Execute the six control experiments:

```bash
(
    set -euo pipefail

    RESULTS=$(mktemp -d \
    "$WORK/integration/results/controls.XXXXXX")

    for CONFIG in "50 0" "0 0" "100 0" \
                  "255 0" "50 1" "100 1"
    do
        read -r THRESHOLD INVERT <<< "$CONFIG"

        CASE="$RESULTS/t${THRESHOLD}_i${INVERT}"

        mkdir -p "$CASE"

        cp "$WORK/integration/data/image_data.mem" "$CASE/"

        cd "$CASE"

        "$WORK/sobel_reference" \
        image_data.mem sobel_expected.txt \
        "$THRESHOLD" "$INVERT" \
        | tee reference.log

        vvp "$WORK/integration/controls_test.vvp" \
        +THRESHOLD="$THRESHOLD" \
        +INVERT="$INVERT" \
        | tee simulation.log

        grep -q "DOWNSTREAM RESULT: PASS" simulation.log
    done

    echo "ALL SIX CONTROL EXPERIMENTS PASSED"
)
```

Expected result: all six experiments pass, with
456,948 total output pixel comparisons and zero errors.

## 9. Performance Verification

```bash
cd "$WORK"

mkdir -p integration/results/performance_check

cp integration/data/image_data.mem \
integration/data/sobel_expected.txt \
integration/results/performance_check/

iverilog -g2012 -Wall \
-s tb_sobel_performance \
-o integration/performance_test.vvp \
bram_reader_corrected.v \
integration/rtl/*.v \
integration/testbench/bram_image_sim.v \
integration/testbench/tb_sobel_performance.v

(
    cd integration/results/performance_check

    vvp "$WORK/integration/performance_test.vvp" \
    +THRESHOLD=50 +INVERT=0
)
```

Expected performance measurements:

| Measurement | Expected Result |
|---|---:|
| Startup latency | 650 cycles |
| Window-to-output latency | 4 cycles |
| Inclusive frame duration | 76,808 cycles |
| Output stream cycles | 76,158 |
| Output gap cycles | 0 |
| Steady-state throughput | 1 pixel/cycle |
| Simulated throughput | 100 MP/s |
| Verification errors | 0 |

## 10. Remaining Limitations

- 642 outer-border positions are not generated by
  the current streaming Sobel pipeline.
- Actual Vivado BRAM IP latency requires confirmation.
- The downstream pipeline produces its final output
  seven cycles after frame_done is observed.
- Dynamic control changes were not evaluated.
- Continuous operation of the full Sobel pipeline
  remains unverified.
- Physical FPGA timing closure and hardware operation
  remain pending.
- The proposed BRAM reader correction requires team
  review before adoption.

No existing teammate RTL has been replaced.

The archived results document the original experiments.
This reproduction guide consolidates the corresponding
commands into a portable isolated-workspace procedure.
