# ECE 351 - Week 8 Task 3
# Generate a report-ready Sobel comparison figure.

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

BASE_DIR = Path(__file__).resolve().parent
IMAGE_DIR = BASE_DIR / "results" / "images"

# Figure layout.
PANEL_WIDTH = 640
PANEL_HEIGHT = 480

MARGIN = 40
GAP = 30
HEADER_HEIGHT = 130
LABEL_HEIGHT = 80
FOOTER_HEIGHT = 120

FIG_WIDTH = (
    2 * MARGIN
    + 3 * PANEL_WIDTH
    + 2 * GAP
)

FIG_HEIGHT = (
    HEADER_HEIGHT
    + 2 * (PANEL_HEIGHT + LABEL_HEIGHT)
    + GAP
    + FOOTER_HEIGHT
)

# White report background.
figure = Image.new(
    "RGB",
    (FIG_WIDTH, FIG_HEIGHT),
    "white"
)

draw = ImageDraw.Draw(figure)

# Use an available font with a portable fallback.
def get_font(size, bold=False):

    name = (
        "DejaVuSans-Bold.ttf"
        if bold else "DejaVuSans.ttf"
    )

    try:
        return ImageFont.truetype(name, size)
    except OSError:
        return ImageFont.load_default(size=size)


title_font = get_font(42, True)
subtitle_font = get_font(26)
label_font = get_font(28, True)
detail_font = get_font(24)

# Figure heading.
draw.text(
    (FIG_WIDTH // 2, 35),
    "Sobel Edge Detection: Software and RTL Comparison",
    fill="black",
    font=title_font,
    anchor="mt"
)

draw.text(
    (FIG_WIDTH // 2, 95),
    "320 x 240 | Threshold = 50 | Inversion disabled",
    fill="#444444",
    font=subtitle_font,
    anchor="mt"
)

# Image filenames and panel descriptions.
panels = [
    (
        "original_grayscale.png",
        "(a) Original grayscale image",
        "Input image stored in BRAM"
    ),
    (
        "sobel_software.png",
        "(b) C software reference",
        "Independent Sobel edge detection"
    ),
    (
        "sobel_rtl_nominal.png",
        "(c) Nominal RTL reconstruction",
        "5,206 pixel mismatches"
    ),
    (
        "sobel_rtl_aligned.png",
        "(d) Alignment-compensated RTL",
        "Zero mismatches after diagnostic alignment"
    ),
    (
        "sobel_difference_nominal.png",
        "(e) Nominal difference map",
        "White pixels indicate mismatches"
    ),
    (
        "sobel_difference_aligned.png",
        "(f) Aligned difference map",
        "Zero pixel differences"
    )
]

# Construct all six image panels.
for index, (filename, label, detail) in enumerate(panels):

    row = index // 3
    col = index % 3

    x = MARGIN + col * (PANEL_WIDTH + GAP)

    y = HEADER_HEIGHT + row * (
        PANEL_HEIGHT + LABEL_HEIGHT + GAP
    )

    path = IMAGE_DIR / filename

    with Image.open(path) as source:

        if source.size != (320, 240):
            raise ValueError(
                f"Unexpected image dimensions: {filename}"
            )

        # Preserve individual pixel appearance.
        panel = source.convert("RGB").resize(
            (PANEL_WIDTH, PANEL_HEIGHT),
            Image.Resampling.NEAREST
        )

    figure.paste(panel, (x, y))

    # Outline each image.
    draw.rectangle(
        (
            x,
            y,
            x + PANEL_WIDTH - 1,
            y + PANEL_HEIGHT - 1
        ),
        outline="#777777",
        width=1
    )

    draw.text(
        (x + PANEL_WIDTH // 2,
         y + PANEL_HEIGHT + 12),
        label,
        fill="black",
        font=label_font,
        anchor="mt"
    )

    draw.text(
        (x + PANEL_WIDTH // 2,
         y + PANEL_HEIGHT + 48),
        detail,
        fill="#444444",
        font=detail_font,
        anchor="mt"
    )

    print(f"PASS: Added {filename}")

# Include the hardware limitation directly in the figure.
draw.text(
    (FIG_WIDTH // 2, FIG_HEIGHT - 85),
    "Diagnostic reconstruction: 76,158 RTL pixels "
    "+ 642 software-generated black pixels.",
    fill="black",
    font=subtitle_font,
    anchor="mt"
)

draw.text(
    (FIG_WIDTH // 2, FIG_HEIGHT - 45),
    "Alignment compensation does not correct "
    "the underlying hardware sequencing defect.",
    fill="#444444",
    font=detail_font,
    anchor="mt"
)

# Save the final report figure.
output_path = IMAGE_DIR / "sobel_comparison.png"

figure.save(output_path, dpi=(300, 300))

# Verify the saved image.
with Image.open(output_path) as saved:

    if saved.size != (FIG_WIDTH, FIG_HEIGHT):
        raise ValueError("Incorrect figure dimensions")

    saved.verify()

print("=" * 50)
print("SOBEL COMPARISON FIGURE SUMMARY")
print("=" * 50)

print("Panels generated:", len(panels))
print("Figure width:", FIG_WIDTH)
print("Figure height:", FIG_HEIGHT)
print("Resolution: 300 DPI metadata")
print("Output file:", output_path)
print("RESULT: PASS")
