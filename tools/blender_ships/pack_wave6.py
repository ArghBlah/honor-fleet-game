"""
Pack Wave 6 Solarian League Navy (SLN) 36-frame roll sequences into 6x6 WebP atlases
under assets/ship_sprites_3d/solarian/<tier>.webp and generate a showcase contact sheet.
"""
import os
from PIL import Image, ImageDraw, ImageFont

IN_ROOT = "/tmp/solarian_wave6_renders"
OUT_ROOT = "/Users/eriksr/Documents/GitHub/honor-fleet-game/assets/ship_sprites_3d/solarian"
SHOWCASE_PATH = os.path.join(IN_ROOT, "solarian_wave6_showcase.png")

TIERS = [
    ("escort", "SLN ESCORT (DD / FF — Broadsword / Defender)"),
    ("cruiser", "SLN CRUISER (CL / CA — Nevada / Indefatigable)"),
    ("battlecruiser", "SLN BATTLECRUISER (BC — Sovereign / Des Moines)"),
    ("waller", "SLN WALLER (DN / SD — Sovereign SD / Frontier)"),
    ("podnought", "SLN PODNOUGHT (SD(P) — Sovereign SD(P) / Indomitable)"),
    ("clac", "SLN LAC CARRIER (CLAC — Aegis / Invincible)"),
    ("lac", "SLN LAC SQUADRON (Valkyrie 3-Ship Swept-Diamond Wing)"),
]


def load_font(size):
    for path in (
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/System/Library/Fonts/SFNS.ttf",
    ):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


def pack_tier(tier_name):
    tdir = os.path.join(IN_ROOT, tier_name)
    first = Image.open(os.path.join(tdir, "roll_00_000deg.png")).convert("RGBA")
    fw, fh = first.size
    atlas = Image.new("RGBA", (fw * 6, fh * 6), (0, 0, 0, 0))
    for idx in range(36):
        deg = idx * 10
        im = Image.open(os.path.join(tdir, f"roll_{idx:02d}_{deg:03d}deg.png")).convert("RGBA")
        col = idx % 6
        row = idx // 6
        atlas.paste(im, (col * fw, row * fh))
    os.makedirs(OUT_ROOT, exist_ok=True)
    out_path = os.path.join(OUT_ROOT, f"{tier_name}.webp")
    atlas.save(out_path, "WEBP", quality=92, method=5)
    kb = os.path.getsize(out_path) / 1024.0
    print(f"PACKED {out_path} ({atlas.width}x{atlas.height}, {kb:.1f} KB)")
    return out_path


def build_showcase():
    W = 1520
    header_h = 92
    row_h = 192
    H = header_h + len(TIERS) * (row_h + 8) + 20
    canvas = Image.new("RGBA", (W, H), (10, 14, 24, 255))
    draw = ImageDraw.Draw(canvas)

    f_title = load_font(26)
    f_sub = load_font(14)
    f_lbl = load_font(16)
    f_col = load_font(12)

    draw.text((26, 18), "WAVE 6 — SOLARIAN LEAGUE NAVY (SLN) 3D ROLL-SPRITE FLEET", fill=(238, 206, 134, 255), font=f_title)
    draw.text((26, 50), "7 Hull Classes · 36-Frame (6x6) Longitudinal Roll Atlases · Cycles CPU Platinum-Silver, Royal Blue, Gold & Sky-Cyan Shaders", fill=(186, 206, 232, 255), font=f_sub)

    col_headers = [
        (26, "3/4 HERO BEAUTY"),
        (348, "0° DORSAL (TOP)"),
        (640, "60° ROLLING"),
        (932, "90° BROADSIDE"),
        (1224, "180° VENTRAL (KEEL)"),
    ]
    for cx, ctext in col_headers:
        draw.text((cx, 74), ctext, fill=(134, 218, 255, 255), font=f_col)

    for r_idx, (tier_name, label) in enumerate(TIERS):
        y0 = header_h + r_idx * (row_h + 8)
        draw.rounded_rectangle(
            [16, y0, W - 16, y0 + row_h],
            radius=10,
            fill=(16, 22, 36, 255),
            outline=(72, 96, 142, 255),
            width=1,
        )
        draw.text((28, y0 + 10), label, fill=(236, 242, 250, 255), font=f_lbl)

        tdir = os.path.join(IN_ROOT, tier_name)
        hero = Image.open(os.path.join(tdir, "hero.png")).convert("RGBA")
        hero.thumbnail((290, 152), Image.Resampling.LANCZOS)
        hx = 26 + (290 - hero.width) // 2
        hy = y0 + 34 + (152 - hero.height) // 2
        canvas.alpha_composite(hero, (hx, hy))

        samples = [
            (340, "roll_00_000deg.png"),
            (632, "roll_06_060deg.png"),
            (924, "roll_09_090deg.png"),
            (1216, "roll_18_180deg.png"),
        ]
        for sx, fname in samples:
            im = Image.open(os.path.join(tdir, fname)).convert("RGBA")
            im.thumbnail((276, 150), Image.Resampling.LANCZOS)
            px = sx + (276 - im.width) // 2
            py = y0 + 34 + (150 - im.height) // 2
            canvas.alpha_composite(im, (px, py))

    canvas.convert("RGB").save(SHOWCASE_PATH, "PNG")
    print(f"SHOWCASE_SAVED: {SHOWCASE_PATH} ({W}x{H})")


def main():
    for tier_name, _ in TIERS:
        pack_tier(tier_name)
    build_showcase()


if __name__ == "__main__":
    main()
