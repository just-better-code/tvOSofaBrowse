#!/usr/bin/env python3
"""Render bundled countdown variants for seven-day Personal Team profiles."""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", default="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent / "_Project/TopShelf"
    output = root / "Countdown"
    output.mkdir(exist_ok=True)
    font = ImageFont.truetype(args.font, 34)
    for resource in ("Banner", "BannerBeta"):
        base = Image.open(root / (resource + ".jpg")).convert("RGB")
        if base.size != (1940, 692):
            raise ValueError(f"Unexpected size for {resource}: {base.size}")
        for days in range(8):
            label = "EXPIRED" if days == 0 else "<1 DAY" if days == 1 else f"{days} DAYS"
            image = base.copy()
            draw = ImageDraw.Draw(image)
            left, top, right, bottom = draw.textbbox((0, 0), label, font=font)
            width, height = right - left + 48, 64
            x, y = base.width - 144 - width, 94
            draw.rounded_rectangle((x, y, x + width, y + height), radius=32,
                                   fill="#F8F9E5", outline="#D3DD82", width=2)
            draw.text((x + (width - right + left) / 2 - left,
                       y + (height - bottom + top) / 2 - top), label, font=font, fill="#728918")
            image.save(output / f"{resource}-{days}.jpg", quality=87, optimize=True)


if __name__ == "__main__":
    main()
