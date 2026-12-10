#!/usr/bin/env python3
"""Make Mac App Store screenshots (2880x1800) from the whole-window shots in build/shots.

Needs Pillow (pip install pillow). Usage:
  python3 scripts/store-shots.py build/shots docs/appstore/screenshots
Each output is one window shot on a plain backdrop under a one-line caption.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W, H = 2880, 1800
SHOTS = [
    ("finished-light.png", "See what fills your disk at a glance", "light"),
    ("scanning-light.png", "A calm map that fills in as it scans", "light"),
    ("finished-dark.png", "Every folder and file type, sized by what it uses", "dark"),
    ("start-light.png", "Read-only: pick a disk or folder and scan", "light"),
]
BACKDROP = {"light": ((236, 241, 246), (214, 224, 234)), "dark": ((28, 34, 42), (14, 18, 24))}
INK = {"light": (24, 28, 34), "dark": (238, 242, 246)}


def font(size):
    for path in ("/System/Library/Fonts/SFNS.ttf", "/System/Library/Fonts/HelveticaNeue.ttc"):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            continue
    raise SystemExit("no system font found")


def backdrop(mode):
    top, bottom = BACKDROP[mode]
    img = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        draw.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return img


def main(src, out):
    src, out = Path(src), Path(out)
    out.mkdir(parents=True, exist_ok=True)
    title = font(92)
    for index, (name, caption, mode) in enumerate(SHOTS, 1):
        shot_path = src / name
        if not shot_path.is_file():
            raise SystemExit(f"missing {shot_path}")
        img = backdrop(mode)
        draw = ImageDraw.Draw(img)
        box = draw.textbbox((0, 0), caption, font=title)
        draw.text(((W - (box[2] - box[0])) / 2, 120), caption, font=title, fill=INK[mode])
        shot = Image.open(shot_path).convert("RGBA")
        room_w, room_h = W - 240, H - 340
        scale = min(room_w / shot.width, room_h / shot.height)
        shot = shot.resize((round(shot.width * scale), round(shot.height * scale)), Image.LANCZOS)
        img.paste(shot, ((W - shot.width) // 2, 300 + (room_h - shot.height) // 2), shot)
        target = out / f"{index}-{name.removesuffix('.png')}-2880x1800.png"
        img.save(target)
        print(target, img.size)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2])
