#!/usr/bin/env python3
"""
Pack 36-frame Blender PNG roll renders into 6x6 WebP sprite atlases for Godot
and generate the labeled 7-Hull Wave 3 Imperial Andermani Showcase Contact Sheet.
"""
import os
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = "/Users/eriksr/Documents/GitHub/honor-fleet-game"
OUT_ATLAS_DIR = os.path.join(REPO_ROOT, "assets/ship_sprites_3d/andermani")
RENDERS_ROOT = "/tmp/andermani_wave3_renders"
SHOWCASE_PATH = "/tmp/andermani_wave3_renders/andermani_wave3_showcase.png"

TIERS = [
    ("escort", "IAN ESCORT (DD / FF — Gepard / Falke)", (320, 128)),
    ("cruiser", "IAN CRUISER (CL / CA — Prinz Adalbert / Prinz Eugen)", (320, 128)),
    ("battlecruiser", "IAN BATTLECRUISER (BC — Derfflinger / Seydlitz)", (320, 128)),
    ("waller", "IAN WALLER (DN / SD — Kaiser Wilhelm / Friedrich der Grosse)", (320, 128)),
    ("podnought", "IAN PODNOUGHT (SD(P) — Asgard / Bismarck)", (320, 128)),
    ("clac", "IAN LAC CARRIER (CLAC — Lützow)", (320, 128)),
    ("lac", "IAN LAC SQUADRON (3-Ship Heavy Canard Gunship Wing)", (256, 256)),
]


def load_frame(tier, idx):
    deg = idx * 10
    p = os.path.join(RENDERS_ROOT, tier, f"roll_{idx:02d}_{deg:03d}deg.png")
    return Image.open(p).convert("RGBA")


def load_hero(tier):
    return Image.open(os.path.join(RENDERS_ROOT, tier, "hero.png")).convert("RGBA")


def pack_atlas(tier, frame_size):
    fw, fh = frame_size
    atlas = Image.new("RGBA", (fw * 6, fh * 6), (0, 0, 0, 0))
    for i in range(36):
        im = load_frame(tier, i)
        if im.size != (fw, fh):
            im = im.resize((fw, fh), Image.Resampling.LANCZOS)
        col = i % 6
        row = i // 6
        atlas.paste(im, (col * fw, row * fh), im)
    out_path = os.path.join(OUT_ATLAS_DIR, f"{tier}.webp")
    atlas.save(out_path, "WEBP", quality=90, method=4)
    kb = os.path.getsize(out_path) / 1024.0
    print(f"PACKED {out_path} ({atlas.size[0]}x{atlas.size[1]}, {kb:.1f} KB)")
    return atlas


def build_showcase():
    row_h = 196
    hdr_h = 92
    w = 1520
    h = hdr_h + row_h * len(TIERS) + 24
    sheet = Image.new("RGB", (w, h), (10, 12, 18))
    draw = ImageDraw.Draw(sheet)

    try:
        font_title = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 24)
        font_sub = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 14)
        font_lbl = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 15)
        font_sm = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 12)
    except Exception:
        font_title = ImageFont.load_default()
        font_sub = font_title
        font_lbl = font_title
        font_sm = font_title

    draw.rectangle([0, 0, w, hdr_h], fill=(16, 20, 28))
    draw.text((24, 14), "WAVE 3 — IMPERIAL ANDERMANI NAVY (IAN) 3D ROLL-SPRITE FLEET", fill=(235, 198, 108), font=font_title)
    draw.text((24, 44), "7 Hull Classes · 36-Frame (6x6) Longitudinal Roll Atlases · Cycles CPU Prussian Steel, Crimson & Brass Shaders", fill=(168, 198, 224), font=font_sub)

    col_xs = [24, 340, 632, 924, 1216]
    col_titles = ["3/4 HERO BEAUTY", "0° DORSAL (TOP)", "60° ROLLING", "90° BROADSIDE", "180° VENTRAL (KEEL)"]
    for cx, ct in zip(col_xs, col_titles):
        draw.text((cx + 8, hdr_h - 19), ct, fill=(118, 218, 245), font=font_sm)

    for idx, (tier, label, _) in enumerate(TIERS):
        y0 = hdr_h + 10 + idx * row_h
        draw.rounded_rectangle([16, y0, w - 16, y0 + row_h - 10], radius=8, fill=(16, 19, 26), outline=(72, 66, 48), width=1)
        draw.text((28, y0 + 8), label, fill=(232, 236, 242), font=font_lbl)

        hero = load_hero(tier)
        hero.thumbnail((296, 150), Image.Resampling.LANCZOS)
        hx = col_xs[0] + (296 - hero.width) // 2
        hy = y0 + 30 + (150 - hero.height) // 2
        sheet.paste(hero, (hx, hy), hero)

        for c_i, f_idx in enumerate([0, 6, 9, 18]):
            fr = load_frame(tier, f_idx)
            fr.thumbnail((276, 146), Image.Resampling.LANCZOS)
            fx = col_xs[c_i + 1] + (276 - fr.width) // 2
            fy = y0 + 32 + (146 - fr.height) // 2
            sheet.paste(fr, (fx, fy), fr)

    os.makedirs(os.path.dirname(SHOWCASE_PATH), exist_ok=True)
    sheet.save(SHOWCASE_PATH, "PNG")
    print(f"SHOWCASE_SAVED: {SHOWCASE_PATH} ({w}x{h})")


def main():
    os.makedirs(OUT_ATLAS_DIR, exist_ok=True)
    for tier, _, fsize in TIERS:
        pack_atlas(tier, fsize)
    build_showcase()


if __name__ == "__main__":
    main()
