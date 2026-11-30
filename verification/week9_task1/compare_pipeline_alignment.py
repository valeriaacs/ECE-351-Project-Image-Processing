
#!/usr/bin/env python3

# ECE 351 - Week 9 Task 1
# Original vs corrected Sobel pipeline verification.
# All files remain inside the isolated workspace.

from pathlib import Path

ROOT = Path(__file__).resolve().parent
INTEGRATION = ROOT / "integration"

WIDTH = 320
HEIGHT = 240
TOTAL_PIXELS = WIDTH * HEIGHT

NOMINAL_OFFSET = WIDTH + 1


def load_pixels(path):
    pixels = [
        int(value)
        for value in path.read_text().split()
    ]

    if any(pixel not in (0, 255) for pixel in pixels):
        raise ValueError(f"Invalid pixel values in {path}")

    return pixels


reference = load_pixels(
    INTEGRATION / "data/sobel_expected.txt"
)

week8 = load_pixels(
    INTEGRATION / "data/week8_original_output.txt"
)

original = load_pixels(
    INTEGRATION / "results/original/output_image.txt"
)

corrected = load_pixels(
    INTEGRATION / "results/corrected/output_image.txt"
)

if len(reference) != TOTAL_PIXELS:
    raise ValueError("Incorrect reference image length")


def evaluate_alignment(name, pixels):

    print()
    print("=" * 58)
    print(name)
    print("=" * 58)

    print(f"Reference pixels: {len(reference)}")
    print(f"Exported pixels:  {len(pixels)}")
    print(f"Missing positions: {TOTAL_PIXELS - len(pixels)}")

    results = []

    print()
    print("ALIGNMENT COMPARISONS")
    print("-" * 58)

    for shift in range(-3, 4):

        offset = NOMINAL_OFFSET + shift
        end = offset + len(pixels)

        if offset < 0 or end > len(reference):
            continue

        expected = reference[offset:end]

        errors = sum(
            actual != target
            for actual, target in zip(pixels, expected)
        )

        agreement = (
            100.0 * (len(pixels) - errors) / len(pixels)
        )

        print(
            f"Offset: {offset:3d} | "
            f"Shift: {shift:+d} | "
            f"Errors: {errors:5d} | "
            f"Agreement: {agreement:.4f}%"
        )

        results.append((errors, offset))

    best_errors, best_offset = min(
        results,
        key=lambda result: (
            result[0],
            abs(result[1] - NOMINAL_OFFSET)
        )
    )

    nominal_errors = next(
        errors
        for errors, offset in results
        if offset == NOMINAL_OFFSET
    )

    omitted_edges = (
        reference[:best_offset].count(255)
        + reference[best_offset + len(pixels):].count(255)
    )

    print()
    print(f"Nominal offset:       {NOMINAL_OFFSET}")
    print(f"Nominal mismatches:   {nominal_errors}")
    print(f"Best offset:          {best_offset}")
    print(f"Best relative shift:  {best_offset - NOMINAL_OFFSET}")
    print(f"Minimum mismatches:   {best_errors}")
    print(f"Omitted edge pixels:  {omitted_edges}")

    return nominal_errors, best_errors, best_offset


print("=" * 58)
print("ECE 351 - Pipeline Correction Verification")
print("=" * 58)

print("WEEK 8 BASELINE COMPARISON")

if original == week8:
    print("PASS: Original Week 8 pixel stream reproduced")
else:
    print("FAIL: Original stream differs from Week 8")

print()
print("DIRECT RTL STREAM COMPARISON")

if len(original) == len(corrected):

    stream_errors = sum(
        a != b for a, b in zip(original, corrected)
    )

    print(f"Compared pixels: {len(original)}")
    print(f"Different pixels: {stream_errors}")

else:
    print("Original and corrected stream lengths differ")


old_nominal, old_best, old_offset = evaluate_alignment(
    "ORIGINAL SOBEL PIPELINE", original
)

new_nominal, new_best, new_offset = evaluate_alignment(
    "CORRECTED SOBEL PIPELINE", corrected
)

print()
print("=" * 58)
print("CORRECTION VERIFICATION SUMMARY")
print("=" * 58)

print(f"Original nominal errors:  {old_nominal}")
print(f"Corrected nominal errors: {new_nominal}")
print(f"Errors eliminated:        {old_nominal - new_nominal}")

print(f"Original best offset:     {old_offset}")
print(f"Corrected best offset:    {new_offset}")

print(f"Original minimum errors:  {old_best}")
print(f"Corrected minimum errors: {new_best}")

if new_nominal == 0:
    print("NOMINAL ALIGNMENT RESULT: PASS")
else:
    print("NOMINAL ALIGNMENT RESULT: FAIL")

print()
print("NOTE:")
print("This test evaluates exported pixel alignment.")
print("It does not certify full-frame output coverage.")
print("Actual hardware BRAM latency remains unverified.")
print("No original teammate RTL files were modified.")
print("=" * 58)
