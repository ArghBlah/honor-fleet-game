#!/usr/bin/env python3
"""
Pack 36-frame Blender PNG roll renders into 6x6 WebP sprite atlases for Godot
and generate the labeled 7-Hull Wave 4 Silesian Confederacy Navy Showcase Contact Sheet.
"""
import os
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = "/Users/eriksr/Documents/GitHub/honor-fleet-game"
OUT_ATLAS_DIR = os.path.join(REPO_ROOT, "assets/ship_sprites_3d/silesia")
RENDERS_ROOT = "/tmp/silesia_wave4_renders"
SHOWCASE_PATH = "/tmp/silesia_wave4_renders/silesia_wave4_showcase.png"

TIERS = [
    ("escort", "SCN ESCORT (DD / FF — Gryf / Cheslav)", (320, 128)),
    ("cruiser", "SCN CRUISER (CL / CA — Korsarz / Krak)", (320, 128)),
    ("battlecruiser", "SCN BATTLECRUISER (BC — Hetman / Husarz)", (320, 128)),
    ("waller", "SCN WALLER (DN / SD — Jagiello / Sobieski)", (320, 128)),
    ("podnought", "SCN PODNOUGHT (SD(P) — Sarmata / Kresy)", (320, 128)),
    ("clac", "SCN LAC CARRIER (CLAC — Batory)", (320, 128)),
    ("lac", "SCN LAC SQUADRON (3-Ship Heavy Twin-Fork Gunship Wing)", (256, 256)),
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
    sheet = Image.new("RGB", (w, h), (10, 14, 13))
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

    draw.rectangle([0, 0, w, hdr_h], fill=(16, 22, 20))
    draw.text((24, 14), "WAVE 4 — SILESIAN CONFEDERACY NAVY (SCN) 3D ROLL-SPRITE FLEET", fill=(122, 238, 194), font=font_title)
    draw.text((24, 44), "7 Hull Classes · 36-Frame (6x6) Longitudinal Roll Atlases · Cycles CPU Weathered Olive-Drab, Ochre & Seafoam-Mint Shaders", fill=(186, 206, 188), font=font_sub)

    col_xs = [24, 340, 632, 924, 1216]
    col_titles = ["3/4 HERO BEAUTY", "0° DORSAL (TOP)", "60° ROLLING", "90° BROADSIDE", "180° VENTRAL (KEEL)"]
    for cx, ct in zip(col_xs, col_titles):
        draw.text((cx + 8, hdr_h - 19), ct, fill=(235, 192, 92), font=font_sm)

    for idx, (tier, label, _) in enumerate(TIERS):
        y0 = hdr_h + 10 + idx * row_h
        draw.rounded_rectangle([16, y0, w - 16, y0 + row_h - 10], radius=8, fill=(15, 20, 18), outline=(56, 78, 66), width=1)
        draw.text((28, y0 + 8), label, fill=(232, 238, 232), font=font_lbl)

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
