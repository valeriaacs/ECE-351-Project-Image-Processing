# ECE 351 - Week 8 Task 3
# Sobel image reconstruction and verification.
#
# Converts original image data, software reference
# results, and RTL simulation outputs into PNG images.
#
# Preserves the original RTL pixel stream.
# Alignment compensation is diagnostic only.

from pathlib import Path
from PIL import Image

IMG_WIDTH = 320
IMG_HEIGHT = 240
NUM_PIXELS = IMG_WIDTH * IMG_HEIGHT

EXPECTED_RTL_PIXELS = 76158

# Nominal and experimentally observed starting positions.
NOMINAL_OFFSET = 321
ALIGNED_OFFSET = 322

# Portable paths relative to this Python program.
BASE_DIR = Path(__file__).resolve().parent
OUTPUT_DIR = BASE_DIR / "results" / "images"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


# Load and validate pixel data.
def load_pixels(filename, base, expected_count,
                binary_only=False):

    path = BASE_DIR / filename

    pixels = [
        int(value, base)
        for value in path.read_text().split()
    ]

    if len(pixels) != expected_count:
        raise ValueError(
            f"{filename}: expected {expected_count} "
            f"pixels, received {len(pixels)}"
        )

    if not all(0 <= p <= 255 for p in pixels):
        raise ValueError(f"Invalid pixel in {filename}")

    if binary_only:
        if not all(p in (0, 255) for p in pixels):
            raise ValueError(
                f"Nonbinary edge pixel in {filename}"
            )

    return pixels


# Save an 8-bit grayscale PNG.
def save_png(pixels, filename):

    if len(pixels) != NUM_PIXELS:
        raise ValueError("Incorrect image dimensions")

    image = Image.frombytes(
        "L",
        (IMG_WIDTH, IMG_HEIGHT),
        bytes(pixels)
    )

    path = OUTPUT_DIR / filename
    image.save(path)

    # Reopen the PNG and verify lossless storage.
    with Image.open(path) as saved:
        if saved.size != (IMG_WIDTH, IMG_HEIGHT):
            raise ValueError("Saved dimensions incorrect")

        if saved.mode != "L":
            raise ValueError("Incorrect image mode")

        if saved.tobytes() != bytes(pixels):
            raise ValueError("Saved pixel data incorrect")

    print(f"PASS: Generated {filename}")


# Reconstruct an incomplete RTL image using black padding.
def reconstruct_rtl(pixels, offset):

    trailing = NUM_PIXELS - offset - len(pixels)

    if offset < 0 or trailing < 0:
        raise ValueError("Invalid reconstruction offset")

    return (
        [0] * offset
        + pixels
        + [0] * trailing
    )


# Compare two complete images.
def compare_images(reference, actual, label):

    if len(reference) != len(actual):
        raise ValueError("Image lengths do not match")

    mismatches = sum(
        a != b
        for a, b in zip(reference, actual)
    )

    matches = len(reference) - mismatches

    accuracy = 100 * matches / len(reference)

    print(f"\n{label}")
    print("-" * 45)
    print("Matching pixels:", matches)
    print("Mismatched pixels:", mismatches)
    print(f"Pixel agreement: {accuracy:.4f}%")

    return mismatches


# Generate a difference image.
# White pixels indicate mismatches.
# Black pixels indicate agreement.
def difference_image(reference, actual):

    return [
        255 if a != b else 0
        for a, b in zip(reference, actual)
    ]


def main():

    print("=" * 50)
    print("ECE 351 - Sobel PNG Reconstruction")
    print("=" * 50)

    # Load the original hexadecimal grayscale image.
    original = load_pixels(
        "image_data.mem",
        16,
        NUM_PIXELS
    )

    # Load the decimal software reference image.
    reference = load_pixels(
        "sobel_expected.txt",
        10,
        NUM_PIXELS,
        binary_only=True
    )

    # Load the raw decimal RTL output.
    rtl = load_pixels(
        "output_image.txt",
        10,
        EXPECTED_RTL_PIXELS,
        binary_only=True
    )

    # Construct images using both alignment hypotheses.
    nominal = reconstruct_rtl(rtl, NOMINAL_OFFSET)

    aligned = reconstruct_rtl(rtl, ALIGNED_OFFSET)

    print("\nINPUT VERIFICATION")
    print("-" * 45)
    print("Original pixels:", len(original))
    print("Software pixels:", len(reference))
    print("RTL pixels:", len(rtl))
    print("Missing RTL positions:",
          NUM_PIXELS - len(rtl))

    print("\nPNG IMAGE GENERATION")
    print("-" * 45)

    save_png(original, "original_grayscale.png")

    save_png(reference, "sobel_software.png")

    save_png(nominal, "sobel_rtl_nominal.png")

    save_png(aligned, "sobel_rtl_aligned.png")

    # Generate visual mismatch maps.
    save_png(
        difference_image(reference, nominal),
        "sobel_difference_nominal.png"
    )

    save_png(
        difference_image(reference, aligned),
        "sobel_difference_aligned.png"
    )

    print("\nFULL-IMAGE COMPARISONS")

    nominal_errors = compare_images(
        reference,
        nominal,
        "Software vs Nominal RTL"
    )

    aligned_errors = compare_images(
        reference,
        aligned,
        "Software vs Alignment-Compensated RTL"
    )

    # Separately compare only the actual exported pixels.
    covered_reference = reference[
        ALIGNED_OFFSET:ALIGNED_OFFSET + len(rtl)
    ]

    covered_errors = compare_images(
        covered_reference,
        rtl,
        "Software vs Exported RTL Pixels Only"
    )

    # Determine whether padding omits reference edges.
    prefix = reference[:ALIGNED_OFFSET]

    suffix = reference[ALIGNED_OFFSET + len(rtl):]

    print("\nALIGNMENT AND PADDING")
    print("-" * 45)
    print("Nominal offset:", NOMINAL_OFFSET)
    print("Diagnostic offset:", ALIGNED_OFFSET)
    print("Leading padding:", len(prefix))
    print("Trailing padding:", len(suffix))
    print("Padded positions:", len(prefix) + len(suffix))
    print("Omitted reference edge pixels:",
          prefix.count(255) + suffix.count(255))

    print("\n" + "=" * 50)
    print("RECONSTRUCTION SUMMARY")
    print("=" * 50)

    print("Image dimensions: 320 x 240")
    print("PNG files generated: 6")
    print("Nominal mismatches:", nominal_errors)
    print("Aligned mismatches:", aligned_errors)
    print("Exported pixel mismatches:", covered_errors)

    print("PNG RECONSTRUCTION: PASS")

    if aligned_errors == 0:
        print("DIAGNOSTIC IMAGE AGREEMENT: PASS")
    else:
        print("DIAGNOSTIC IMAGE AGREEMENT: FAIL")

    print("\nNOTE: Black padding is software-generated.")
    print("Alignment compensation is diagnostic only.")
    print("Hardware sequencing remains unresolved.")
    print("Raw RTL output was not modified.")

    print("\nOutput directory:", OUTPUT_DIR)


if __name__ == "__main__":
    main()
