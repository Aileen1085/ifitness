"""Package the illustrated figure, highlight layers and matching hit index."""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageOps

SIZE = (320, 560)
GROUPS = (
    "chest", "lats", "upperBack", "lowBack", "frontDelt", "sideDelt",
    "rearDelt", "biceps", "triceps", "forearm", "abs", "oblique",
    "glute", "gluteSide", "quads", "hamstrings", "calves",
)


def make_view(image, view, definition, output):
    image = ImageOps.pad(image.crop(definition["crop"]), SIZE,
                         method=Image.Resampling.LANCZOS, color="white")
    image.save(output / f"{view}.webp", quality=88, method=6)

    index = Image.new("L", SIZE)
    for id_number, group in enumerate(GROUPS, start=1):
        polygons = definition["regions"].get(group, [])
        mask = Image.new("L", SIZE)
        for polygon in polygons:
            points = [tuple(point) for point in polygon]
            ImageDraw.Draw(index).polygon(points, fill=id_number)
            ImageDraw.Draw(mask).polygon(points, fill=255)
        colored = Image.new("RGBA", SIZE, (255, 255, 255, 0))
        colored.putalpha(mask.filter(ImageFilter.GaussianBlur(.8)))
        colored.save(output / f"{view}-{group}.webp", lossless=True, method=6)
    index.save(output / f"{view}-index.png", optimize=True)


def render(source_image, manifest, output):
    config = json.loads(manifest.read_text())
    with Image.open(source_image) as source:
        image = source.convert("RGB")
    output.mkdir(parents=True, exist_ok=True)
    for view, definition in config.items():
        make_view(image, view, definition, output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("source_image", type=Path)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    render(args.source_image, args.manifest, args.output)
