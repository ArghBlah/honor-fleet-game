#!/usr/bin/env python3
"""
Headless Blender Cycles builder & 36-frame 360° longitudinal roll-strip renderer
for Wave 2: Republic / People's Republic of Haven (RHN / PRN) — 7 Hull Classes.

Grounded in Havenite concept art & 2D sprites (assets/ship_sprites/haven/*.webp):
  - Heavy industrial dark slate / cast-steel gunmetal armor (zero subway-tile textures)
  - Weathered deep crimson / brick-red Republican livery stripes & bulkhead accents
  - Fiery glowing orange-amber impeller node channels & neck collars
  - Brutalist angular hammerheads, chunky stern fusion reaction bells, heavy broadside teeth

Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background \
    --python tools/blender_ships/haven_wave2_builder.py
"""
import bpy
import bmesh
import math
import os
from mathutils import Vector

OUT_ROOT = "/tmp/haven_wave2_renders"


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

    world = bpy.data.worlds.new("SpaceWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.010, 0.012, 0.018, 1.0)
        bg.inputs[1].default_value = 0.34

    def add_sun(name, energy, color, rot_deg):
        ldata = bpy.data.lights.new(name=name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        ldata.angle = math.radians(2.8)
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        scene.collection.objects.link(lobj)
        lobj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        return lobj

    # Slightly stronger rim & fill so dark Havenite gunmetal silhouettes read crisply in deep space
    add_sun("Starlight_Key", 4.4, (1.0, 0.94, 0.86), (36.0, 22.0, -42.0))
    add_sun("Space_Cool_Fill", 1.85, (0.64, 0.78, 1.0), (-48.0, -26.0, 132.0))
    add_sun("Rim_Backlight", 2.6, (1.0, 0.86, 0.72), (62.0, -14.0, 155.0))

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
    metallic=0.55,
    rough_lo=0.34,
    rough_hi=0.56,
    noise_scale=2.0,
    bump_strength=0.04,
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

    # Longitudinal weathered steel noise (ZERO brick/subway-tile textures!)
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (0.48, 1.25, 1.25)
    nt.links.new(tex_coord.outputs["Object"], mapping.inputs["Vector"])

    noise_broad = nt.nodes.new("ShaderNodeTexNoise")
    noise_broad.inputs["Scale"].default_value = noise_scale
    noise_broad.inputs["Detail"].default_value = 6.5
    noise_broad.inputs["Roughness"].default_value = 0.64
    nt.links.new(mapping.outputs["Vector"], noise_broad.inputs["Vector"])

    noise_fine = nt.nodes.new("ShaderNodeTexNoise")
    noise_fine.inputs["Scale"].default_value = noise_scale * 5.2
    noise_fine.inputs["Detail"].default_value = 8.0
    noise_fine.inputs["Roughness"].default_value = 0.68
    nt.links.new(mapping.outputs["Vector"], noise_fine.inputs["Vector"])

    mix_grime = nt.nodes.new("ShaderNodeMix")
    mix_grime.data_type = "RGBA"
    mix_grime.inputs["A"].default_value = (*base_col, 1.0)
    mix_grime.inputs["B"].default_value = (*grime_col, 1.0)

    ramp_grime = nt.nodes.new("ShaderNodeValToRGB")
    ramp_grime.color_ramp.elements[0].position = 0.34
    ramp_grime.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp_grime.color_ramp.elements[1].position = 0.72
    ramp_grime.color_ramp.elements[1].color = (0.48, 0.48, 0.48, 1.0)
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


def build_emissive_shader(mat_name, base_col, emissive_col, strength=4.2):
    mat = bpy.data.materials.new(mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.16
    bsdf.inputs["Emission Color"].default_value = (*emissive_col, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def create_haven_materials():
    return {
        "hull_plate": build_concept_shader(
            "Haven_Hull_Plate",
            base_col=(0.35, 0.36, 0.37),
            dark_col=(0.09, 0.095, 0.105),
            grime_col=(0.24, 0.21, 0.19),
            metallic=0.52,
            rough_lo=0.34,
            rough_hi=0.56,
            noise_scale=1.7,
            bump_strength=0.04,
            ao_dist=0.62,
        ),
        "hull_steel": build_concept_shader(
            "Haven_Hull_Steel",
            base_col=(0.19, 0.20, 0.22),
            dark_col=(0.045, 0.048, 0.055),
            grime_col=(0.14, 0.125, 0.115),
            metallic=0.62,
            rough_lo=0.32,
            rough_hi=0.54,
            noise_scale=2.1,
            bump_strength=0.042,
            ao_dist=0.55,
        ),
        "crimson": build_concept_shader(
            "Haven_Crimson_Livery",
            base_col=(0.40, 0.060, 0.048),
            dark_col=(0.11, 0.015, 0.014),
            grime_col=(0.24, 0.042, 0.032),
            metallic=0.34,
            rough_lo=0.34,
            rough_hi=0.52,
            noise_scale=2.4,
            bump_strength=0.032,
            ao_dist=0.48,
        ),
        "dark": build_concept_shader(
            "Haven_Dark_Mech",
            base_col=(0.058, 0.062, 0.068),
            dark_col=(0.015, 0.016, 0.020),
            grime_col=(0.088, 0.075, 0.065),
            metallic=0.80,
            rough_lo=0.26,
            rough_hi=0.44,
            noise_scale=3.2,
            bump_strength=0.028,
            ao_dist=0.40,
        ),
        "orange": build_emissive_shader(
            "Haven_Impeller_Orange", (1.0, 0.42, 0.06), (1.0, 0.46, 0.07), strength=4.8
        ),
        "amber_bay": build_emissive_shader(
            "Haven_Amber_Bay", (1.0, 0.54, 0.14), (1.0, 0.50, 0.10), strength=3.2
        ),
        "engine": build_emissive_shader(
            "Haven_Engine_Core", (1.0, 0.52, 0.14), (1.0, 0.44, 0.08), strength=5.0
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


def add_faceted_loft(name, sections, root, mat):
    """
    Brutalist octagonal/chamfered Havenite hull loft along X (more angular than RMN's sleek ovals).
    """
    bm = bmesh.new()
    n_pts = 8
    rings = []
    # Octagonal angles offset by 22.5 deg so top/bottom/sides are flat armored slabs
    for x, ry, rz in sections:
        ring = []
        for i in range(n_pts):
            ang = math.radians(22.5 + i * 45.0)
            y = math.cos(ang) * ry * 1.08
            z = math.sin(ang) * rz * 1.08
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)

    for r_i in range(len(rings) - 1):
        r0 = rings[r_i]
        r1 = rings[r_i + 1]
        for i in range(n_pts):
            ni = (i + 1) % n_pts
            bm.faces.new((r0[i], r1[i], r1[ni], r0[ni]))

    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add_mesh_obj(name, bm, root, mat, bevel_w=0.02, smooth=False)


def add_haven_hammerhead(
    prefix,
    x_pos,
    width,
    length,
    height,
    root,
    mats,
    is_fore=True,
    transverse_glow=True,
    swept=False,
):
    """
    Brutalist boxy/chamfered Havenite hammerhead with crimson war-bands and glowing orange impeller trench.
    """
    # Main heavy armored hammerhead block
    add_box(f"{prefix}_Core", (length, width, height), (x_pos, 0.0, 0.0), root, mats["hull_plate"], bevel_w=0.055)
    # Stepped inner armored cap
    add_box(f"{prefix}_Cap", (length * 0.72, width * 0.84, height * 1.16), (x_pos, 0.0, 0.0), root, mats["hull_steel"], bevel_w=0.035)

    # Outer port/starboard heavy armored cheek sponson blocks
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        cy = side * (width * 0.44)
        rot_z = side * math.radians(-14.0 if is_fore else 14.0) if swept else 0.0
        add_box(
            f"{prefix}_Cheek_{sname}",
            (length * 1.12, width * 0.24, height * 0.94),
            (x_pos + (-0.08 if is_fore else 0.08), cy, 0.0),
            root,
            mats["hull_steel"],
            rot=(0.0, 0.0, rot_z),
            bevel_w=0.04,
        )
        # Crimson war-stripe wrapping each hammerhead cheek
        add_box(
            f"{prefix}_Crimson_{sname}",
            (length * 0.24, width * 0.28, height * 1.02),
            (x_pos + (length * 0.18 if is_fore else -length * 0.18), cy, 0.0),
            root,
            mats["crimson"],
            rot=(0.0, 0.0, rot_z),
            bevel_w=0.015,
        )

    # Full-width transverse glowing orange impeller channel (signature Haven Escort/Waller/Pod/CLAC detail!)
    if transverse_glow:
        ch_x = x_pos + (-length * 0.12 if is_fore else length * 0.12)
        add_box(f"{prefix}_TrenchRim", (length * 0.22, width * 1.03, height * 1.06), (ch_x, 0.0, 0.0), root, mats["dark"], bevel_w=0.015)
        add_box(f"{prefix}_OrangeGlow", (length * 0.11, width * 1.05, height * 1.10), (ch_x, 0.0, 0.0), root, mats["orange"], bevel_w=0.0)
        # Flanking crimson stripes along the trench
        add_box(f"{prefix}_CrimsonBand", (length * 0.10, width * 0.98, height * 1.08), (ch_x + (length * 0.16 if is_fore else -length * 0.16), 0.0, 0.0), root, mats["crimson"], bevel_w=0.01)
    else:
        # Swept crimson band across hammerhead face
        add_box(f"{prefix}_CrimsonBand", (length * 0.20, width * 1.02, height * 1.08), (x_pos, 0.0, 0.0), root, mats["crimson"], bevel_w=0.012)

    # Forward chase battery / prow ram armor
    if is_fore:
        add_box(f"{prefix}_Prow", (length * 0.36, width * 0.34, height * 0.72), (x_pos + length * 0.56, 0.0, 0.0), root, mats["hull_steel"], bevel_w=0.03)
        add_box(f"{prefix}_ProwCrimson", (length * 0.16, width * 0.38, height * 0.78), (x_pos + length * 0.52, 0.0, 0.0), root, mats["crimson"], bevel_w=0.01)


def add_orange_neck_ring(name, x_pos, ry, width, root, mats):
    """Segmented glowing fiery-orange impeller collar right behind the hammerhead."""
    add_cyl(name + "_Frame", ry * 1.06, ry * 1.06, width, 16, (x_pos, 0.0, 0.0), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01, smooth=False)
    add_cyl(name + "_Glow", ry * 1.12, ry * 1.12, width * 0.48, 16, (x_pos, 0.0, 0.0), root, mats["orange"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0, smooth=False)


def add_haven_thrusters(x_aft, offsets, radius, depth, root, mats):
    """Chunky industrial Havenite stern reaction bells with orange-gold fusion cores."""
    for idx, (ty, tz) in enumerate(offsets):
        add_cyl(f"ThrusterBell_{idx}", radius * 0.84, radius * 1.14, depth, 14, (x_aft, ty, tz), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.012, smooth=False)
        add_cyl(f"ThrusterCore_{idx}", radius * 0.72, radius * 0.72, depth * 0.24, 14, (x_aft - depth * 0.44, ty, tz), root, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def add_haven_citadel(x_pos, length, width, height, root, mats, tiers=2):
    """Squat, heavily armored bunker-like Havenite command citadel with crimson stripe & amber slit."""
    for t in range(tiers):
        frac = 1.0 - t * 0.24
        tl = length * frac
        tw = width * frac
        th = height * (0.48 if t == 0 else 0.36)
        tz = height * 0.32 + sum(height * (0.48 if k == 0 else 0.36) * 0.85 for k in range(t))
        mat = mats["hull_plate"] if t == 0 else mats["hull_steel"]
        add_box(f"Citadel_T{t}", (tl, tw, th), (x_pos - t * 0.06, 0.0, tz), root, mat, bevel_w=0.025)
        if t == tiers - 1:
            add_box("Citadel_Crimson", (tl * 0.94, tw * 1.04, th * 0.20), (x_pos - t * 0.06, 0.0, tz + th * 0.46), root, mats["crimson"], bevel_w=0.008)
            add_box("Citadel_Slit", (tl * 0.14, tw * 0.76, th * 0.30), (x_pos - t * 0.06 + tl * 0.46, 0.0, tz + th * 0.05), root, mats["amber_bay"], bevel_w=0.004)


def add_haven_broadside(x_start, x_end, count, y_offset, z_offset, size, root, mats, style="turret"):
    for i in range(count):
        t = i / max(1, count - 1)
        bx = x_start + (x_end - x_start) * t
        for side, sname in [(-1.0, "P"), (1.0, "S")]:
            if style == "turret":
                add_box(f"GunBase_{sname}_{i}", (size * 1.35, size * 0.90, size * 0.68), (bx, side * y_offset, z_offset), root, mats["hull_steel"], bevel_w=0.015)
                # Twin heavy barrels
                for b_off in (-size * 0.24, size * 0.24):
                    add_cyl(f"GunBrl_{sname}_{i}_{b_off:.1f}", size * 0.13, size * 0.10, size * 0.95, 8, (bx + b_off, side * (y_offset + size * 0.56), z_offset), root, mats["dark"], rot=(math.pi * 0.5, 0.0, 0.0), bevel_w=0.0)
            elif style == "missilerack":
                # Chunky armored Havenite box-launcher battery
                add_box(f"MslRack_{sname}_{i}", (size * 1.25, size * 0.78, size * 0.82), (bx, side * y_offset, z_offset), root, mats["hull_plate"], bevel_w=0.02)
                add_box(f"MslFace_{sname}_{i}", (size * 1.02, size * 0.84, size * 0.54), (bx, side * (y_offset + 0.04), z_offset), root, mats["dark"], bevel_w=0.008)
                add_box(f"MslTrim_{sname}_{i}", (size * 1.15, size * 0.80, size * 0.12), (bx, side * y_offset, z_offset + size * 0.36), root, mats["crimson"], bevel_w=0.005)
            elif style == "podbay":
                add_box(f"PodCell_{sname}_{i}", (size * 1.18, size * 0.48, size * 1.08), (bx, side * y_offset, z_offset), root, mats["hull_steel"], bevel_w=0.02)
                add_box(f"PodHatch_{sname}_{i}", (size * 0.88, size * 0.54, size * 0.76), (bx, side * (y_offset + 0.05), z_offset), root, mats["dark"], bevel_w=0.01)
                add_box(f"PodGlow_{sname}_{i}", (size * 0.58, size * 0.56, size * 0.10), (bx, side * (y_offset + 0.06), z_offset), root, mats["orange"], bevel_w=0.0)
            elif style == "hangar":
                # Huge warm amber-orange glowing Havenite CLAC launch bays framed in crimson bulkheads
                add_box(f"BayFrame_{sname}_{i}", (size * 1.26, size * 0.56, size * 1.02), (bx, side * y_offset, z_offset), root, mats["crimson"], bevel_w=0.025)
                add_box(f"BayGlow_{sname}_{i}", (size * 0.90, size * 0.62, size * 0.64), (bx, side * (y_offset + 0.05), z_offset), root, mats["amber_bay"], bevel_w=0.0)


# ==================== 7 HAVEN WAVE 2 HULL BUILDERS ====================

def build_escort(mats):
    """Haven DD / FF (Bastogne / Chanson): Boxy orange-channel hammerheads + octagonal central armored bulge."""
    root = make_root("Haven_Escort_Root")
    sections = [
        (-4.5, 0.38, 0.32),
        (-3.5, 0.54, 0.44),
        (-2.2, 0.48, 0.40),
        (-0.8, 0.96, 0.62),  # Prominent octagonal mid-aft armored citadel bulge (matching escort.webp!)
        (0.2, 0.92, 0.60),
        (1.0, 0.56, 0.44),
        (2.4, 0.52, 0.40),
        (3.6, 0.58, 0.44),
        (4.6, 0.34, 0.26),
    ]
    add_faceted_loft("Escort_Hull", sections, root, mats["hull_plate"])
    # Crimson flanking stripes along central bulge & spine
    add_box("Escort_DorsalSpine", (6.8, 0.42, 0.26), (0.0, 0.0, 0.48), root, mats["hull_steel"], bevel_w=0.03)
    add_box("Escort_CrimsonBand", (2.2, 1.98, 0.18), (-0.3, 0.0, 0.10), root, mats["crimson"], bevel_w=0.02)
    add_box("Escort_VentralKeel", (4.0, 0.24, 0.46), (-0.2, 0.0, -0.56), root, mats["hull_steel"], bevel_w=0.025)
    add_box("Escort_VentralCrimson", (3.2, 0.28, 0.14), (-0.2, 0.0, -0.74), root, mats["crimson"], bevel_w=0.01)

    add_haven_hammerhead("Escort_Fore", 3.60, 2.85, 1.15, 0.62, root, mats, is_fore=True, transverse_glow=True)
    add_haven_hammerhead("Escort_Aft", -3.55, 2.75, 1.12, 0.60, root, mats, is_fore=False, transverse_glow=True)

    add_haven_citadel(-0.35, 1.45, 0.82, 0.62, root, mats, tiers=2)
    add_haven_broadside(0.75, 2.15, 3, 0.64, 0.04, 0.28, root, mats, style="turret")
    add_haven_thrusters(-4.65, [(0.0, 0.0), (-0.42, 0.0), (0.42, 0.0)], 0.20, 0.44, root, mats)
    return root, 10.8


def build_cruiser(mats):
    """Haven CL / CA (Mars / Conqueror): Heavy boxy hammerheads, glowing orange neck rings, bulbous midship casemate."""
    root = make_root("Haven_Cruiser_Root")
    sections = [
        (-4.8, 0.48, 0.38),
        (-3.6, 0.72, 0.56),
        (-2.3, 0.58, 0.46),
        (-1.2, 0.96, 0.70),
        (1.2, 0.96, 0.70),
        (2.3, 0.58, 0.46),
        (3.6, 0.74, 0.56),
        (4.8, 0.40, 0.32),
    ]
    add_faceted_loft("Cruiser_Hull", sections, root, mats["hull_plate"])
    # Crimson twin dorsal/ventral war stripes
    add_box("Cruiser_DorsalArmor", (5.6, 0.62, 0.24), (0.0, 0.0, 0.68), root, mats["hull_steel"], bevel_w=0.03)
    add_box("Cruiser_CrimsonStripe", (4.8, 0.22, 0.10), (0.0, 0.0, 0.81), root, mats["crimson"], bevel_w=0.01)
    add_box("Cruiser_VentralKeel", (4.6, 0.44, 0.42), (0.0, 0.0, -0.72), root, mats["hull_steel"], bevel_w=0.03)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"Cruiser_Casemate_{sname}", (2.9, 0.42, 0.68), (0.0, side * 0.94, 0.0), root, mats["hull_steel"], bevel_w=0.04)
        add_box(f"Cruiser_CrimsonSide_{sname}", (2.6, 0.46, 0.16), (0.0, side * 0.96, 0.22), root, mats["crimson"], bevel_w=0.01)

    add_haven_hammerhead("Cruiser_Fore", 3.65, 3.55, 1.32, 0.76, root, mats, is_fore=True, transverse_glow=False)
    add_haven_hammerhead("Cruiser_Aft", -3.60, 3.35, 1.28, 0.74, root, mats, is_fore=False, transverse_glow=False)
    add_orange_neck_ring("Cruiser_ForeNeck", 2.52, 0.66, 0.40, root, mats)
    add_orange_neck_ring("Cruiser_AftNeck", -2.50, 0.64, 0.40, root, mats)

    add_haven_citadel(-0.20, 1.75, 0.88, 0.68, root, mats, tiers=2)
    add_haven_broadside(-1.25, 1.25, 4, 1.12, 0.02, 0.28, root, mats, style="turret")
    add_haven_thrusters(
        -4.95,
        [(0.0, 0.0), (-0.52, 0.18), (0.52, 0.18), (-0.52, -0.18), (0.52, -0.18)],
        0.21,
        0.48,
        root,
        mats,
    )
    return root, 11.4


def build_battlecruiser(mats):
    """Haven BC (Sultan / Warlord): Swept angular hammerheads, orange neck collars, dense broadside missile racks."""
    root = make_root("Haven_Battlecruiser_Root")
    sections = [
        (-4.9, 0.48, 0.38),
        (-3.8, 0.76, 0.58),
        (-2.5, 0.66, 0.52),
        (0.0, 0.94, 0.70),
        (2.5, 0.68, 0.52),
        (3.8, 0.82, 0.60),
        (5.0, 0.42, 0.32),
    ]
    add_faceted_loft("BC_Hull", sections, root, mats["hull_plate"])
    # Heavy broadside weapons deck
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"BC_Sponson_{sname}", (4.6, 0.48, 0.64), (0.0, side * 0.96, 0.0), root, mats["hull_steel"], bevel_w=0.04)
        add_box(f"BC_CrimsonBelt_{sname}", (4.2, 0.52, 0.18), (0.0, side * 0.98, 0.20), root, mats["crimson"], bevel_w=0.015)
    add_box("BC_DorsalSpine", (6.0, 0.64, 0.26), (0.0, 0.0, 0.68), root, mats["hull_steel"], bevel_w=0.03)
    add_box("BC_VentralKeel", (5.0, 0.46, 0.46), (-0.2, 0.0, -0.72), root, mats["hull_steel"], bevel_w=0.035)
    add_box("BC_VentralCrimson", (4.2, 0.24, 0.14), (-0.2, 0.0, -0.94), root, mats["crimson"], bevel_w=0.01)

    add_haven_hammerhead("BC_Fore", 3.85, 3.85, 1.44, 0.80, root, mats, is_fore=True, transverse_glow=False, swept=True)
    add_haven_hammerhead("BC_Aft", -3.80, 3.55, 1.38, 0.76, root, mats, is_fore=False, transverse_glow=False, swept=True)
    add_orange_neck_ring("BC_ForeNeck", 2.66, 0.72, 0.44, root, mats)
    add_orange_neck_ring("BC_AftNeck", -2.62, 0.70, 0.44, root, mats)

    add_haven_citadel(-0.40, 1.95, 0.92, 0.78, root, mats, tiers=3)
    add_haven_broadside(-1.95, 1.95, 6, 1.18, 0.04, 0.30, root, mats, style="missilerack")
    add_haven_thrusters(
        -5.05,
        [(-0.56, 0.22), (0.56, 0.22), (-0.56, -0.22), (0.56, -0.22), (0.0, 0.0)],
        0.24,
        0.52,
        root,
        mats,
    )
    return root, 11.8


def build_waller(mats):
    """Haven SD / DN (DuQuesne / Sovereign): Colossal rectangular fortress hammerheads with full-width orange trenches."""
    root = make_root("Haven_Waller_Root")
    sections = [
        (-4.9, 0.72, 0.58),
        (-3.6, 1.08, 0.84),
        (-2.2, 0.96, 0.76),
        (0.0, 1.24, 0.94),
        (2.2, 0.98, 0.78),
        (3.6, 1.10, 0.86),
        (4.9, 0.62, 0.48),
    ]
    add_faceted_loft("Waller_Hull", sections, root, mats["hull_plate"])
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"Waller_Casemate_{sname}", (4.6, 0.62, 0.98), (0.0, side * 1.18, 0.0), root, mats["hull_steel"], bevel_w=0.05)
        add_box(f"Waller_CrimsonHi_{sname}", (4.2, 0.66, 0.16), (0.0, side * 1.20, 0.30), root, mats["crimson"], bevel_w=0.015)
        add_box(f"Waller_CrimsonLo_{sname}", (4.2, 0.66, 0.16), (0.0, side * 1.20, -0.30), root, mats["crimson"], bevel_w=0.015)

    add_box("Waller_DorsalArmor", (5.4, 0.96, 0.30), (0.0, 0.0, 0.92), root, mats["hull_steel"], bevel_w=0.04)
    add_box("Waller_VentralKeel", (5.0, 0.84, 0.48), (0.0, 0.0, -0.96), root, mats["hull_steel"], bevel_w=0.04)
    add_box("Waller_VentralCrimson", (4.4, 0.36, 0.14), (0.0, 0.0, -1.18), root, mats["crimson"], bevel_w=0.012)

    add_haven_hammerhead("Waller_Fore", 3.65, 4.25, 1.68, 1.04, root, mats, is_fore=True, transverse_glow=True)
    add_haven_hammerhead("Waller_Aft", -3.60, 4.15, 1.64, 1.02, root, mats, is_fore=False, transverse_glow=True)

    add_haven_citadel(-0.20, 2.30, 1.12, 0.94, root, mats, tiers=3)
    # Bristling twin-deck broadside laser/graser teeth
    add_haven_broadside(-1.85, 1.85, 7, 1.44, 0.22, 0.29, root, mats, style="turret")
    add_haven_broadside(-1.85, 1.85, 7, 1.44, -0.22, 0.29, root, mats, style="turret")
    add_haven_thrusters(
        -5.08,
        [(0.0, 0.0), (-0.72, 0.24), (0.72, 0.24), (-0.72, -0.24), (0.72, -0.24)],
        0.26,
        0.54,
        root,
        mats,
    )
    return root, 12.0


def build_podnought(mats):
    """Haven SD(P) (Sovereign of Space / Shannon): Wide midship hexagonal pod-magazine bulge + crimson bulkheads."""
    root = make_root("Haven_Podnought_Root")
    sections = [
        (-4.9, 0.68, 0.56),
        (-3.6, 1.04, 0.82),
        (-2.2, 0.96, 0.76),
        (-1.1, 1.62, 1.04),  # Wide midship hexagonal pod-magazine bulge (matching podnought.webp!)
        (1.1, 1.62, 1.04),
        (2.2, 0.98, 0.78),
        (3.6, 1.08, 0.84),
        (4.9, 0.58, 0.46),
    ]
    add_faceted_loft("Pod_Hull", sections, root, mats["hull_plate"])
    # Heavy crimson collar bulkheads framing the midship pod magazine
    for cx in (-1.35, 1.35):
        add_box(f"Pod_CrimsonCollar_{cx:.1f}", (0.34, 3.24, 1.98), (cx, 0.0, 0.0), root, mats["crimson"], bevel_w=0.03)
    add_box("Pod_DorsalSpine", (6.2, 1.08, 0.34), (0.0, 0.0, 0.96), root, mats["hull_steel"], bevel_w=0.04)
    # Ventral pod drop-bay doors with orange readiness glow (dramatic during longitudinal roll!)
    for i in range(5):
        px = -1.2 + i * 0.6
        add_box(f"Pod_VentralDoor_{i}", (0.48, 1.90, 0.18), (px, 0.0, -1.04), root, mats["dark"], bevel_w=0.012)
        add_box(f"Pod_VentralGlow_{i}", (0.32, 1.55, 0.08), (px, 0.0, -1.12), root, mats["orange"], bevel_w=0.0)

    add_haven_hammerhead("Pod_Fore", 3.65, 4.15, 1.58, 0.98, root, mats, is_fore=True, transverse_glow=True)
    add_haven_hammerhead("Pod_Aft", -3.60, 4.10, 1.56, 0.96, root, mats, is_fore=False, transverse_glow=True)

    # 5 Pairs of massive armored pod-launch cells along the midship bulge flanks
    add_haven_broadside(-1.05, 1.05, 5, 1.58, 0.0, 0.46, root, mats, style="podbay")
    add_haven_citadel(-0.20, 1.85, 0.98, 0.82, root, mats, tiers=3)
    add_haven_thrusters(
        -5.05,
        [(0.0, 0.0), (-0.72, 0.24), (0.72, 0.24), (-0.72, -0.24), (0.72, -0.24)],
        0.26,
        0.54,
        root,
        mats,
    )
    return root, 12.0


def build_clac(mats):
    """Haven CLAC (Cimeterre / Haven Carrier): 4 pairs of huge warm-amber LAC bays framed in crimson bulkheads."""
    root = make_root("Haven_CLAC_Root")
    sections = [
        (-4.8, 0.64, 0.54),
        (-3.6, 0.98, 0.78),
        (-2.3, 0.94, 0.74),
        (0.0, 1.24, 0.88),
        (2.3, 0.94, 0.74),
        (3.6, 1.00, 0.78),
        (4.8, 0.54, 0.44),
    ]
    add_faceted_loft("CLAC_Hull", sections, root, mats["hull_plate"])
    add_box("CLAC_HangarBody", (4.6, 2.66, 1.24), (0.0, 0.0, 0.0), root, mats["hull_steel"], bevel_w=0.05)
    add_box("CLAC_DorsalSpine", (5.2, 0.92, 0.36), (0.0, 0.0, 0.76), root, mats["hull_plate"], bevel_w=0.035)
    add_box("CLAC_CrimsonSpine", (4.8, 1.02, 0.14), (0.0, 0.0, 0.66), root, mats["crimson"], bevel_w=0.012)
    # Ventral recovery deck with glowing amber launch/recovery slots
    add_box("CLAC_VentralDeck", (4.2, 1.75, 0.26), (0.0, 0.0, -0.72), root, mats["hull_steel"], bevel_w=0.03)
    for i in range(4):
        vx = -1.35 + i * 0.9
        add_box(f"CLAC_VentralBay_{i}", (0.66, 1.28, 0.10), (vx, 0.0, -0.84), root, mats["amber_bay"], bevel_w=0.0)

    add_haven_hammerhead("CLAC_Fore", 3.65, 3.90, 1.50, 0.92, root, mats, is_fore=True, transverse_glow=True)
    add_haven_hammerhead("CLAC_Aft", -3.60, 3.85, 1.48, 0.90, root, mats, is_fore=False, transverse_glow=True)

    # 4 Pairs of huge warm-amber glowing LAC hangars per flank (matching clac.webp!)
    add_haven_broadside(-1.60, 1.60, 4, 1.32, 0.02, 0.78, root, mats, style="hangar")
    add_haven_citadel(-0.25, 1.85, 0.82, 0.72, root, mats, tiers=2)
    add_haven_thrusters(
        -4.95,
        [(-0.62, 0.24), (0.62, 0.24), (-0.62, -0.24), (0.62, -0.24), (0.0, 0.18), (0.0, -0.18)],
        0.22,
        0.50,
        root,
        mats,
    )
    return root, 12.0


def add_single_haven_lac(prefix, offset, root, mats):
    """Single brutalist Havenite Cimeterre gunship LAC with 4 orange-glow outrigger nacelles & heavy nose cannon."""
    sub = bpy.data.objects.new(prefix, None)
    bpy.context.scene.collection.objects.link(sub)
    sub.parent = root
    sub.location = offset

    # Angular faceted gunship hull
    sections = [
        (-1.20, 0.42, 0.28),
        (-0.35, 0.56, 0.36),
        (0.55, 0.44, 0.28),
        (1.40, 0.14, 0.12),
    ]
    add_faceted_loft(f"{prefix}_Hull", sections, sub, mats["hull_plate"])
    # Crimson chevron stripe along fuselage
    add_box(f"{prefix}_Crimson", (1.65, 0.72, 0.18), (0.10, 0.0, 0.16), sub, mats["crimson"], bevel_w=0.015)
    # 4 Stubby quad outrigger nacelles with glowing orange impeller strips (matching lac.webp!)
    for nx in (-0.68, 0.52):
        for side, sname in [(-1.0, "P"), (1.0, "S")]:
            # Stubby wing pylon
            add_box(f"{prefix}_Pylon_{nx:.1f}_{sname}", (0.48, 0.65, 0.12), (nx, side * 0.62, 0.0), sub, mats["hull_steel"], bevel_w=0.012)
            # Outrigger impeller nacelle pod
            add_cyl(
                f"{prefix}_Nacelle_{nx:.1f}_{sname}",
                0.18,
                0.16,
                0.76,
                10,
                (nx, side * 0.92, 0.0),
                sub,
                mats["hull_steel"],
                rot=(0.0, math.pi * 0.5, 0.0),
                bevel_w=0.01,
                smooth=False,
            )
            add_box(f"{prefix}_Glow_{nx:.1f}_{sname}", (0.52, 0.08, 0.10), (nx, side * 0.92, 0.16), sub, mats["orange"], bevel_w=0.0)
            add_box(f"{prefix}_GlowV_{nx:.1f}_{sname}", (0.52, 0.08, 0.10), (nx, side * 0.92, -0.16), sub, mats["orange"], bevel_w=0.0)
    # Dorsal gun turret + heavy protruding nose graser barrel
    add_box(f"{prefix}_Turret", (0.46, 0.38, 0.22), (-0.15, 0.0, 0.36), sub, mats["hull_steel"], bevel_w=0.02)
    add_cyl(f"{prefix}_NoseGun", 0.055, 0.045, 0.85, 10, (1.58, 0.0, 0.0), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)
    # Triple aft thrusters
    for ty in (-0.24, 0.0, 0.24):
        add_cyl(f"{prefix}_Eng_{ty:.1f}", 0.12, 0.14, 0.30, 10, (-1.28, ty, 0.0), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01)
        add_cyl(f"{prefix}_GlowE_{ty:.1f}", 0.09, 0.09, 0.08, 10, (-1.42, ty, 0.0), sub, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def build_lac(mats):
    """Haven LAC: 3-ship V-formation squadron of heavy Cimeterre gunship LACs."""
    root = make_root("Haven_LAC_Root")
    add_single_haven_lac("HLAC_Lead", (1.28, 0.0, 0.18), root, mats)
    add_single_haven_lac("HLAC_Port", (-0.98, -1.82, -0.14), root, mats)
    add_single_haven_lac("HLAC_Stbd", (-0.98, 1.82, -0.14), root, mats)
    return root, 7.2


def render_hull(tier, builder_fn, res_x, res_y, is_square=False):
    tier_dir = os.path.join(OUT_ROOT, tier)
    os.makedirs(tier_dir, exist_ok=True)
    scene, cam = reset_scene()
    mats = create_haven_materials()
    root, ortho_scale = builder_fn(mats)

    # 1. 3/4 Hero beauty thumbnail (512x288)
    root.rotation_euler = (0.0, 0.0, 0.0)
    cam.data.type = "PERSP"
    cam.data.lens = 42.0
    cam_dist = 0.74 if is_square else 1.0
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

    print(f"WAVE2_RENDERED: {tier} ({res_x}x{res_y} x36)", flush=True)


def main():
    os.makedirs(OUT_ROOT, exist_ok=True)
    jobs = [
        ("escort", build_escort, 320, 128, False),
        ("cruiser", build_cruiser, 320, 128, False),
        ("battlecruiser", build_battlecruiser, 320, 128, False),
        ("waller", build_waller, 320, 128, False),
        ("podnought", build_podnought, 320, 128, False),
        ("clac", build_clac, 320, 128, False),
        ("lac", build_lac, 256, 256, True),
    ]
    for tier, fn, rx, ry, is_sq in jobs:
        render_hull(tier, fn, rx, ry, is_square=is_sq)
    print("WAVE2_ALL_RENDERS_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
