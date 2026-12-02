
#!/usr/bin/env python3

# ECE 351 - Week 9-10 Task 2
# Multi-image Sobel reconstruction and quantitative analysis.

from pathlib import Path
from PIL import Image
import csv
import math
import tempfile

ROOT = Path(__file__).resolve().parents[2]

RESULTS = ROOT / "task2/results/experiment.RDXrWC"

OUTPUT = Path(tempfile.mkdtemp(
    prefix="analysis.",
    dir=ROOT / "task2/figures"
))

WIDTH = 320
HEIGHT = 240
TOTAL = WIDTH * HEIGHT

EXPECTED_RTL_PIXELS = 76158
NOMINAL_OFFSET = 321

IMAGES = [
    "psu_logo",
    "geometric_shapes",
    "grayscale_gradients"
]

THRESHOLDS = [25, 50, 100]


def read_pixels(path, expected_count):

    pixels = [
        int(value)
        for value in path.read_text().split()
    ]

    if len(pixels) != expected_count:
        raise ValueError(f"Incorrect pixel count: {path}")

    if any(pixel not in (0, 255) for pixel in pixels):
        raise ValueError(f"Invalid Sobel output: {path}")

    return pixels


def save_png(pixels, path):

    image = Image.frombytes(
        "L",
        (WIDTH, HEIGHT),
        bytes(pixels)
    )

    image.save(path)


def calculate_metrics(expected, actual):

    assert len(expected) == len(actual)

    count = len(expected)

    mismatches = sum(
        a != b for a, b in zip(expected, actual)
    )

    mse = sum(
        (a - b) ** 2
        for a, b in zip(expected, actual)
    ) / count

    rmse = math.sqrt(mse)

    if mse == 0:
        psnr = math.inf
    else:
        psnr = 10 * math.log10(255 ** 2 / mse)

    return {
        "compared_pixels": count,
        "matching_pixels": count - mismatches,
        "mismatched_pixels": mismatches,
        "agreement_percent": 100 * (count - mismatches) / count,
        "mse": mse,
        "rmse": rmse,
        "psnr_db": psnr
    }


rows = []

total_exported = 0
total_rtl_errors = 0
total_full_errors = 0

for name in IMAGES:

    for threshold in THRESHOLDS:

        case_name = f"{name}_t{threshold}"

        case = RESULTS / case_name
        destination = OUTPUT / case_name

        destination.mkdir()

        # Confirm successful simulation.
        log = (case / "simulation.log").read_text()

        if "DOWNSTREAM RESULT: PASS" not in log:
            raise RuntimeError(f"Simulation failed: {case_name}")

        # Load independent C and actual RTL results.
        expected = read_pixels(
            case / "sobel_expected.txt",
            TOTAL
        )

        actual = read_pixels(
            case / "rtl_output.txt",
            EXPECTED_RTL_PIXELS
        )

        # Compare actual exported pixels at nominal alignment.
        end = NOMINAL_OFFSET + len(actual)

        reference_region = expected[NOMINAL_OFFSET:end]

        rtl_metrics = calculate_metrics(
            reference_region,
            actual
        )

        # Reconstruct the complete image using black padding.
        leading = NOMINAL_OFFSET
        trailing = TOTAL - end

        reconstructed = (
            [0] * leading
            + actual
            + [0] * trailing
        )

        assert len(reconstructed) == TOTAL

        # Count reference edges omitted from the RTL stream.
        omitted_edges = (
            expected[:NOMINAL_OFFSET].count(255)
            + expected[end:].count(255)
        )

        full_metrics = calculate_metrics(
            expected,
            reconstructed
        )

        difference = [
            abs(a - b)
            for a, b in zip(expected, reconstructed)
        ]

        # Save reconstructed images.
        save_png(
            expected,
            destination / "software.png"
        )

        save_png(
            reconstructed,
            destination / "rtl_reconstructed.png"
        )

        save_png(
            difference,
            destination / "difference.png"
        )

        coverage = 100 * len(actual) / TOTAL

        row = {
            "image": name,
            "threshold": threshold,
            "inversion": 0,
            "software_white_pixels": expected.count(255),
            "rtl_white_pixels": actual.count(255),
            "leading_padding": leading,
            "trailing_padding": trailing,
            "missing_positions": leading + trailing,
            "omitted_reference_edges": omitted_edges,
            "rtl_coverage_percent": coverage
        }

        for key, value in rtl_metrics.items():
            row[f"rtl_{key}"] = value

        for key, value in full_metrics.items():
            row[f"full_{key}"] = value

        rows.append(row)

        total_exported += len(actual)
        total_rtl_errors += rtl_metrics["mismatched_pixels"]
        total_full_errors += full_metrics["mismatched_pixels"]

        print("=" * 48)
        print("Experiment:", case_name)
        print("Software white pixels:", expected.count(255))
        print("RTL white pixels:", actual.count(255))
        print("Exported RTL pixels:", len(actual))
        print("RTL pixel mismatches:",
              rtl_metrics["mismatched_pixels"])
        print("Full reconstructed mismatches:",
              full_metrics["mismatched_pixels"])
        print("Omitted reference edges:", omitted_edges)
        print("RTL pixel agreement:",
              f'{rtl_metrics["agreement_percent"]:.4f}%')
        print("Full image MSE:", full_metrics["mse"])
        print("Full image RMSE:", full_metrics["rmse"])
        print("Full image PSNR:", full_metrics["psnr_db"])
        print("RTL output coverage:", f"{coverage:.4f}%")
        print("Software-padded positions:", leading + trailing)


# Save quantitative results for the final report.
csv_path = OUTPUT / "sobel_experiment_metrics.csv"

with csv_path.open("w", newline="") as output:

    writer = csv.DictWriter(
        output,
        fieldnames=list(rows[0].keys())
    )

    writer.writeheader()
    writer.writerows(rows)


print()
print("=" * 48)
print("MULTI-IMAGE SOBEL ANALYSIS SUMMARY")
print("=" * 48)
print("Experiments analyzed:", len(rows))
print("PNG files generated:", len(rows) * 3)
print("Total exported RTL pixels:", total_exported)
print("Total RTL pixel mismatches:", total_rtl_errors)
print("Total reconstructed mismatches:", total_full_errors)
print("CSV file:", csv_path)

if total_rtl_errors == 0 and total_full_errors == 0:
    print("RESULT: PASS")
else:
    print("RESULT: FAIL")

print()
print("LIMITATIONS:")
print("Black padding is software-generated.")
print("642 positions per frame are omitted by RTL.")
print("No diagnostic alignment shift was applied.")
print("Physical FPGA acceptance remains pending.")
print("Output directory:", OUTPUT)

if total_rtl_errors or total_full_errors:
    raise SystemExit(1)
