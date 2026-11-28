"""Package a manifest of illustrated keyframe pairs as compact offline WebP media."""

import argparse
import json
from pathlib import Path

from PIL import Image

SIZE = (392, 280)


def content_box(image):
    return image.convert("L").point(lambda value: 255 if value < 215 else 0).getbbox()


def frame_pair(panels, *, fixed_view=False):
    boxes = [content_box(panel) for panel in panels]
    if any(box is None for box in boxes):
        raise ValueError("Every frame must contain an illustration")
    if fixed_view:
        frame_left = min(box[0] for box in boxes) - 6
        width = max(box[2] for box in boxes) - frame_left + 6
    else:
        width = max(right - left for left, _, right, _ in boxes) + 12
    height = max(bottom for _, _, _, bottom in boxes) - min(top for _, top, _, _ in boxes) + 12
    top = min(box[1] for box in boxes) - 6
    scale = min((SIZE[0] - 20) / width, (SIZE[1] - 16) / height)
    dimensions = (round(width * scale), round(height * scale))
    for panel, (left, _, right, _) in zip(panels, boxes):
        x = frame_left if fixed_view else (left + right - width) // 2
        crop = (x, top, x + width, top + height)
        padded = Image.new("RGB", (width, height), "white")
        valid = (max(0, x), max(0, top), min(panel.width, crop[2]), min(panel.height, crop[3]))
        padded.paste(panel.crop(valid), (valid[0] - x, valid[1] - top))
        fitted = padded.resize(dimensions, Image.Resampling.LANCZOS)
        canvas = Image.new("RGB", SIZE, "white")
        canvas.paste(fitted, ((SIZE[0] - fitted.width) // 2, (SIZE[1] - fitted.height) // 2))
        yield canvas


def prepare(manifest, output):
    config = json.loads(manifest.read_text())
    output.mkdir(parents=True, exist_ok=True)
    for sheet in config:
        with Image.open(manifest.parent / sheet["image"]) as source:
            image = source.convert("RGB")
        for name, boxes in sheet["frames"].items():
            start, end = frame_pair(
                [image.crop(box) for box in boxes], fixed_view=sheet.get("fixed_view", False)
            )
            for index, frame in enumerate((start, end)):
                frame.save(output / f"{name}_{index}.webp", quality=84, method=6)
            start.save(
                output / f"{name}.webp", save_all=True, append_images=[end],
                duration=[950, 950], loop=0, quality=80, method=6,
            )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("manifest", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    prepare(args.manifest, args.output)
