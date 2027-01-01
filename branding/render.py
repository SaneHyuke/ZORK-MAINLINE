#!/usr/bin/env python3
"""Render ZORK artwork from the repository logo. Requires Pillow and rsvg-convert."""
import argparse
import math
import subprocess
from io import BytesIO
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from loading_art import render_loading

ROOT = Path(__file__).resolve().parent.parent
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans"
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono"

def font(size, bold=False, mono=False):
    base = MONO if mono else FONT
    return ImageFont.truetype(base + ("-Bold" if bold else "") + ".ttf", size)

def logo(size):
    data = subprocess.check_output(["rsvg-convert", "-w", str(size), "-h", str(size),
                                    str(ROOT / "logo/logo.svg")])
    return Image.open(BytesIO(data)).convert("RGBA")

def scene(w, h):
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        d.line((0, y, w, y), fill=(int(11+9*t), int(18+18*t), int(32+24*t)))
    # Fine circuit traces stay behind the text and menu.
    step = max(24, w // 32)
    for x in range(step, w, step * 2):
        y = int(h * (0.70 + 0.18 * math.sin(x * 0.013)))
        d.line([(x, h), (x, y + step), (x + step, y), (x + 2*step, y)],
               fill="#244052", width=max(1, w // 900))
        r = max(2, w // 480)
        d.ellipse((x+2*step-r, y-r, x+2*step+r, y+r), fill="#2b746d")
    d.line((0, h-3, w, h-3), fill="#2ee6a8", width=3)
    return im

def paste_logo(im, x, y, size):
    mark = logo(size)
    im.paste(mark, (x, y), mark)

def main():
    p = argparse.ArgumentParser()
    p.add_argument("output", type=Path)
    out = p.parse_args().output
    out.mkdir(parents=True, exist_ok=True)
    im = scene(1920, 1080)
    paste_logo(im, 1230, 215, 470)
    d = ImageDraw.Draw(im)
    d.text((120, 380), "ZORK", font=font(112, True), fill="#e2e8f0")
    d.text((125, 515), "MAINLINE", font=font(40, mono=True), fill="#2ee6a8")
    d.text((128, 590), "26.10", font=font(25, mono=True), fill="#94a3b8")
    im.save(out / "zork-wallpaper.png")
    boot = scene(1280, 800)
    d = ImageDraw.Draw(boot)
    d.text((75, 55), "ZORK MAINLINE", font=font(38, True), fill="#e2e8f0")
    d.text((78, 112), "26.10  /  BOOT MANAGER", font=font(17, mono=True), fill="#2ee6a8")
    d.line((76, 151, 1190, 151), fill="#285565", width=2)
    paste_logo(boot, 855, 255, 325)
    d.text((78, 737), "ZORK-MAINLINE  |  Ubuntu 26.10", font=font(15, mono=True), fill="#94a3b8")
    boot.save(out / "grub-background.png")
    logo(512).save(out / "logo.png")
    logo(128).save(out / "icon.png")
    im.resize((800, 500), Image.Resampling.LANCZOS).save(out / "welcome.png")
    im.resize((1024, 576), Image.Resampling.LANCZOS).save(out / "slide.png")
    render_loading(out)

if __name__ == "__main__":
    main()
