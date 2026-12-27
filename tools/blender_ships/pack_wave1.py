#!/usr/bin/env python3
"""
Pack 36-frame Blender PNG roll renders into 6x6 WebP sprite atlases for Godot
and generate the labeled 7-Hull Wave 1 RMN Showcase Contact Sheet.
"""
import os
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = "/Users/eriksr/Documents/GitHub/honor-fleet-game"
OUT_ATLAS_DIR = os.path.join(REPO_ROOT, "assets/ship_sprites_3d/manticore")
RENDERS_ROOT = "/tmp/rmn_wave1_renders"
V3_FRAMES_DIR = "/tmp/hms_fearless_test/frames_v3"
V3_HERO_PATH = "/tmp/hms_fearless_test/hms_fearless_v3_hero.png"
SHOWCASE_PATH = "/tmp/hms_fearless_test/rmn_wave1_showcase.png"

TIERS = [
    ("escort", "RMN ESCORT (DD / FF)", (320, 128)),
    ("cruiser", "RMN CRUISER (CL / CA — HMS Fearless v3)", (320, 128)),
    ("battlecruiser", "RMN BATTLECRUISER (BC)", (320, 128)),
    ("waller", "RMN WALLER (DN / SD)", (320, 128)),
    ("podnought", "RMN PODNOUGHT (SD(P))", (320, 128)),
    ("clac", "RMN LAC CARRIER (CLAC)", (320, 128)),
    ("lac", "RMN LAC SQUADRON (3-Ship V-Formation)", (256, 256)),
]


def load_frame(tier, idx):
    deg = idx * 10
    if tier == "cruiser" and os.path.isdir(V3_FRAMES_DIR):
        p = os.path.join(V3_FRAMES_DIR, f"roll_{idx:02d}_{deg:03d}deg.png")
        if os.path.exists(p):
            return Image.open(p).convert("RGBA")
    p = os.path.join(RENDERS_ROOT, tier, f"roll_{idx:02d}_{deg:03d}deg.png")
    return Image.open(p).convert("RGBA")


def load_hero(tier):
    if tier == "cruiser" and os.path.exists(V3_HERO_PATH):
        return Image.open(V3_HERO_PATH).convert("RGBA")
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
    # Showcase: 7 rows (one per RMN class) showing Hero 3/4 + 0° (Dorsal) + 60° (Roll) + 90° (Broadside Edge) + 180° (Ventral)
    row_h = 196
    hdr_h = 74
    w = 1520
    h = hdr_h + row_h * len(TIERS) + 24
    sheet = Image.new("RGB", (w, h), (9, 13, 21))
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

    draw.rectangle([0, 0, w, hdr_h], fill=(14, 21, 34))
    draw.text((24, 16), "WAVE 1 — ROYAL MANTICORAN NAVY (RMN) 3D ROLL-SPRITE FLEET", fill=(232, 206, 132), font=font_title)
    draw.text((24, 48), "7 Hull Classes · 36-Frame (6x6) Longitudinal Roll Atlases · Cycles CPU Concept-Art Shaders", fill=(150, 195, 220), font=font_sub)

    col_xs = [24, 340, 632, 924, 1216]
    col_titles = ["3/4 HERO BEAUTY", "0° DORSAL (TOP)", "60° ROLLING", "90° BROADSIDE", "180° VENTRAL (KEEL)"]
    for cx, ct in zip(col_xs, col_titles):
        draw.text((cx + 8, hdr_h - 20), ct, fill=(115, 190, 215), font=font_sm)

    for idx, (tier, label, _) in enumerate(TIERS):
        y0 = hdr_h + 10 + idx * row_h
        # Row card background
        draw.rounded_rectangle([16, y0, w - 16, y0 + row_h - 10], radius=8, fill=(14, 20, 31), outline=(42, 62, 86), width=1)
        draw.text((28, y0 + 8), label, fill=(238, 228, 195), font=font_lbl)

        # Hero thumb
        hero = load_hero(tier)
        hero.thumbnail((296, 150), Image.Resampling.LANCZOS)
        hx = col_xs[0] + (296 - hero.width) // 2
        hy = y0 + 30 + (150 - hero.height) // 2
        sheet.paste(hero, (hx, hy), hero)

        # Roll angle samples: 0°, 60°, 90°, 180°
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
