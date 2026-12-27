"""Renders all 52 .glb tiles via Blender Cycles to /tmp/hof_showcase_tiles/ (mode=render)
and composes two crisp labeled showcase PNGs via python3 + PIL (mode=compose):
  1. docs/fleet_3d_showcase_navies.png           (6 Major Navies x 7 classes = 42 ships)
  2. docs/fleet_3d_showcase_pirates_stations.png (4 Pirates + 2 Misc + 4 Stations = 10 models)
"""

import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
MODELS_ROOT = os.path.join(REPO_ROOT, "assets", "ship_models")
DOCS_DIR = os.path.join(REPO_ROOT, "docs")
TILES_DIR = "/tmp/hof_showcase_tiles"

MAJOR_NAVIES = [
    ("manticore", "RMN"),
    ("haven", "RHN"),
    ("andermani", "IAN"),
    ("silesia", "SCN"),
    ("grayson", "GSN"),
    ("solarian", "SLN"),
]
NAVY_CLASSES = [
    ("escort", "Escort"),
    ("cruiser", "Cruiser"),
    ("battlecruiser", "BC"),
    ("waller", "Waller"),
    ("podnought", "SD(P)"),
    ("clac", "CLAC"),
    ("lac", "LAC"),
]
SPECIAL_SPECS = [
    ("pirates/escort.glb", "PIR Escort", 1.24),
    ("pirates/cruiser.glb", "PIR Cruiser", 1.24),
    ("pirates/battlecruiser.glb", "PIR Battlecruiser", 1.24),
    ("pirates/station.glb", "PIR Corsair Base", 1.38),
    ("misc/merchant.glb", "Commercial Merchie", 1.24),
    ("misc/platform.glb", "Missile Platform", 1.38),
    ("stations/station.glb", "Orbital Station", 1.38),
    ("stations/depot.glb", "Fleet Supply Depot", 1.38),
    ("stations/shipyard.glb", "Orbital Shipyard", 1.36),
    ("stations/fort.glb", "Orbital Battle Fort", 1.38),
]


def render_tiles_blender():
    import bpy
    from mathutils import Vector

    os.makedirs(TILES_DIR, exist_ok=True)

    def _setup_scene(res_w, res_h, samples, ortho_scale):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.render.engine = 'CYCLES'
        scene.cycles.device = 'CPU'
        scene.cycles.samples = samples
        scene.cycles.use_denoising = True
        scene.render.resolution_x = res_w
        scene.render.resolution_y = res_h
        scene.render.resolution_percentage = 100
        scene.render.film_transparent = False
        scene.render.image_settings.file_format = 'PNG'

        world = bpy.data.worlds.new("ShowcaseWorld")
        scene.world = world
        if world.node_tree:
            bg = world.node_tree.nodes.get("Background")
            if bg:
                bg.inputs[0].default_value = (0.012, 0.018, 0.032, 1.0)
                bg.inputs[1].default_value = 0.65

        def _add_sun(name, rot_deg, energy, color):
            ld = bpy.data.lights.new(name=name, type='SUN')
            ld.energy = energy
            ld.color = color
            ld.angle = math.radians(2.5)
            lo = bpy.data.objects.new(name, ld)
            lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
            scene.collection.objects.link(lo)

        _add_sun("KeyLight", (38, 18, -32), 4.2, (1.0, 0.97, 0.92))
        _add_sun("RimLight", (-45, -25, 145), 1.8, (0.58, 0.82, 1.0))
        _add_sun("FillLight", (70, -40, 60), 0.7, (0.72, 0.80, 0.94))

        cam_data = bpy.data.cameras.new("ShowcaseCam")
        cam_data.type = 'ORTHO'
        cam_data.ortho_scale = ortho_scale
        cam_obj = bpy.data.objects.new("ShowcaseCam", cam_data)
        scene.collection.objects.link(cam_obj)
        scene.camera = cam_obj
        cam_pos = Vector((0.36, -0.78, 1.08))
        cam_obj.location = cam_pos
        direction = (Vector((0.0, 0.0, 0.0)) - cam_pos).normalized()
        cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
        return scene

    for fac_key, _ in MAJOR_NAVIES:
        for cls_key, _ in NAVY_CLASSES:
            glb_p = os.path.join(MODELS_ROOT, fac_key, f"{cls_key}.glb")
            tile_p = os.path.join(TILES_DIR, f"{fac_key}_{cls_key}.png")
            sc = 1.24 if cls_key != "lac" else 1.28
            scene = _setup_scene(340, 200, 14, sc)
            bpy.ops.import_scene.gltf(filepath=glb_p)
            scene.render.filepath = tile_p
            bpy.ops.render.render(write_still=True)

    for rel_p, _, sc in SPECIAL_SPECS:
        glb_p = os.path.join(MODELS_ROOT, rel_p)
        tile_p = os.path.join(TILES_DIR, rel_p.replace("/", "_").replace(".glb", ".png"))
        scene = _setup_scene(380, 240, 16, sc)
        bpy.ops.import_scene.gltf(filepath=glb_p)
        scene.render.filepath = tile_p
        bpy.ops.render.render(write_still=True)

    print(f"[showcase] Rendered all 52 tiles to {TILES_DIR}")


