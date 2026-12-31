"""Render clean-alpha 1024x1024 space terrain sprites directly in Blender (film_transparent=True).

Zero black-background keying holes! Outputs PNGs to /tmp/hf_terrain_raw/ and encodes
crisp RGBA WebPs under assets/terrain/:
  - asteroid_a.webp      (chunky silicate-iron cratered asteroid)
  - asteroid_b.webp      (elongated jagged fractured carbonaceous/metallic asteroid)
  - moon_cratered.webp   (spherical cratered moon with basaltic maria & curved terminator)

Run via:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/render_terrain_sprites.py
"""

import math
import os
import subprocess
import bpy
import bmesh
import numpy as np
from mathutils import Vector, noise

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
TERRAIN_DIR = os.path.join(REPO_ROOT, "assets", "terrain")
TMP_DIR = "/tmp/hf_terrain_raw"
RES = 1024


def _reset_scene(samples=36):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = RES
    scene.render.resolution_y = RES
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("SpaceTerrainWorld")
    scene.world = world
    if world.node_tree:
        bg = world.node_tree.nodes.get("Background")
        if bg:
            # Subtle cool deep-space ambient bounce so shadowed craters stay dark & dramatic (zero holes)
            bg.inputs[0].default_value = (0.04, 0.065, 0.12, 1.0)
            bg.inputs[1].default_value = 0.24

    def _add_sun(name, pos, energy, color, angle_deg=1.8):
        ld = bpy.data.lights.new(name=name, type="SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(angle_deg)
        lo = bpy.data.objects.new(name, ld)
        lo.location = Vector(pos)
        direction = (Vector((0.0, 0.0, 0.0)) - Vector(pos)).normalized()
        lo.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    # Strong warm-neutral solar key + restrained cool nebular fill + crisp rim (photorealistic space rock)
    _add_sun("SolarKey", (4.5, 3.0, 3.6), 3.6, (1.0, 0.94, 0.86), angle_deg=1.4)
    _add_sun("NebulaFill", (-4.2, -3.5, 1.6), 0.42, (0.42, 0.62, 0.92), angle_deg=16.0)
    _add_sun("RimLight", (-3.2, 4.2, -1.2), 0.95, (0.68, 0.82, 1.0), angle_deg=6.0)

    cam_data = bpy.data.cameras.new("TerrainCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.45
    cam_obj = bpy.data.objects.new("TerrainCam", cam_data)
    cam_obj.location = Vector((0.0, 0.0, 6.0))
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return scene


def _build_rock_material(name, base_dark, base_mid, base_light, metallic=0.14, rough_base=0.82, bump_str=0.45):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")

    n_macro = nt.nodes.new("ShaderNodeTexNoise")
    n_macro.noise_type = "FBM"
    n_macro.inputs["Scale"].default_value = 3.2
    n_macro.inputs["Detail"].default_value = 8.0
    n_macro.inputs["Roughness"].default_value = 0.62
    nt.links.new(tex_coord.outputs["Object"], n_macro.inputs["Vector"])

    n_micro = nt.nodes.new("ShaderNodeTexNoise")
    n_micro.noise_type = "MULTIFRACTAL"
    n_micro.inputs["Scale"].default_value = 18.0
    n_micro.inputs["Detail"].default_value = 10.0
    n_micro.inputs["Roughness"].default_value = 0.65
    nt.links.new(tex_coord.outputs["Object"], n_micro.inputs["Vector"])

    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "F1"
    vor.inputs["Scale"].default_value = 9.5
    nt.links.new(tex_coord.outputs["Object"], vor.inputs["Vector"])

    mix_col = nt.nodes.new("ShaderNodeMix")
    mix_col.data_type = "FLOAT"
    mix_col.inputs["Factor"].default_value = 0.42
    nt.links.new(n_macro.outputs["Fac"], mix_col.inputs["A"])
    nt.links.new(n_micro.outputs["Fac"], mix_col.inputs["B"])

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    elems = ramp.color_ramp.elements
    elems[0].position = 0.24
    elems[0].color = (*base_dark, 1.0)
    elems[1].position = 0.78
    elems[1].color = (*base_light, 1.0)
    mid_e = ramp.color_ramp.elements.new(0.52)
    mid_e.color = (*base_mid, 1.0)
    nt.links.new(mix_col.outputs["Result"], ramp.inputs["Fac"])

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = 0.35
    nt.links.new(ramp.outputs["Color"], ao.inputs["Color"])

    ao_mix = nt.nodes.new("ShaderNodeMix")
    ao_mix.data_type = "RGBA"
    ao_mix.blend_type = "MULTIPLY"
    ao_mix.inputs["Factor"].default_value = 0.58
    nt.links.new(ramp.outputs["Color"], ao_mix.inputs["A"])
    nt.links.new(ao.outputs["AO"], ao_mix.inputs["B"])
    nt.links.new(ao_mix.outputs["Result"], bsdf.inputs["Base Color"])

    rough_map = nt.nodes.new("ShaderNodeMapRange")
    rough_map.inputs["From Min"].default_value = 0.2
    rough_map.inputs["From Max"].default_value = 0.8
    rough_map.inputs["To Min"].default_value = max(0.35, rough_base - 0.14)
    rough_map.inputs["To Max"].default_value = min(0.98, rough_base + 0.12)
    nt.links.new(n_micro.outputs["Fac"], rough_map.inputs["Value"])
    nt.links.new(rough_map.outputs["Result"], bsdf.inputs["Roughness"])

    bump_mix = nt.nodes.new("ShaderNodeMath")
    bump_mix.operation = "MULTIPLY_ADD"
    bump_mix.inputs[1].default_value = 0.55
    nt.links.new(n_micro.outputs["Fac"], bump_mix.inputs[0])
    nt.links.new(vor.outputs["Distance"], bump_mix.inputs[2])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_str
    bump.inputs["Distance"].default_value = 0.04
    nt.links.new(bump_mix.outputs["Value"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def _apply_craters(verts, craters):
    for c_dir, c_rad, c_depth, rim_h in craters:
        cn = Vector(c_dir).normalized()
        for v in verts:
            vn = v.co.normalized()
            ang = vn.angle(cn, 0.0)
            if ang < c_rad * 1.45:
                t = ang / c_rad
                if t < 1.0:
                    # Smooth bowl depression
                    bowl = (1.0 - t * t) ** 1.35
                    v.co -= vn * (c_depth * bowl)
                else:
                    # Subtle raised ejecta rim
                    rt = (t - 1.0) / 0.45
                    rim = math.sin(max(0.0, min(1.0, rt)) * math.pi)
                    v.co += vn * (rim_h * rim)


def _create_asteroid(name, stretch, seed, n_craters, mat, jagged=False):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=5, radius=0.92)
    rng = np.random.default_rng(seed)

    # Low-frequency asymmetric potato/fracture shaping
    seed_vec = Vector((float(rng.uniform(-10, 10)), float(rng.uniform(-10, 10)), float(rng.uniform(-10, 10))))
    for v in bm.verts:
        p = v.co + seed_vec
        n1 = noise.noise(p * 1.15)
        n2 = noise.noise(p * 2.65)
        n3 = noise.noise(p * 5.8)
        if jagged:
            # Stepped rocky fracture ridges
            ridge = 1.0 - abs(noise.noise(p * 2.1))
            disp = n1 * 0.22 + (ridge - 0.5) * 0.24 + n2 * 0.09 + n3 * 0.032
        else:
            disp = n1 * 0.20 + n2 * 0.095 + n3 * 0.036
        v.co *= (1.0 + disp)
        v.co.x *= stretch[0]
        v.co.y *= stretch[1]
        v.co.z *= stretch[2]

    craters = []
    for _ in range(n_craters):
        cd = Vector((float(rng.normal()), float(rng.normal()), float(rng.normal())))
        if cd.length < 1e-4:
            continue
        cr = float(rng.uniform(0.14, 0.42))
        craters.append((cd, cr, cr * 0.26, cr * 0.09))
    _apply_craters(bm.verts, craters)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj.rotation_euler = (math.radians(18.0), math.radians(-12.0), math.radians(26.0))
    bpy.context.collection.objects.link(obj)
    return obj


def _create_moon(name, mat):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1.02)
    rng = np.random.default_rng(7711)
    craters = []
    # Mix of iconic large basins and crisp smaller pockmarks
    for _ in range(5):
        cd = Vector((float(rng.normal()), float(rng.normal()), float(rng.normal())))
        if cd.length > 1e-4:
            craters.append((cd, float(rng.uniform(0.24, 0.40)), 0.028, 0.011))
    for _ in range(36):
        cd = Vector((float(rng.normal()), float(rng.normal()), float(rng.normal())))
        if cd.length > 1e-4:
            cr = float(rng.uniform(0.055, 0.16))
            craters.append((cd, cr, cr * 0.095, cr * 0.038))
    _apply_craters(bm.verts, craters)

    # Subtle highland micro-relief
    for v in bm.verts:
        p = v.co * 4.2 + Vector((3.1, 1.7, 8.4))
        v.co *= (1.0 + noise.noise(p) * 0.008)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def _encode_webp(png_path, webp_path):
    subprocess.run(
        ["/opt/homebrew/bin/cwebp", "-q", "90", "-alpha_q", "100", "-m", "6", png_path, "-o", webp_path],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    print(f"[terrain] Encoded {webp_path} ({os.path.getsize(webp_path)/1024.0:.1f} KB)")


def main():
    os.makedirs(TMP_DIR, exist_ok=True)
    os.makedirs(TERRAIN_DIR, exist_ok=True)

    # 1. Asteroid A — chunky silicate-iron cratered rock
    scene = _reset_scene(samples=36)
    mat_a = _build_rock_material(
        "AsteroidA_Mat",
        base_dark=(0.045, 0.042, 0.040),
        base_mid=(0.12, 0.115, 0.110),
        base_light=(0.24, 0.225, 0.205),
        metallic=0.22, rough_base=0.82, bump_str=0.68,
    )
    _create_asteroid("AsteroidA", (1.06, 0.88, 0.82), seed=1905, n_craters=26, mat=mat_a, jagged=False)
    png_a = os.path.join(TMP_DIR, "asteroid_a.png")
    scene.render.filepath = png_a
    bpy.ops.render.render(write_still=True)
    _encode_webp(png_a, os.path.join(TERRAIN_DIR, "asteroid_a.webp"))

    # 2. Asteroid B — elongated jagged carbonaceous/metallic fragment
    scene = _reset_scene(samples=36)
    mat_b = _build_rock_material(
        "AsteroidB_Mat",
        base_dark=(0.035, 0.038, 0.045),
        base_mid=(0.095, 0.102, 0.115),
        base_light=(0.22, 0.23, 0.25),
        metallic=0.38, rough_base=0.68, bump_str=0.78,
    )
    obj_b = _create_asteroid("AsteroidB", (1.16, 0.62, 0.66), seed=2049, n_craters=22, mat=mat_b, jagged=True)
    obj_b.rotation_euler = (math.radians(-14.0), math.radians(10.0), math.radians(22.0))
    png_b = os.path.join(TMP_DIR, "asteroid_b.png")
    scene.render.filepath = png_b
    bpy.ops.render.render(write_still=True)
    _encode_webp(png_b, os.path.join(TERRAIN_DIR, "asteroid_b.webp"))

    # 3. Moon Cratered — spherical regolith moon with dark basaltic maria & curved terminator
    scene = _reset_scene(samples=40)
    # Give the moon a dramatic classic side-lit crescent/gibbous solar terminator
    key = bpy.data.objects.get("SolarKey")
    if key is not None:
        d = (Vector((0.0, 0.0, 0.0)) - Vector((5.0, 1.4, 2.2))).normalized()
        key.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        key.data.energy = 4.2
    fill = bpy.data.objects.get("NebulaFill")
    if fill is not None:
        fill.data.energy = 0.34
    mat_m = _build_rock_material(
        "MoonCratered_Mat",
        base_dark=(0.06, 0.065, 0.075),
        base_mid=(0.18, 0.185, 0.20),
        base_light=(0.35, 0.35, 0.34),
        metallic=0.06, rough_base=0.90, bump_str=0.58,
    )
    _create_moon("MoonCratered", mat_m)
    png_m = os.path.join(TMP_DIR, "moon_cratered.png")
    scene.render.filepath = png_m
    bpy.ops.render.render(write_still=True)
    _encode_webp(png_m, os.path.join(TERRAIN_DIR, "moon_cratered.webp"))

    print("[terrain] All 3 clean-alpha terrain sprites rendered and encoded.")


if __name__ == "__main__":
    main()
