"""
Pack Wave 7 (Final Wave) 10-model 36-frame roll sequences into 6x6 WebP atlases
under assets/ship_sprites_3d/{pirates,misc,stations}/<tier>.webp (52/52 complete)
and generate a showcase contact sheet.
"""
import os
from PIL import Image, ImageDraw, ImageFont

IN_ROOT = "/tmp/wave7_renders"
OUT_BASE = "/Users/eriksr/Documents/GitHub/honor-fleet-game/assets/ship_sprites_3d"
SHOWCASE_PATH = os.path.join(IN_ROOT, "wave7_final_showcase.png")

MODELS = [
    ("pirates_escort",        "pirates",  "escort",        "PIRATE ESCORT (Corsair Scrap-Raider)"),
    ("pirates_cruiser",       "pirates",  "cruiser",       "PIRATE CRUISER (Corsair Heavy Hammerhead Raider)"),
    ("pirates_battlecruiser", "pirates",  "battlecruiser", "PIRATE BATTLECRUISER (Corsair Barbed-Wedge Warlord)"),
    ("pirates_station",       "pirates",  "station",       "PIRATE STATION (8-Spoke Armored Ring Bastion)"),
    ("misc_merchant",         "misc",     "merchant",      "MERCHANT / Q-SHIP (Bulk Container Freighter)"),
    ("misc_platform",         "misc",     "platform",      "MISSILE PLATFORM (Hexagonal Orbital Defense Pod)"),
    ("stations_depot",        "stations", "depot",         "ORBITAL DEPOT (4-Pier Logistics Hub & Propellant Tanks)"),
    ("stations_fort",         "stations", "fort",          "ORBITAL FORT (8-Pointed Battle Fortress & Cyan Core)"),
    ("stations_shipyard",     "stations", "shipyard",      "ORBITAL SHIPYARD (Dual-Bay Slipway Drydock & Gantries)"),
    ("stations_station",      "stations", "station",       "ORBITAL STATION (Tiered Hexagonal Command Hub)"),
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


def pack_model(key, rel_dir, tier_name):
    tdir = os.path.join(IN_ROOT, key)
    first = Image.open(os.path.join(tdir, "roll_00_000deg.png")).convert("RGBA")
    fw, fh = first.size
    atlas = Image.new("RGBA", (fw * 6, fh * 6), (0, 0, 0, 0))
    for idx in range(36):
        deg = idx * 10
        im = Image.open(os.path.join(tdir, f"roll_{idx:02d}_{deg:03d}deg.png")).convert("RGBA")
        col = idx % 6
        row = idx // 6
        atlas.paste(im, (col * fw, row * fh))
    out_dir = os.path.join(OUT_BASE, rel_dir)
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, f"{tier_name}.webp")
    atlas.save(out_path, "WEBP", quality=92, method=5)
    kb = os.path.getsize(out_path) / 1024.0
    print(f"PACKED {out_path} ({atlas.width}x{atlas.height}, {kb:.1f} KB)")
    return out_path


def build_showcase():
    W = 1520
    header_h = 92
    row_h = 186
    H = header_h + len(MODELS) * (row_h + 8) + 20
    canvas = Image.new("RGBA", (W, H), (12, 14, 20, 255))
    draw = ImageDraw.Draw(canvas)

    f_title = load_font(26)
    f_sub = load_font(14)
    f_lbl = load_font(16)
    f_col = load_font(12)

    draw.text((26, 18), "WAVE 7 (FINAL) — PIRATES, MERCHANTS, PLATFORMS & ORBITAL STATIONS (52/52 COMPLETE)", fill=(255, 168, 92, 255), font=f_title)
    draw.text((26, 50), "10 Models · 36-Frame (6x6) Longitudinal Roll Atlases · Cycles CPU Rusted Scrap, Commercial Freight & Industrial Orbital Steel Shaders", fill=(192, 204, 218, 255), font=f_sub)

    col_headers = [
        (26, "3/4 HERO BEAUTY"),
        (348, "0° TOP-DOWN"),
        (640, "60° ROLLING"),
        (932, "90° EDGE-ON"),
        (1224, "180° UNDERSIDE"),
    ]
    for cx, ctext in col_headers:
        draw.text((cx, 74), ctext, fill=(134, 218, 255, 255), font=f_col)

    for r_idx, (key, _rd, _tn, label) in enumerate(MODELS):
        y0 = header_h + r_idx * (row_h + 8)
        draw.rounded_rectangle(
            [16, y0, W - 16, y0 + row_h],
            radius=10,
            fill=(18, 21, 29, 255),
            outline=(86, 76, 68, 255),
            width=1,
        )
        draw.text((28, y0 + 10), label, fill=(238, 236, 230, 255), font=f_lbl)

        tdir = os.path.join(IN_ROOT, key)
        hero = Image.open(os.path.join(tdir, "hero.png")).convert("RGBA")
        hero.thumbnail((290, 146), Image.Resampling.LANCZOS)
        hx = 26 + (290 - hero.width) // 2
        hy = y0 + 34 + (146 - hero.height) // 2
        canvas.alpha_composite(hero, (hx, hy))

        samples = [
            (340, "roll_00_000deg.png"),
            (632, "roll_06_060deg.png"),
            (924, "roll_09_090deg.png"),
            (1216, "roll_18_180deg.png"),
        ]
        for sx, fname in samples:
            im = Image.open(os.path.join(tdir, fname)).convert("RGBA")
            im.thumbnail((276, 144), Image.Resampling.LANCZOS)
            px = sx + (276 - im.width) // 2
            py = y0 + 34 + (144 - im.height) // 2
            canvas.alpha_composite(im, (px, py))

    canvas.convert("RGB").save(SHOWCASE_PATH, "PNG")
    print(f"SHOWCASE_SAVED: {SHOWCASE_PATH} ({W}x{H})")


def main():
    for key, rel_dir, tier_name, _ in MODELS:
        pack_model(key, rel_dir, tier_name)
    build_showcase()


if __name__ == "__main__":
    main()
