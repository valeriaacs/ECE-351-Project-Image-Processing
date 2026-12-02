
#!/usr/bin/env python3

# ECE 351 - Week 9-10 Task 2
# Generate technical report comparison figures.

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import csv
import tempfile

ROOT = Path(__file__).resolve().parents[2]

FIGURES = ROOT / "task2/figures"

analysis_dirs = list(FIGURES.glob(
    "analysis.*/sobel_experiment_metrics.csv"
))

assert len(analysis_dirs) == 1

CSV_FILE = analysis_dirs[0]
ANALYSIS = CSV_FILE.parent

OUTPUT = Path(tempfile.mkdtemp(
    prefix="report.",
    dir=FIGURES
))

IMAGES = {
    "psu_logo": "Portland State University Logo",
    "geometric_shapes": "Geometric Shapes",
    "grayscale_gradients": "Grayscale Gradients"
}

THRESHOLDS = [25, 50, 100]

with CSV_FILE.open() as f:
    metrics = {
        (r["image"], int(r["threshold"])): r
        for r in csv.DictReader(f)
    }

assert len(metrics) == 9

# Figure dimensions and layout.
PANEL_W = 640
PANEL_H = 480
GAP = 24
MARGIN = 40
HEADER = 180
ROW_H = 570
FOOTER = 160

WIDTH = 2 * MARGIN + 4 * PANEL_W + 3 * GAP
HEIGHT = HEADER + 3 * ROW_H + FOOTER

FONT_DIR = Path("/usr/share/fonts/truetype/dejavu")

title_font = ImageFont.truetype(
    str(FONT_DIR / "DejaVuSans-Bold.ttf"), 54
)

heading_font = ImageFont.truetype(
    str(FONT_DIR / "DejaVuSans-Bold.ttf"), 34
)

body_font = ImageFont.truetype(
    str(FONT_DIR / "DejaVuSans.ttf"), 30
)

small_font = ImageFont.truetype(
    str(FONT_DIR / "DejaVuSans.ttf"), 26
)


def centered(draw, text, x, y, font):

    draw.text(
        (x, y),
        text,
        font=font,
        fill="black",
        anchor="mt"
    )


def load_panel(path):

    with Image.open(path) as image:

        assert image.size == (320, 240)

        return image.convert("RGB").resize(
            (PANEL_W, PANEL_H),
            Image.Resampling.NEAREST
        )


for name, display_name in IMAGES.items():

    canvas = Image.new(
        "RGB", (WIDTH, HEIGHT), "white"
    )

    draw = ImageDraw.Draw(canvas)

    centered(
        draw,
        f"Sobel Threshold Evaluation: {display_name}",
        WIDTH // 2,
        24,
        title_font
    )

    centered(
        draw,
        "320 x 240 | Inversion disabled | RTL simulation",
        WIDTH // 2,
        98,
        body_font
    )

    columns = [
        "Original grayscale",
        "C software reference",
        "Reconstructed RTL",
        "Difference map"
    ]

    for col, label in enumerate(columns):

        x = MARGIN + col * (PANEL_W + GAP)

        centered(
            draw,
            label,
            x + PANEL_W // 2,
            140,
            heading_font
        )

    original = ROOT / "task2/images" / f"{name}.png"

    for row, threshold in enumerate(THRESHOLDS):

        case = ANALYSIS / f"{name}_t{threshold}"

        result = metrics[(name, threshold)]

        y = HEADER + row * ROW_H

        centered(
            draw,
            f"Threshold = {threshold} "
            f"(scaled threshold = {threshold * 8})",
            WIDTH // 2,
            y + 6,
            heading_font
        )

        panels = [
            original,
            case / "software.png",
            case / "rtl_reconstructed.png",
            case / "difference.png"
        ]

        for col, path in enumerate(panels):

            x = MARGIN + col * (PANEL_W + GAP)

            canvas.paste(
                load_panel(path),
                (x, y + 52)
            )

            draw.rectangle(
                (
                    x,
                    y + 52,
                    x + PANEL_W - 1,
                    y + 52 + PANEL_H - 1
                ),
                outline="#888888",
                width=2
            )

        labels = [
            "Input image",
            f"Edges: {int(result['software_white_pixels']):,}",
            f"Edges: {int(result['rtl_white_pixels']):,}",
            f"Mismatches: {result['full_mismatched_pixels']}"
        ]

        for col, label in enumerate(labels):

            x = MARGIN + col * (PANEL_W + GAP)

            centered(
                draw,
                label,
                x + PANEL_W // 2,
                y + 538,
                small_font
            )

    footer_y = HEADER + 3 * ROW_H + 12

    centered(
        draw,
        "Each reconstructed RTL frame contains "
        "76,158 simulated output pixels and 642 black padding pixels.",
        WIDTH // 2,
        footer_y,
        body_font
    )

    centered(
        draw,
        "Padding is software-generated. "
        "RTL output coverage: 99.1641%.",
        WIDTH // 2,
        footer_y + 46,
        small_font
    )

    centered(
        draw,
        "No diagnostic alignment shift applied. "
        "Physical FPGA acceptance remains pending.",
        WIDTH // 2,
        footer_y + 86,
        small_font
    )

    destination = OUTPUT / f"{name}_comparison.png"

    canvas.save(
        destination,
        dpi=(300, 300)
    )

    print(f"PASS: {destination.name}")


print("=" * 50)
print("TECHNICAL REPORT FIGURE SUMMARY")
print("=" * 50)
print("Comparison figures generated:", len(IMAGES))
print("Panels per figure: 12")
print("Total panels: 36")
print(f"Figure dimensions: {WIDTH} x {HEIGHT}")
print("Resolution metadata: 300 DPI")
print("RESULT: PASS")
print("Output directory:", OUTPUT)
