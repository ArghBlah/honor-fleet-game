#!/usr/bin/env python3
"""
Headless Blender Cycles builder & 36-frame 360° longitudinal roll-strip renderer
for Wave 1: Royal Manticoran Navy (RMN) — 7 Hull Classes.

Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background \
    --python tools/blender_ships/rmn_wave1_builder.py
"""
import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector, Euler

OUT_ROOT = "/tmp/rmn_wave1_renders"
V3_FRAMES_DIR = "/tmp/hms_fearless_test/frames_v3"
V3_HERO_PATH = "/tmp/hms_fearless_test/hms_fearless_v3_hero.png"
REBUILD_CRUISER = "--rebuild-cruiser" in sys.argv


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.cycles.transparent_max_bounces = 2
    scene.cycles.use_adaptive_sampling = True
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass

    # Subtle dark space world
    world = bpy.data.worlds.new("SpaceWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.008, 0.012, 0.020, 1.0)
        bg.inputs[1].default_value = 0.28

    # 3-Point Proven Concept-Art Lighting
    def add_sun(name, energy, color, rot_deg):
        ldata = bpy.data.lights.new(name=name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        ldata.angle = math.radians(2.5)
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        scene.collection.objects.link(lobj)
        lobj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        return lobj

    add_sun("Starlight_Key", 3.9, (1.0, 0.94, 0.84), (36.0, 22.0, -42.0))
    add_sun("Space_Cool_Fill", 1.5, (0.58, 0.74, 1.0), (-48.0, -26.0, 132.0))
    add_sun("Rim_Backlight", 2.2, (0.98, 0.88, 0.70), (62.0, -14.0, 155.0))

    cam_data = bpy.data.cameras.new("RenderCam")
    cam_obj = bpy.data.objects.new("RenderCam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return scene, cam_obj


def build_concept_shader(
    mat_name,
    base_col,
    dark_col,
    grime_col,
    metallic=0.35,
    rough_lo=0.36,
    rough_hi=0.56,
    noise_scale=1.8,
    bump_strength=0.035,
    ao_dist=0.60,
):
    mat = bpy.data.materials.new(mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    # Longitudinal weathered noise (ZERO brick/subway-tile textures!)
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (0.45, 1.25, 1.25)
    nt.links.new(tex_coord.outputs["Object"], mapping.inputs["Vector"])

    noise_broad = nt.nodes.new("ShaderNodeTexNoise")
    noise_broad.inputs["Scale"].default_value = noise_scale
    noise_broad.inputs["Detail"].default_value = 6.0
    noise_broad.inputs["Roughness"].default_value = 0.62
    nt.links.new(mapping.outputs["Vector"], noise_broad.inputs["Vector"])

    noise_fine = nt.nodes.new("ShaderNodeTexNoise")
    noise_fine.inputs["Scale"].default_value = noise_scale * 5.0
    noise_fine.inputs["Detail"].default_value = 8.0
    noise_fine.inputs["Roughness"].default_value = 0.65
    nt.links.new(mapping.outputs["Vector"], noise_fine.inputs["Vector"])

    mix_grime = nt.nodes.new("ShaderNodeMix")
    mix_grime.data_type = "RGBA"
    mix_grime.inputs["A"].default_value = (*base_col, 1.0)
    mix_grime.inputs["B"].default_value = (*grime_col, 1.0)

    ramp_grime = nt.nodes.new("ShaderNodeValToRGB")
    ramp_grime.color_ramp.elements[0].position = 0.35
    ramp_grime.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp_grime.color_ramp.elements[1].position = 0.72
    ramp_grime.color_ramp.elements[1].color = (0.46, 0.46, 0.46, 1.0)
    nt.links.new(noise_broad.outputs["Fac"], ramp_grime.inputs["Fac"])
    nt.links.new(ramp_grime.outputs["Color"], mix_grime.inputs["Factor"])

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = ao_dist
    nt.links.new(mix_grime.outputs["Result"], ao.inputs["Color"])

    ramp_ao = nt.nodes.new("ShaderNodeValToRGB")
    ramp_ao.color_ramp.elements[0].position = 0.14
    ramp_ao.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp_ao.color_ramp.elements[1].position = 0.86
    ramp_ao.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(ao.outputs["AO"], ramp_ao.inputs["Fac"])

    mix_ao = nt.nodes.new("ShaderNodeMix")
    mix_ao.data_type = "RGBA"
    mix_ao.inputs["A"].default_value = (*dark_col, 1.0)
    nt.links.new(mix_grime.outputs["Result"], mix_ao.inputs["B"])
    nt.links.new(ramp_ao.outputs["Color"], mix_ao.inputs["Factor"])
    nt.links.new(mix_ao.outputs["Result"], bsdf.inputs["Base Color"])

    map_rough = nt.nodes.new("ShaderNodeMapRange")
    map_rough.inputs["From Min"].default_value = 0.25
    map_rough.inputs["From Max"].default_value = 0.78
    map_rough.inputs["To Min"].default_value = rough_lo
    map_rough.inputs["To Max"].default_value = rough_hi
    nt.links.new(noise_broad.outputs["Fac"], map_rough.inputs["Value"])
    nt.links.new(map_rough.outputs["Result"], bsdf.inputs["Roughness"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = bump_strength
    bump.inputs["Distance"].default_value = 0.012
    nt.links.new(noise_fine.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def build_emissive_shader(mat_name, base_col, emissive_col, strength=4.0):
    mat = bpy.data.materials.new(mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.18
    bsdf.inputs["Emission Color"].default_value = (*emissive_col, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def create_rmn_materials():
    return {
        "hull_light": build_concept_shader(
            "RMN_Hull_Light",
            base_col=(0.62, 0.59, 0.52),
            dark_col=(0.18, 0.17, 0.16),
            grime_col=(0.42, 0.36, 0.29),
            metallic=0.30,
            rough_lo=0.36,
            rough_hi=0.58,
            noise_scale=1.5,
            bump_strength=0.035,
            ao_dist=0.65,
        ),
        "hull_mid": build_concept_shader(
            "RMN_Hull_Mid",
            base_col=(0.28, 0.29, 0.29),
            dark_col=(0.08, 0.09, 0.10),
            grime_col=(0.21, 0.19, 0.17),
            metallic=0.46,
            rough_lo=0.34,
            rough_hi=0.54,
            noise_scale=1.9,
            bump_strength=0.035,
            ao_dist=0.55,
        ),
        "navy": build_concept_shader(
            "RMN_Navy_Armor",
            base_col=(0.055, 0.125, 0.115),
            dark_col=(0.016, 0.038, 0.036),
            grime_col=(0.042, 0.085, 0.075),
            metallic=0.52,
            rough_lo=0.30,
            rough_hi=0.48,
            noise_scale=2.2,
            bump_strength=0.03,
            ao_dist=0.50,
        ),
        "gold": build_concept_shader(
            "RMN_Gold_Trim",
            base_col=(0.78, 0.52, 0.11),
            dark_col=(0.25, 0.14, 0.025),
            grime_col=(0.56, 0.36, 0.08),
            metallic=0.88,
            rough_lo=0.20,
            rough_hi=0.36,
            noise_scale=2.8,
            bump_strength=0.02,
            ao_dist=0.40,
        ),
        "dark": build_concept_shader(
            "RMN_Dark_Mech",
            base_col=(0.052, 0.058, 0.066),
            dark_col=(0.014, 0.016, 0.020),
            grime_col=(0.078, 0.070, 0.062),
            metallic=0.76,
            rough_lo=0.28,
            rough_hi=0.44,
            noise_scale=3.0,
            bump_strength=0.025,
            ao_dist=0.40,
        ),
        "cyan": build_emissive_shader(
            "RMN_Cyan_Glow", (0.06, 0.60, 0.96), (0.10, 0.72, 1.0), strength=3.8
        ),
        "win": build_emissive_shader(
            "RMN_Bridge_Win", (1.0, 0.72, 0.28), (1.0, 0.68, 0.22), strength=3.6
        ),
        "engine": build_emissive_shader(
            "RMN_Engine_Glow", (0.30, 0.76, 1.0), (0.22, 0.70, 1.0), strength=4.8
        ),
    }


def make_root(name):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    return root


def add_mesh_obj(name, bm, root, mat, loc=(0, 0, 0), rot=(0, 0, 0), bevel_w=0.02, smooth=False):
    if bevel_w > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel_w,
            segments=2,
            affect="EDGES",
            clamp_overlap=True,
        )
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = root
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    return obj


def add_box(name, size, loc, root, mat, rot=(0, 0, 0), bevel_w=0.025):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    return add_mesh_obj(name, bm, root, mat, loc=loc, rot=rot, bevel_w=bevel_w)


def add_cyl(name, r1, r2, depth, segs, loc, root, mat, rot=(0, 0, 0), bevel_w=0.015, smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=r1,
        radius2=r2,
        depth=depth,
    )
    return add_mesh_obj(name, bm, root, mat, loc=loc, rot=rot, bevel_w=bevel_w, smooth=smooth)


def add_loft(name, sections, root, mat, smooth=True):
    """
    sections: list of (x, ry, rz, octagonal_or_oval_mode)
    Builds a smooth multi-section closed hull loft along X.
    """
    bm = bmesh.new()
    n_pts = 16
    rings = []
    for x, ry, rz in sections:
        ring = []
        for i in range(n_pts):
            ang = 2.0 * math.pi * i / n_pts
            # Slightly flattened naval hull cross-section
            y = math.cos(ang) * ry
            z = math.sin(ang) * rz
            # Subtle armored shoulder facet
            if abs(math.cos(ang)) > 0.65 and abs(math.sin(ang)) > 0.35:
                y *= 1.04
                z *= 1.02
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)

    for r_i in range(len(rings) - 1):
        r0 = rings[r_i]
        r1 = rings[r_i + 1]
        for i in range(n_pts):
            ni = (i + 1) % n_pts
            bm.faces.new((r0[i], r1[i], r1[ni], r0[ni]))

    # Cap ends
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add_mesh_obj(name, bm, root, mat, bevel_w=0.0, smooth=smooth)


def add_hammerhead(prefix, x_pos, width, length, height, root, mats, is_fore=True, heavy=False):
    """Classic RMN rounded/faceted impeller hammerhead with emerald-slate collar, gold stripe & glowing cyan nodes."""
    # Main transverse hammerhead block
    add_box(f"{prefix}_Core", (length, width * 0.78, height), (x_pos, 0.0, 0.0), root, mats["hull_light"], bevel_w=0.06)
    # Upper/lower armored cheek plates
    add_box(f"{prefix}_DeckCap", (length * 0.84, width * 0.66, height * 1.14), (x_pos, 0.0, 0.0), root, mats["navy"], bevel_w=0.04)
    # Burnished gold heraldic band across top & bottom
    add_box(f"{prefix}_GoldBand", (length * 0.24, width * 0.72, height * 1.18), (x_pos + (0.14 if is_fore else -0.14), 0.0, 0.0), root, mats["gold"], bevel_w=0.015)

    # Port & starboard cylindrical impeller pods
    pod_r = height * (0.64 if heavy else 0.56)
    pod_len = length * (1.28 if heavy else 1.16)
    for side, sname in [(-1.0, "Port"), (1.0, "Stbd")]:
        py = side * (width * 0.45)
        add_cyl(
            f"{prefix}_Pod_{sname}",
            pod_r * 0.92,
            pod_r * 0.98,
            pod_len,
            20,
            (x_pos, py, 0.0),
            root,
            mats["hull_light"],
            rot=(0.0, math.pi * 0.5, 0.0),
            bevel_w=0.02,
        )
        # Emerald-slate armored ring collar
        add_cyl(
            f"{prefix}_Collar_{sname}",
            pod_r * 1.03,
            pod_r * 1.03,
            pod_len * 0.34,
            20,
            (x_pos, py, 0.0),
            root,
            mats["navy"],
            rot=(0.0, math.pi * 0.5, 0.0),
            bevel_w=0.01,
        )
        # Glowing cyan impeller ring emitter
        add_cyl(
            f"{prefix}_GlowRing_{sname}",
            pod_r * 1.06,
            pod_r * 1.06,
            pod_len * 0.14,
            20,
            (x_pos + (pod_len * 0.18 if is_fore else -pod_len * 0.18), py, 0.0),
            root,
            mats["cyan"],
            rot=(0.0, math.pi * 0.5, 0.0),
            bevel_w=0.0,
        )
        # Tip nose/tail cap
        tip_x = x_pos + (pod_len * 0.52 if is_fore else -pod_len * 0.52)
        add_cyl(
            f"{prefix}_Tip_{sname}",
            pod_r * 0.72,
            pod_r * 0.45,
            pod_len * 0.20,
            16,
            (tip_x, py, 0.0),
            root,
            mats["dark"],
            rot=(0.0, math.pi * 0.5 if is_fore else -math.pi * 0.5, 0.0),
            bevel_w=0.01,
        )


def add_neck_collar(name, x_pos, ry, rz, width, root, mats):
    """Glowing cerulean-cyan impeller neck ring framed in dark mechanical ribs."""
    add_cyl(name + "_Base", ry * 1.06, ry * 1.06, width, 24, (x_pos, 0.0, 0.0), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01)
    add_cyl(name + "_Glow", ry * 1.11, ry * 1.11, width * 0.42, 24, (x_pos, 0.0, 0.0), root, mats["cyan"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def add_thrusters(x_aft, offsets, radius, depth, root, mats):
    for idx, (ty, tz) in enumerate(offsets):
        add_cyl(f"ThrusterBell_{idx}", radius * 0.85, radius * 1.10, depth, 16, (x_aft, ty, tz), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01)
        add_cyl(f"ThrusterCore_{idx}", radius * 0.74, radius * 0.74, depth * 0.25, 16, (x_aft - depth * 0.44, ty, tz), root, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def add_bridge_citadel(x_pos, length, width, height, root, mats, tiers=3):
    """Distinctive dorsal RMN bridge citadel with gold brow trim and warm illuminated bridge windows."""
    for t in range(tiers):
        frac = 1.0 - t * 0.22
        tl = length * frac
        tw = width * frac
        th = height * (0.44 if t == 0 else 0.34)
        tz = height * 0.35 + sum(height * (0.44 if k == 0 else 0.34) * 0.85 for k in range(t))
        mat = mats["hull_light"] if t % 2 == 0 else mats["navy"]
        add_box(f"Bridge_T{t}", (tl, tw, th), (x_pos - t * 0.08, 0.0, tz), root, mat, bevel_w=0.02)
        if t == tiers - 1:
            # Gold crown stripe + warm glowing bridge viewport strip
            add_box("Bridge_GoldCap", (tl * 0.92, tw * 1.05, th * 0.22), (x_pos - t * 0.08, 0.0, tz + th * 0.48), root, mats["gold"], bevel_w=0.008)
            add_box("Bridge_Win", (tl * 0.14, tw * 0.82, th * 0.34), (x_pos - t * 0.08 + tl * 0.46, 0.0, tz + th * 0.05), root, mats["win"], bevel_w=0.004)
            # Sensor mast
            add_cyl("Bridge_Mast", 0.03, 0.015, height * 0.65, 8, (x_pos - t * 0.12 - tl * 0.2, 0.0, tz + th * 0.8), root, mats["gold"], bevel_w=0.0)


def add_broadside_batteries(x_start, x_end, count, y_offset, z_offset, size, root, mats, style="turret"):
    for i in range(count):
        t = i / max(1, count - 1)
        bx = x_start + (x_end - x_start) * t
        for side, sname in [(-1.0, "P"), (1.0, "S")]:
            if style == "turret":
                add_box(f"GunMount_{sname}_{i}", (size * 1.3, size * 0.85, size * 0.65), (bx, side * y_offset, z_offset), root, mats["hull_mid"], bevel_w=0.015)
                add_cyl(f"GunBarrel_{sname}_{i}", size * 0.16, size * 0.12, size * 0.9, 8, (bx, side * (y_offset + size * 0.55), z_offset), root, mats["dark"], rot=(math.pi * 0.5, 0.0, 0.0), bevel_w=0.0)
            elif style == "podbay":
                # Wide recessed pod-bay frame + dark inner bay + cyan readiness strip
                add_box(f"PodFrame_{sname}_{i}", (size * 1.25, size * 0.42, size * 1.05), (bx, side * y_offset, z_offset), root, mats["navy"], bevel_w=0.02)
                add_box(f"PodRecess_{sname}_{i}", (size * 0.96, size * 0.48, size * 0.72), (bx, side * (y_offset + 0.05), z_offset), root, mats["dark"], bevel_w=0.008)
                add_box(f"PodTrim_{sname}_{i}", (size * 1.08, size * 0.46, size * 0.12), (bx, side * (y_offset + 0.03), z_offset + size * 0.45), root, mats["gold"], bevel_w=0.005)
                add_box(f"PodGlow_{sname}_{i}", (size * 0.68, size * 0.50, size * 0.10), (bx, side * (y_offset + 0.06), z_offset), root, mats["cyan"], bevel_w=0.0)
            elif style == "hangar":
                # Deep glowing cyan LAC launch/recovery hangar bay
                add_box(f"HangarFrame_{sname}_{i}", (size * 1.25, size * 0.52, size * 0.98), (bx, side * y_offset, z_offset), root, mats["hull_mid"], bevel_w=0.02)
                add_box(f"HangarGlow_{sname}_{i}", (size * 0.88, size * 0.56, size * 0.56), (bx, side * (y_offset + 0.05), z_offset), root, mats["cyan"], bevel_w=0.0)
                add_box(f"HangarRoof_{sname}_{i}", (size * 1.15, size * 0.55, size * 0.14), (bx, side * (y_offset + 0.02), z_offset + size * 0.44), root, mats["gold"], bevel_w=0.005)


# ==================== 7 RMN WAVE 1 HULL BUILDERS ====================

def build_escort(mats):
    """DD / FF: Sleek, slender, fast double-hammerhead with ventral sensor fin & triple aft thrusters."""
    root = make_root("RMN_Escort_Root")
    sections = [
        (-4.5, 0.36, 0.30),
        (-3.6, 0.52, 0.42),
        (-2.2, 0.46, 0.38),
        (0.0, 0.62, 0.48),
        (2.1, 0.48, 0.38),
        (3.6, 0.56, 0.44),
        (4.6, 0.28, 0.22),
    ]
    add_loft("Escort_Spine", sections, root, mats["hull_light"])
    # Dorsal & ventral emerald-slate armor keels (dramatic 3D roll silhouette!)
    add_box("Escort_DorsalSpine", (5.4, 0.34, 0.26), (0.0, 0.0, 0.44), root, mats["navy"], bevel_w=0.03)
    add_box("Escort_GoldStripe", (4.8, 0.14, 0.10), (0.1, 0.0, 0.57), root, mats["gold"], bevel_w=0.01)
    add_box("Escort_VentralFin", (3.6, 0.16, 0.46), (-0.4, 0.0, -0.52), root, mats["navy"], bevel_w=0.02)
    add_box("Escort_VentralSensor", (1.4, 0.24, 0.16), (1.2, 0.0, -0.48), root, mats["gold"], bevel_w=0.015)

    add_hammerhead("Escort_Fore", 3.55, 2.75, 1.05, 0.56, root, mats, is_fore=True, heavy=False)
    add_hammerhead("Escort_Aft", -3.45, 2.45, 0.98, 0.52, root, mats, is_fore=False, heavy=False)
    add_neck_collar("Escort_ForeNeck", 2.45, 0.48, 0.40, 0.28, root, mats)
    add_neck_collar("Escort_AftNeck", -2.35, 0.48, 0.40, 0.28, root, mats)

    add_bridge_citadel(-0.35, 1.35, 0.62, 0.56, root, mats, tiers=2)
    add_broadside_batteries(-1.4, 1.4, 4, 0.60, 0.04, 0.26, root, mats, style="turret")
    add_thrusters(-4.65, [(0.0, 0.0), (-0.34, 0.0), (0.34, 0.0)], 0.18, 0.42, root, mats)
    return root, 10.6


def build_battlecruiser(mats):
    """BC: Elongated aggressive double-hammerhead, glowing cyan neck collars, twin-flank graser sponsons."""
    root = make_root("RMN_Battlecruiser_Root")
    sections = [
        (-4.9, 0.46, 0.38),
        (-3.8, 0.72, 0.56),
        (-2.4, 0.62, 0.50),
        (-0.8, 0.88, 0.66),
        (0.8, 0.92, 0.68),
        (2.4, 0.64, 0.50),
        (3.8, 0.78, 0.58),
        (5.0, 0.36, 0.28),
    ]
    add_loft("BC_Spine", sections, root, mats["hull_light"])
    # Armored broadside flank sponsons
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"BC_Sponson_{sname}", (4.2, 0.44, 0.56), (0.0, side * 0.92, 0.0), root, mats["hull_mid"], bevel_w=0.04)
        add_box(f"BC_SponsonBelt_{sname}", (3.8, 0.48, 0.22), (0.0, side * 0.94, 0.0), root, mats["navy"], bevel_w=0.02)
        add_box(f"BC_GoldTrim_{sname}", (3.6, 0.50, 0.07), (0.0, side * 0.95, 0.16), root, mats["gold"], bevel_w=0.006)
    # Dorsal spine & ventral keel rib
    add_box("BC_DorsalArmor", (5.8, 0.56, 0.24), (0.0, 0.0, 0.64), root, mats["navy"], bevel_w=0.03)
    add_box("BC_VentralKeel", (4.8, 0.36, 0.42), (-0.2, 0.0, -0.68), root, mats["hull_mid"], bevel_w=0.03)

    add_hammerhead("BC_Fore", 3.85, 3.65, 1.38, 0.74, root, mats, is_fore=True, heavy=True)
    add_hammerhead("BC_Aft", -3.75, 3.20, 1.24, 0.68, root, mats, is_fore=False, heavy=False)
    add_neck_collar("BC_ForeNeck", 2.55, 0.66, 0.54, 0.38, root, mats)
    add_neck_collar("BC_AftNeck", -2.55, 0.64, 0.52, 0.38, root, mats)

    add_bridge_citadel(-0.30, 1.85, 0.84, 0.74, root, mats, tiers=3)
    add_broadside_batteries(-1.7, 1.7, 6, 1.12, 0.02, 0.28, root, mats, style="turret")
    add_thrusters(-5.05, [(-0.42, 0.18), (0.42, 0.18), (-0.42, -0.18), (0.42, -0.18)], 0.22, 0.48, root, mats)
    return root, 11.6


def build_waller(mats):
    """SD / DN: Massive broad-beamed superdreadnought with colossal double hammerheads & armored casemates."""
    root = make_root("RMN_Waller_Root")
    sections = [
        (-4.9, 0.68, 0.56),
        (-3.6, 1.05, 0.82),
        (-2.2, 0.96, 0.76),
        (0.0, 1.24, 0.94),
        (2.2, 0.98, 0.78),
        (3.6, 1.08, 0.84),
        (4.9, 0.54, 0.44),
    ]
    add_loft("Waller_Core", sections, root, mats["hull_light"])
    # Heavy broadside armor casemates (upper & lower decks)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"Waller_Casemate_{sname}", (4.6, 0.56, 0.92), (0.0, side * 1.16, 0.0), root, mats["hull_mid"], bevel_w=0.05)
        add_box(f"Waller_ArmorBelt_{sname}", (4.2, 0.62, 0.36), (0.0, side * 1.18, 0.0), root, mats["navy"], bevel_w=0.025)
        add_box(f"Waller_GoldBelt_{sname}", (4.0, 0.64, 0.10), (0.0, side * 1.19, 0.26), root, mats["gold"], bevel_w=0.008)
        add_box(f"Waller_GoldBeltLo_{sname}", (4.0, 0.64, 0.10), (0.0, side * 1.19, -0.26), root, mats["gold"], bevel_w=0.008)

    # Dorsal & ventral heavy spine armor
    add_box("Waller_DorsalDeck", (5.4, 0.95, 0.28), (0.0, 0.0, 0.90), root, mats["navy"], bevel_w=0.04)
    add_box("Waller_VentralKeel", (5.0, 0.78, 0.42), (0.0, 0.0, -0.92), root, mats["hull_mid"], bevel_w=0.04)

    add_hammerhead("Waller_Fore", 3.65, 4.15, 1.62, 0.98, root, mats, is_fore=True, heavy=True)
    add_hammerhead("Waller_Aft", -3.60, 3.95, 1.56, 0.94, root, mats, is_fore=False, heavy=True)
    add_neck_collar("Waller_ForeNeck", 2.35, 0.96, 0.78, 0.44, root, mats)
    add_neck_collar("Waller_AftNeck", -2.35, 0.94, 0.76, 0.44, root, mats)

    add_bridge_citadel(-0.20, 2.25, 1.10, 0.92, root, mats, tiers=3)
    add_broadside_batteries(-1.8, 1.8, 6, 1.40, 0.20, 0.30, root, mats, style="turret")
    add_broadside_batteries(-1.8, 1.8, 6, 1.40, -0.20, 0.30, root, mats, style="turret")
    add_thrusters(
        -5.05,
        [(0.0, 0.0), (-0.56, 0.24), (0.56, 0.24), (-0.56, -0.24), (0.56, -0.24)],
        0.24,
        0.52,
        root,
        mats,
    )
    return root, 11.8


def build_podnought(mats):
    """SD(P): Massive pod-layer superdreadnought with 6 pairs of open recessed pod bays & intense cyan neck collars."""
    root = make_root("RMN_Podnought_Root")
    sections = [
        (-4.9, 0.66, 0.56),
        (-3.6, 1.02, 0.82),
        (-2.3, 0.94, 0.76),
        (0.0, 1.28, 0.92),
        (2.3, 0.96, 0.78),
        (3.6, 1.06, 0.84),
        (4.9, 0.52, 0.42),
    ]
    add_loft("Pod_Core", sections, root, mats["hull_light"])
    # Broad flat-sided pod magazine hull
    add_box("Pod_MagazineBox", (4.5, 2.36, 1.38), (0.0, 0.0, 0.0), root, mats["hull_light"], bevel_w=0.06)
    add_box("Pod_DorsalSpine", (4.8, 1.10, 0.30), (0.0, 0.0, 0.78), root, mats["navy"], bevel_w=0.03)
    add_box("Pod_GoldSpine", (4.4, 0.26, 0.10), (0.0, 0.0, 0.94), root, mats["gold"], bevel_w=0.01)
    # Ventral pod-drop bay doors (visible when rolling!)
    for i in range(5):
        px = -1.6 + i * 0.8
        add_box(f"Pod_VentralBay_{i}", (0.62, 1.45, 0.16), (px, 0.0, -0.74), root, mats["dark"], bevel_w=0.01)
        add_box(f"Pod_VentralGlow_{i}", (0.44, 1.20, 0.08), (px, 0.0, -0.80), root, mats["cyan"], bevel_w=0.0)

    add_hammerhead("Pod_Fore", 3.65, 4.15, 1.56, 0.96, root, mats, is_fore=True, heavy=True)
    add_hammerhead("Pod_Aft", -3.60, 4.05, 1.54, 0.94, root, mats, is_fore=False, heavy=True)
    add_neck_collar("Pod_ForeNeck", 2.48, 0.98, 0.80, 0.48, root, mats)
    add_neck_collar("Pod_AftNeck", -2.45, 0.96, 0.78, 0.48, root, mats)

    # 6 Pairs of wide recessed pod bays along both flanks
    add_broadside_batteries(-1.85, 1.85, 6, 1.18, 0.0, 0.56, root, mats, style="podbay")
    add_bridge_citadel(-0.95, 1.75, 0.96, 0.82, root, mats, tiers=3)
    add_thrusters(
        -5.05,
        [(-0.52, 0.26), (0.52, 0.26), (-0.52, -0.26), (0.52, -0.26)],
        0.26,
        0.52,
        root,
        mats,
    )
    return root, 11.8


def build_clac(mats):
    """CLAC: Broad midship LAC carrier with 5 paired glowing cyan launch/recovery hangars & central gantry spine."""
    root = make_root("RMN_CLAC_Root")
    sections = [
        (-4.8, 0.62, 0.52),
        (-3.6, 0.96, 0.76),
        (-2.3, 0.92, 0.72),
        (0.0, 1.18, 0.84),
        (2.3, 0.92, 0.72),
        (3.6, 0.98, 0.76),
        (4.8, 0.50, 0.40),
    ]
    add_loft("CLAC_Core", sections, root, mats["hull_light"])
    # Broad rectangular hangar deck superstructure
    add_box("CLAC_HangarDeck", (4.6, 2.52, 1.18), (0.0, 0.0, 0.0), root, mats["hull_light"], bevel_w=0.05)
    # Central dorsal armored gantry spine + twin flight-control islands
    add_box("CLAC_GantrySpine", (5.0, 0.86, 0.34), (0.0, 0.0, 0.72), root, mats["navy"], bevel_w=0.03)
    add_box("CLAC_GantryGold", (4.6, 0.20, 0.10), (0.0, 0.0, 0.90), root, mats["gold"], bevel_w=0.01)
    # Ventral recovery deck doors
    add_box("CLAC_VentralDeck", (4.2, 1.55, 0.24), (0.0, 0.0, -0.68), root, mats["navy"], bevel_w=0.03)
    for i in range(4):
        vx = -1.35 + i * 0.9
        add_box(f"CLAC_VentralBay_{i}", (0.64, 1.18, 0.10), (vx, 0.0, -0.80), root, mats["cyan"], bevel_w=0.0)

    add_hammerhead("CLAC_Fore", 3.65, 3.85, 1.48, 0.88, root, mats, is_fore=True, heavy=True)
    add_hammerhead("CLAC_Aft", -3.60, 3.75, 1.44, 0.86, root, mats, is_fore=False, heavy=True)
    add_neck_collar("CLAC_ForeNeck", 2.48, 0.92, 0.74, 0.42, root, mats)
    add_neck_collar("CLAC_AftNeck", -2.45, 0.90, 0.72, 0.42, root, mats)

    # 5 Paired glowing cyan LAC launch hangars per flank
    add_broadside_batteries(-1.75, 1.75, 5, 1.24, 0.02, 0.64, root, mats, style="hangar")
    # Twin flight control islands (fore & aft of gantry)
    add_bridge_citadel(1.10, 1.15, 0.72, 0.62, root, mats, tiers=2)
    add_bridge_citadel(-1.20, 1.35, 0.78, 0.70, root, mats, tiers=2)
    add_thrusters(
        -4.95,
        [(-0.50, 0.24), (0.50, 0.24), (-0.50, -0.24), (0.50, -0.24)],
        0.24,
        0.50,
        root,
        mats,
    )
    return root, 11.8


def add_single_lac(prefix, offset, root, mats):
    """Single sleek delta-wing RMN Shrike/Ferret LAC craft."""
    sub = bpy.data.objects.new(prefix, None)
    bpy.context.scene.collection.objects.link(sub)
    sub.parent = root
    sub.location = offset

    # Sleek tapered fuselage
    sections = [
        (-1.25, 0.28, 0.20),
        (-0.55, 0.42, 0.28),
        (0.35, 0.34, 0.24),
        (1.35, 0.10, 0.08),
    ]
    add_loft(f"{prefix}_Fuselage", sections, sub, mats["hull_light"])
    # Swept delta wings (port & starboard)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(
            f"{prefix}_Wing_{sname}",
            (1.35, 0.95, 0.10),
            (-0.32, side * 0.62, 0.0),
            sub,
            mats["hull_light"],
            rot=(0.0, 0.0, side * math.radians(-26.0)),
            bevel_w=0.015,
        )
        add_box(
            f"{prefix}_WingLead_{sname}",
            (1.25, 0.20, 0.13),
            (-0.18, side * 0.72, 0.0),
            sub,
            mats["navy"],
            rot=(0.0, 0.0, side * math.radians(-26.0)),
            bevel_w=0.01,
        )
        add_box(
            f"{prefix}_WingTip_{sname}",
            (0.62, 0.14, 0.16),
            (-0.66, side * 1.06, 0.0),
            sub,
            mats["gold"],
            bevel_w=0.01,
        )
    # Dorsal cockpit canopy + spine graser cannon
    add_box(f"{prefix}_Cockpit", (0.58, 0.26, 0.18), (0.28, 0.0, 0.24), sub, mats["navy"], bevel_w=0.02)
    add_box(f"{prefix}_Canopy", (0.28, 0.20, 0.10), (0.44, 0.0, 0.30), sub, mats["win"], bevel_w=0.01)
    add_cyl(f"{prefix}_NoseGun", 0.045, 0.035, 0.75, 10, (1.42, 0.0, 0.02), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)
    # Ventral keel fin
    add_box(f"{prefix}_VentralFin", (0.95, 0.10, 0.26), (-0.35, 0.0, -0.24), sub, mats["navy"], bevel_w=0.01)
    # Twin glowing cyan aft thrusters
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_cyl(f"{prefix}_Eng_{sname}", 0.13, 0.15, 0.32, 12, (-1.28, side * 0.22, 0.0), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01)
        add_cyl(f"{prefix}_Glow_{sname}", 0.10, 0.10, 0.10, 12, (-1.42, side * 0.22, 0.0), sub, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def build_lac(mats):
    """LAC: 3-ship V-formation squadron of Shrike/Ferret delta-wing strike craft."""
    root = make_root("RMN_LAC_Root")
    add_single_lac("LAC_Lead", (1.25, 0.0, 0.18), root, mats)
    add_single_lac("LAC_Port", (-0.95, -1.75, -0.14), root, mats)
    add_single_lac("LAC_Stbd", (-0.95, 1.75, -0.14), root, mats)
    return root, 6.8


def build_cruiser_fallback(mats):
    """Fallback procedural RMN Cruiser (only used if approved v3 frames_v3 are absent)."""
    root = make_root("RMN_Cruiser_Root")
    sections = [
        (-4.8, 0.44, 0.36),
        (-3.6, 0.68, 0.54),
        (-2.2, 0.56, 0.46),
        (0.0, 0.78, 0.60),
        (2.2, 0.58, 0.46),
        (3.6, 0.72, 0.56),
        (4.8, 0.34, 0.26),
    ]
    add_loft("Cruiser_Spine", sections, root, mats["hull_light"])
    add_box("Cruiser_DorsalArmor", (5.4, 0.52, 0.24), (0.0, 0.0, 0.56), root, mats["navy"], bevel_w=0.03)
    add_box("Cruiser_VentralKeel", (4.2, 0.30, 0.36), (-0.2, 0.0, -0.58), root, mats["hull_mid"], bevel_w=0.03)
    add_hammerhead("Cruiser_Fore", 3.65, 3.35, 1.24, 0.68, root, mats, is_fore=True, heavy=False)
    add_hammerhead("Cruiser_Aft", -3.55, 3.05, 1.16, 0.64, root, mats, is_fore=False, heavy=False)
    add_neck_collar("Cruiser_ForeNeck", 2.45, 0.60, 0.48, 0.34, root, mats)
    add_neck_collar("Cruiser_AftNeck", -2.40, 0.58, 0.48, 0.34, root, mats)
    add_bridge_citadel(-0.25, 1.65, 0.76, 0.68, root, mats, tiers=3)
    add_broadside_batteries(-1.6, 1.6, 5, 0.84, 0.04, 0.26, root, mats, style="turret")
    add_thrusters(-4.95, [(-0.36, 0.14), (0.36, 0.14), (-0.36, -0.14), (0.36, -0.14)], 0.20, 0.44, root, mats)
    return root, 11.4


def render_hull(tier, builder_fn, res_x, res_y, is_square=False):
    tier_dir = os.path.join(OUT_ROOT, tier)
    os.makedirs(tier_dir, exist_ok=True)
    scene, cam = reset_scene()
    mats = create_rmn_materials()
    root, ortho_scale = builder_fn(mats)

    # 1. 3/4 Hero beauty thumbnail (512x288)
    root.rotation_euler = (0.0, 0.0, 0.0)
    cam.data.type = "PERSP"
    cam.data.lens = 42.0
    cam_dist = 0.72 if is_square else 1.0
    cam.location = Vector((8.6 * cam_dist, -10.2 * cam_dist, 6.2 * cam_dist))
    direction = Vector((0.0, 0.0, 0.05)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x = 512
    scene.render.resolution_y = 288
    scene.render.resolution_percentage = 100
    scene.cycles.samples = 20
    bpy.context.view_layer.update()
    scene.render.filepath = os.path.join(tier_dir, "hero.png")
    bpy.ops.render.render(write_still=True)

    # 2. 36 Orthographic Top-Down Longitudinal Roll Frames (0..350 deg around X)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ortho_scale
    cam.location = Vector((0.0, 0.0, 14.0))
    cam.rotation_euler = (0.0, 0.0, 0.0)
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.cycles.samples = 16
    for i in range(36):
        deg = i * 10
        root.rotation_euler = (math.radians(deg), 0.0, 0.0)
        bpy.context.view_layer.update()
        scene.render.filepath = os.path.join(tier_dir, f"roll_{i:02d}_{deg:03d}deg.png")
        bpy.ops.render.render(write_still=True)

    print(f"WAVE1_RENDERED: {tier} ({res_x}x{res_y} x36)", flush=True)


def main():
    os.makedirs(OUT_ROOT, exist_ok=True)
    jobs = [
        ("escort", build_escort, 320, 128, False),
        ("battlecruiser", build_battlecruiser, 320, 128, False),
        ("waller", build_waller, 320, 128, False),
        ("podnought", build_podnought, 320, 128, False),
        ("clac", build_clac, 320, 128, False),
        ("lac", build_lac, 256, 256, True),
    ]
    # Cruiser uses approved HMS Fearless v3 frames if available, else builds procedurally
    has_v3 = (
        not REBUILD_CRUISER
        and os.path.isdir(V3_FRAMES_DIR)
        and len([f for f in os.listdir(V3_FRAMES_DIR) if f.endswith(".png")]) >= 36
    )
    if not has_v3:
        jobs.insert(0, ("cruiser", build_cruiser_fallback, 320, 128, False))
    else:
        print("WAVE1_REUSE_V3: cruiser (using approved HMS Fearless v3 36-frame render)", flush=True)

    for tier, fn, rx, ry, is_sq in jobs:
        render_hull(tier, fn, rx, ry, is_square=is_sq)
    print("WAVE1_ALL_RENDERS_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
