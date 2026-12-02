
#!/usr/bin/env python3

# ECE 351 - Week 9-10 Task 2
# Reproducible Sobel test image generation.

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "task2/images"

WIDTH = 320
HEIGHT = 240
TOTAL = WIDTH * HEIGHT

OUTPUT.mkdir(parents=True, exist_ok=True)


def save_image(name, image):

    image = image.convert("L")

    if image.size != (WIDTH, HEIGHT):
        raise ValueError("Incorrect image dimensions")

    pixels = list(image.getdata())

    if len(pixels) != TOTAL:
        raise ValueError("Incorrect pixel count")

    png_path = OUTPUT / f"{name}.png"
    mem_path = OUTPUT / f"{name}.mem"

    # Prevent overwriting existing experimental images.
    if png_path.exists() or mem_path.exists():
        raise FileExistsError(name)

    image.save(png_path)

    # Store one hexadecimal pixel per line.
    with mem_path.open("x") as output:

        for pixel in pixels:
            output.write(f"{pixel:02x}\n")

    print(f"PASS: {name}")
    print(f"  Dimensions: {WIDTH} x {HEIGHT}")
    print(f"  Pixels: {len(pixels)}")
    print(f"  Intensity range: {min(pixels)} - {max(pixels)}")
    print(f"  PNG: {png_path.name}")
    print(f"  MEM: {mem_path.name}")
    print()


# ==========================================
# IMAGE 1: Existing PSU logo
# ==========================================

source = ROOT / "integration/data/image_data.mem"

pixels = [
    int(value, 16)
    for value in source.read_text().split()
]

if len(pixels) != TOTAL:
    raise ValueError("Incorrect PSU image pixel count")

psu_image = Image.frombytes(
    "L",
    (WIDTH, HEIGHT),
    bytes(pixels)
)

save_image("psu_logo", psu_image)


# ==========================================
# IMAGE 2: Geometric shapes
# ==========================================

shapes = Image.new(
    "L", (WIDTH, HEIGHT), 30
)

draw = ImageDraw.Draw(shapes)

# Bright rectangle.
draw.rectangle(
    (24, 24, 112, 92),
    fill=240
)

# Circular boundary.
draw.ellipse(
    (186, 24, 274, 112),
    fill=180
)

# Triangle with diagonal edges.
draw.polygon(
    [(24, 210), (86, 116), (148, 210)],
    fill=210
)

# High-contrast diagonal line.
draw.line(
    (176, 184, 294, 120),
    fill=255,
    width=5
)

# Lower-contrast rectangle.
draw.rectangle(
    (202, 196, 282, 220),
    fill=110
)

# Object touching the image boundary.
draw.rectangle(
    (0, 110, 12, 160),
    fill=220
)

save_image("geometric_shapes", shapes)


# ==========================================
# IMAGE 3: Grayscale gradients
# ==========================================

gradient = Image.new(
    "L", (WIDTH, HEIGHT)
)

# Generate gradual horizontal intensity changes.
gradient.putdata([
    40 + (180 * x) // (WIDTH - 1)
    for y in range(HEIGHT)
    for x in range(WIDTH)
])

draw = ImageDraw.Draw(gradient)

draw.rectangle(
    (30, 30, 116, 100),
    fill=85
)

draw.rectangle(
    (200, 40, 280, 120),
    fill=190
)

draw.ellipse(
    (108, 114, 212, 218),
    fill=150
)

draw.line(
    (10, 210, 130, 120),
    fill=100,
    width=3
)

save_image("grayscale_gradients", gradient)


# ==========================================
# Final verification summary
# ==========================================

print("=" * 44)
print("TEST IMAGE GENERATION SUMMARY")
print("=" * 44)
print("Images generated: 3")
print("PNG files generated: 3")
print("MEM files generated: 3")
print("Image dimensions: 320 x 240")
print("Pixels per image: 76800")
print("RESULT: PASS")