def compose_sheets_pil():
    from PIL import Image, ImageDraw, ImageFont

    def _compose_grid(tiles, cols, rows, title, subtitle, out_path, tile_w, tile_h):
        pad = 14
        header_h = 84
        label_h = 28
        cell_w = tile_w
        cell_h = tile_h + label_h
        canvas_w = pad + cols * (cell_w + pad)
        canvas_h = header_h + pad + rows * (cell_h + pad)

        img = Image.new("RGB", (canvas_w, canvas_h), (8, 13, 24))
        draw = ImageDraw.Draw(img)

        try:
            font_title = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 28)
            font_sub = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 16)
            font_lbl = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 14)
        except Exception:
            font_title = ImageFont.load_default()
            font_sub = ImageFont.load_default()
            font_lbl = ImageFont.load_default()

        draw.text((pad + 4, 14), title, fill=(235, 242, 252), font=font_title)
        draw.text((pad + 4, 50), subtitle, fill=(148, 174, 206), font=font_sub)

        for idx, (label, png_path) in enumerate(tiles):
            r = idx // cols
            c = idx % cols
            x0 = pad + c * (cell_w + pad)
            y0 = header_h + pad + r * (cell_h + pad)
            tile_im = Image.open(png_path).convert("RGB")
            if tile_im.size != (tile_w, tile_h):
                tile_im = tile_im.resize((tile_w, tile_h), Image.Resampling.LANCZOS)
            img.paste(tile_im, (x0, y0))
            draw.rectangle([x0, y0, x0 + cell_w - 1, y0 + cell_h - 1], outline=(42, 62, 92), width=1)
            draw.rectangle([x0 + 1, y0 + tile_h, x0 + cell_w - 2, y0 + cell_h - 2], fill=(14, 22, 38))
            draw.text((x0 + 8, y0 + tile_h + 6), label, fill=(214, 226, 242), font=font_lbl)

        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        img.save(out_path, optimize=True)
        print(f"[showcase] Saved {out_path} ({canvas_w}x{canvas_h})")

    navy_tiles = []
    for fac_key, fac_tag in MAJOR_NAVIES:
        for cls_key, cls_lbl in NAVY_CLASSES:
            navy_tiles.append((f"{fac_tag} {cls_lbl}", os.path.join(TILES_DIR, f"{fac_key}_{cls_key}.png")))

    _compose_grid(
        navy_tiles, cols=7, rows=6,
        title="HONOR OF THE FLEET — BUILD 356: 6 MAJOR NAVIES — INTRO-PAINTING REDESIGN (42/52 MODELS)",
        subtitle="Sculpted Honorverse Faceted Hulls • ~55/45 PBR Livery • Continuous Real-Time Roll in Godot 4.8",
        out_path=os.path.join(DOCS_DIR, "fleet_3d_showcase_navies.png"),
        tile_w=340, tile_h=200,
    )

    special_tiles = []
    for rel_p, lbl, _ in SPECIAL_SPECS:
        special_tiles.append((lbl, os.path.join(TILES_DIR, rel_p.replace("/", "_").replace(".glb", ".png"))))

    _compose_grid(
        special_tiles, cols=5, rows=2,
        title="HONOR OF THE FLEET — BUILD 356: PIRATES, MERCHANTS & ORBITAL STATIONS (10/52 MODELS)",
        subtitle="Pirates (4) • Commercial Freighter & Missile Platform (2) • Orbital Stations, Depot, Shipyard & Battle Fort (4)",
        out_path=os.path.join(DOCS_DIR, "fleet_3d_showcase_pirates_stations.png"),
        tile_w=380, tile_h=240,
    )


if __name__ == "__main__":
    if "--compose" in sys.argv:
        compose_sheets_pil()
    else:
        render_tiles_blender()
