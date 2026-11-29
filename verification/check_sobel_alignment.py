# ECE 351 - Week 8 Task 2
# Sobel software-to-RTL pixel alignment diagnostics.

from pathlib import Path

IMG_WIDTH = 320
IMG_HEIGHT = 240
NUM_PIXELS = IMG_WIDTH * IMG_HEIGHT

EXPECTED_OUTPUTS = NUM_PIXELS - 2 * IMG_WIDTH - 2

# Load software and RTL pixel values.
reference = [
    int(value)
    for value in Path(
        "verification/sobel_expected.txt"
    ).read_text().split()
]

rtl = [
    int(value)
    for value in Path(
        "verification/output_image.txt"
    ).read_text().split()
]

# Verify file integrity.
assert len(reference) == NUM_PIXELS
assert len(rtl) == EXPECTED_OUTPUTS

assert all(p in (0, 255) for p in reference)
assert all(p in (0, 255) for p in rtl)

print("=" * 55)
print("ECE 351 - Sobel Pixel Alignment Diagnostics")
print("=" * 55)

print("Software pixels:", len(reference))
print("RTL pixels:", len(rtl))
print("Missing output positions:", len(reference) - len(rtl))

print("\nSoftware white pixels:", reference.count(255))
print("RTL white pixels:", rtl.count(255))

# Nominal first window center: row 1, column 1.
nominal_offset = IMG_WIDTH + 1

results = []

print("\nALIGNMENT COMPARISONS")
print("-" * 55)

# Investigate nearby pixel offsets.
for shift in range(-3, 4):

    offset = nominal_offset + shift

    expected = reference[offset:offset + len(rtl)]

    mismatches = sum(
        actual != correct
        for actual, correct in zip(rtl, expected)
    )

    matches = len(rtl) - mismatches
    accuracy = 100 * matches / len(rtl)

    results.append((mismatches, offset, shift))

    print(
        f"Offset: {offset:3d} | "
        f"Shift: {shift:+d} | "
        f"Errors: {mismatches:5d} | "
        f"Agreement: {accuracy:.4f}%"
    )

# Identify the best observed alignment.
best_errors, best_offset, best_shift = min(results)

print("\n" + "=" * 55)
print("ALIGNMENT DIAGNOSTIC SUMMARY")
print("=" * 55)

print("Nominal starting index:", nominal_offset)
print("Best starting index:", best_offset)
print("Best relative shift:", best_shift)
print("Minimum pixel mismatches:", best_errors)

print(
    "Best agreement:",
    f"{100 * (len(rtl) - best_errors) / len(rtl):.4f}%"
)

# Check omitted reference positions.
prefix = reference[:best_offset]
suffix = reference[best_offset + len(rtl):]

print("Omitted leading positions:", len(prefix))
print("Omitted trailing positions:", len(suffix))

print(
    "Omitted reference edge pixels:",
    prefix.count(255) + suffix.count(255)
)

if best_errors == 0:
    print("Exact agreement at best tested offset.")
else:
    print("Remaining pixel mismatches detected.")

print("\nNOTE: Alignment diagnostics only.")
print("A matching offset does not certify RTL correctness.")
print("=" * 55)

