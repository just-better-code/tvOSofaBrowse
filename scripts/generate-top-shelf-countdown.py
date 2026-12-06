#!/usr/bin/env python3
"""Build compressed daily Top Shelf rotations from themed artwork folders."""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

SIZE = (1940, 692)


def capsule(image, label, font, side, fill, outline, text_color, y=94):
    draw = ImageDraw.Draw(image)
    left, top, right, bottom = draw.textbbox((0, 0), label, font=font)
    width, height = right - left + 48, 64
    x = 144 if side == 'left' else SIZE[0] - 144 - width
    draw.rounded_rectangle((x, y, x + width, y + height), radius=32,
                           fill=fill, outline=outline, width=2)
    draw.text((x + (width - right + left) / 2 - left,
               y + (height - bottom + top) / 2 - top), label, font=font, fill=text_color)


def save(image, path):
    # Avoid very large JPEGs from noisy artwork, without dropping below quality 76.
    for quality in (85, 82, 79, 76):
        image.save(path, quality=quality, optimize=True, subsampling=2)
        if path.stat().st_size <= 160 * 1024:
            break


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, required=True, help="One folder per theme, containing original images")
    parser.add_argument("--font", default="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent / "_Project/TopShelf"
    output = root / "Countdown"
    output.mkdir(exist_ok=True)
    font = ImageFont.truetype(args.font, 34)
    groups = [sorted(p for p in folder.iterdir() if p.suffix.lower() in {'.png', '.jpg', '.jpeg'})
              for folder in sorted(args.source_dir.iterdir()) if folder.is_dir()]
    if not 3 <= len(groups) <= 8 or any(not 1 <= len(group) <= 7 for group in groups):
        raise ValueError('Use 3–8 nonempty theme folders, each containing at most seven images')
    chosen = {}
    expected = set()
    # Each theme contributes one image per day. Every source appears at least once
    # over the seven countdown states. Missing-profile previews use the first set.
    for slot in ['unknown', *map(str, range(1, 8))]:
        index = 0 if slot == 'unknown' else 7 - int(slot)
        label = None if slot == 'unknown' else '<1 DAY' if slot == '1' else f'{slot} DAYS'
        chosen[slot] = []
        for theme, group in enumerate(groups, 1):
            source = group[index % len(group)]
            chosen[slot].append(source.name)
            with Image.open(source) as original:
                base = ImageOps.fit(original.convert('RGB'), SIZE, method=Image.Resampling.LANCZOS)
            for resource in ('Banner', 'BannerBeta'):
                image = base.copy()
                if resource == 'BannerBeta':
                    # These two supplied manga/animated designs put the wordmark
                    # directly under the top edge; keep the badge below the mark.
                    y = 192 if source.stem.endswith(('anime_01', 'anime_04')) else 94
                    capsule(image, 'BETA', font, 'left', '#FFC341', '#FFE08C', '#36216E', y)
                if label:
                    capsule(image, label, font, 'right', '#F8F9E5', '#D3DD82', '#728918')
                path = output / f'{resource}-{slot}-{theme:02d}.jpg'
                save(image, path)
                expected.add(path.name)
    # Expired profiles can still return one banner if the extension is callable.
    for resource in ('Banner', 'BannerBeta'):
        with Image.open(root / (resource + '.jpg')) as original:
            image = original.convert('RGB')
        capsule(image, 'EXPIRED', font, 'right', '#F8F9E5', '#D3DD82', '#728918')
        path = output / f'{resource}-0-01.jpg'
        save(image, path)
        expected.add(path.name)
    # Remove generated variants from the previous layout only after completion.
    for path in output.glob('Banner*.jpg'):
        if path.name not in expected:
            path.unlink()
    (output / 'schedule.json').write_text(json.dumps(chosen, indent=2) + '\n')
    # Xcode's script sandbox allows individually declared file reads/writes.
    # The built extension uses the same output names for both identities.
    (root / 'rotation-inputs.xcfilelist').write_text(''.join(
        '$(PROJECT_DIR)/TopShelf/Countdown/' + name + '\n' for name in sorted(expected)))
    (root / 'rotation-outputs.xcfilelist').write_text(''.join(
        '$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/Rotation/' + name + '\n'
        for name in sorted(expected) if name.startswith('Banner-')))
    print(f'{len(expected)} JPEGs for {sum(map(len, groups))} originals, {sum((output / f).stat().st_size for f in expected)/1024/1024:.1f} MiB')


if __name__ == '__main__':
    main()
