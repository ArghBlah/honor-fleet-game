"""Renders a 6-panel close-zoom orthographic inspection sheet directly from the exported .glb files
(RMN Medusa SD(P) and RMN Fearless CA at 0°, 42°, and 90° roll) using the same 3-point naval lighting
as Ship3DLayer, so we can visually inspect the exact exported geometry and 55/45 paint livery.
"""

import math
import os
import bpy
from mathutils import Euler, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
MEDUSA_GLB = os.path.join(REPO_ROOT, "assets", "ship_models", "manticore", "podnought.glb")
FEARLESS_GLB = os.path.join(REPO_ROOT, "assets", "ship_models", "manticore", "cruiser.glb")
OUT_PNG = os.path.join(REPO_ROOT, "docs", "pilot_preview_medusa_fearless.png")


def import_glb_as_root(glb_path, name, loc, yaw_deg, roll_deg, scale=1.0):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=glb_path)
    new_objs = [o for o in bpy.context.scene.objects if o not in before]
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    for o in new_objs:
        if o.parent is None:
            o.parent = root
    root.location = Vector(loc)
    # Blender's glTF importer converts Y-up glTF back to Blender Z-up (+X bow, +Z dorsal)!
    # So roll_deg=0 shows dorsal (+Z) straight at camera; roll_deg=90 shows broadside.
    root.rotation_mode = 'ZYX'
    root.rotation_euler = Euler((math.radians(roll_deg), 0.0, math.radians(yaw_deg)), 'ZYX')
    root.scale = Vector((scale, scale, scale))
    return root


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 960
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = OUT_PNG

    # Deep space tactical map backdrop (#060B12)
    world = bpy.data.worlds.new("TacticalSpace")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.008, 0.015, 0.028, 1.0)
        bg.inputs["Strength"].default_value = 0.45

    # Orthographic camera looking straight down -Z (identical to Ship3DLayer)
    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = 3.55
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    cam_obj.location = (0.0, 0.0, 10.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # 3-point naval starlight rig matching Ship3DLayer
    def add_sun(name, rot_deg, energy, color):
        ld = bpy.data.lights.new(name, type='SUN')
        ld.energy = energy
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        bpy.context.collection.objects.link(lo)

    add_sun("KeyStar", (36, 32, -25), 4.2, (1.0, 0.97, 0.92))
    add_sun("CoolFill", (-42, -38, 20), 1.4, (0.56, 0.76, 0.98))
    add_sun("RimLight", (62, -18, 160), 1.1, (0.80, 0.92, 1.0))

    # Top row: Medusa SD(P) at 0°, 42°, 90° roll
    import_glb_as_root(MEDUSA_GLB, "Medusa_0",  (-1.12,  0.52, 0.0), 16.0,  0.0, 1.02)
    import_glb_as_root(MEDUSA_GLB, "Medusa_42", ( 0.00,  0.52, 0.0), 16.0, 42.0, 1.02)
    import_glb_as_root(MEDUSA_GLB, "Medusa_90", ( 1.12,  0.52, 0.0), 16.0, 90.0, 1.02)

    # Bottom row: Fearless CA at 0°, 42°, 90° roll
    import_glb_as_root(FEARLESS_GLB, "Fearless_0",  (-1.12, -0.52, 0.0), 16.0,  0.0, 1.00)
    import_glb_as_root(FEARLESS_GLB, "Fearless_42", ( 0.00, -0.52, 0.0), 16.0, 42.0, 1.00)
    import_glb_as_root(FEARLESS_GLB, "Fearless_90", ( 1.12, -0.52, 0.0), 16.0, 90.0, 1.00)

    os.makedirs(os.path.dirname(OUT_PNG), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print(f"[render_pilot_preview] Saved {OUT_PNG}")


if __name__ == "__main__":
    main()
