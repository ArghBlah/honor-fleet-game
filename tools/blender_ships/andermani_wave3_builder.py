#!/usr/bin/env python3
"""
Headless Blender Cycles builder & 36-frame 360° longitudinal roll-strip renderer
for Wave 3: Imperial Andermani Navy (IAN) — 7 Hull Classes.

Grounded in Andermani concept art & 2D sprites (assets/ship_sprites/andermani/*.webp):
  - Cool Prussian battleship steel-grey beveled angular armor (zero subway-tile textures)
  - Signature Imperial Crimson-Burgundy + Burnished Brass-Gold parallel stripes & chevrons
  - Crisp Ice-Cyan / Electric Steel-Blue impeller rings, edge strips & conduit channels
  - Distinct Prussian silhouettes: diamond-bulge escort, spearhead-prow cruiser,
    swept-wing battlecruiser, asymmetric T-hammerhead waller, twin-row open pod-trough
    podnought, twin-lateral-hangar CLAC, and 3-ship canard-wing gunship LAC squadron.

Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background \
    --python tools/blender_ships/andermani_wave3_builder.py
"""
import bpy
import bmesh
import math
import os
from mathutils import Vector

OUT_ROOT = "/tmp/andermani_wave3_renders"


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
        bg.inputs[0].default_value = (0.010, 0.014, 0.022, 1.0)
        bg.inputs[1].default_value = 0.34

    def add_sun(name, energy, color, rot_deg):
        ldata = bpy.data.lights.new(name=name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        ldata.angle = math.radians(2.6)
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        scene.collection.objects.link(lobj)
        lobj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        return lobj

    # Crisp cool-neutral starlight + warm brass-catching key so steel & brass read razor-sharp
    add_sun("Starlight_Key", 4.3, (1.0, 0.96, 0.90), (35.0, 22.0, -40.0))
    add_sun("Space_Cool_Fill", 1.85, (0.64, 0.82, 1.0), (-48.0, -26.0, 132.0))
    add_sun("Rim_Backlight", 2.5, (0.86, 0.94, 1.0), (62.0, -14.0, 155.0))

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
    metallic=0.58,
    rough_lo=0.30,
    rough_hi=0.52,
    noise_scale=2.0,
    bump_strength=0.036,
    ao_dist=0.58,
):
    mat = bpy.data.materials.new(mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    # Longitudinal brushed-steel weathering (ZERO brick/subway-tile textures!)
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
    noise_fine.inputs["Detail"].default_value = 7.5
    noise_fine.inputs["Roughness"].default_value = 0.66
    nt.links.new(mapping.outputs["Vector"], noise_fine.inputs["Vector"])

    mix_grime = nt.nodes.new("ShaderNodeMix")
    mix_grime.data_type = "RGBA"
    mix_grime.inputs["A"].default_value = (*base_col, 1.0)
    mix_grime.inputs["B"].default_value = (*grime_col, 1.0)

    ramp_grime = nt.nodes.new("ShaderNodeValToRGB")
    ramp_grime.color_ramp.elements[0].position = 0.35
    ramp_grime.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp_grime.color_ramp.elements[1].position = 0.72
    ramp_grime.color_ramp.elements[1].color = (0.45, 0.45, 0.45, 1.0)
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


def build_emissive_shader(mat_name, base_col, emissive_col, strength=4.6):
    mat = bpy.data.materials.new(mat_name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.14
    bsdf.inputs["Emission Color"].default_value = (*emissive_col, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def create_andermani_materials():
    return {
        "hull_steel": build_concept_shader(
            "IAN_Hull_Steel",
            base_col=(0.40, 0.44, 0.49),
            dark_col=(0.095, 0.11, 0.135),
            grime_col=(0.26, 0.29, 0.33),
            metallic=0.58,
            rough_lo=0.30,
            rough_hi=0.50,
            noise_scale=1.8,
            bump_strength=0.036,
            ao_dist=0.58,
        ),
        "hull_dark": build_concept_shader(
            "IAN_Hull_Dark",
            base_col=(0.22, 0.25, 0.29),
            dark_col=(0.050, 0.060, 0.075),
            grime_col=(0.15, 0.17, 0.20),
            metallic=0.68,
            rough_lo=0.28,
            rough_hi=0.48,
            noise_scale=2.2,
            bump_strength=0.038,
            ao_dist=0.52,
        ),
        "crimson": build_concept_shader(
            "IAN_Imperial_Crimson",
            base_col=(0.44, 0.072, 0.068),
            dark_col=(0.12, 0.018, 0.018),
            grime_col=(0.28, 0.048, 0.045),
            metallic=0.36,
            rough_lo=0.32,
            rough_hi=0.48,
            noise_scale=2.4,
            bump_strength=0.028,
            ao_dist=0.46,
        ),
        "brass": build_concept_shader(
            "IAN_Prussian_Brass",
            base_col=(0.68, 0.52, 0.18),
            dark_col=(0.22, 0.15, 0.045),
            grime_col=(0.46, 0.34, 0.12),
            metallic=0.84,
            rough_lo=0.24,
            rough_hi=0.40,
            noise_scale=2.6,
            bump_strength=0.024,
            ao_dist=0.42,
        ),
        "dark": build_concept_shader(
            "IAN_Dark_Mech",
            base_col=(0.060, 0.068, 0.080),
            dark_col=(0.016, 0.018, 0.024),
            grime_col=(0.090, 0.098, 0.110),
            metallic=0.84,
            rough_lo=0.24,
            rough_hi=0.42,
            noise_scale=3.2,
            bump_strength=0.026,
            ao_dist=0.38,
        ),
        "cyan": build_emissive_shader(
            "IAN_Impeller_Cyan", (0.34, 0.90, 1.0), (0.32, 0.88, 1.0), strength=4.8
        ),
        "amber_bay": build_emissive_shader(
            "IAN_Amber_Bay", (1.0, 0.68, 0.22), (1.0, 0.62, 0.16), strength=3.4
        ),
        "engine": build_emissive_shader(
            "IAN_Engine_Core", (0.58, 0.92, 1.0), (0.42, 0.84, 1.0), strength=5.0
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


def add_box(name, size, loc, root, mat, rot=(0, 0, 0), bevel_w=0.024):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    return add_mesh_obj(name, bm, root, mat, loc=loc, rot=rot, bevel_w=bevel_w)


def add_cyl(name, r1, r2, depth, segs, loc, root, mat, rot=(0, 0, 0), bevel_w=0.014, smooth=True):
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
    """Crisp Prussian octagonal beveled hull loft along X."""
    bm = bmesh.new()
    n_pts = 8
    rings = []
    for x, ry, rz in sections:
        ring = []
        for i in range(n_pts):
            ang = math.radians(22.5 + i * 45.0)
            y = math.cos(ang) * ry * 1.07
            z = math.sin(ang) * rz * 1.07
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


def add_prussian_stripe(name, size, loc, root, mats, rot=(0, 0, 0)):
    """Signature Imperial Andermani crimson band bordered in burnished Prussian brass-gold."""
    sx, sy, sz = size
    add_box(f"{name}_Brass", (sx * 1.38, sy * 1.01, sz * 1.01), loc, root, mats["brass"], rot=rot, bevel_w=0.008)
    add_box(f"{name}_Crim", (sx, sy * 1.03, sz * 1.03), loc, root, mats["crimson"], rot=rot, bevel_w=0.006)


def add_cyan_collar(name, x_pos, ry, width, root, mats, flanked=True):
    """Full-circumference glowing ice-cyan impeller waist collar flanked by crimson & brass bands."""
    add_cyl(f"{name}_Dark", ry * 1.05, ry * 1.05, width * 1.15, 16, (x_pos, 0.0, 0.0), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01, smooth=False)
    add_cyl(f"{name}_Cyan", ry * 1.13, ry * 1.13, width * 0.46, 16, (x_pos, 0.0, 0.0), root, mats["cyan"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0, smooth=False)
    if flanked:
        for sign, sname in [(-1.0, "A"), (1.0, "F")]:
            fx = x_pos + sign * (width * 0.72)
            add_cyl(f"{name}_Crim_{sname}", ry * 1.07, ry * 1.07, width * 0.34, 16, (fx, 0.0, 0.0), root, mats["crimson"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.008, smooth=False)
            add_cyl(f"{name}_Brass_{sname}", ry * 1.09, ry * 1.09, width * 0.14, 16, (fx + sign * width * 0.22, 0.0, 0.0), root, mats["brass"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.004, smooth=False)


def add_ian_thrusters(x_aft, offsets, radius, depth, root, mats):
    """Prussian multi-bell stern fusion exhaust clusters with crisp ice-blue cores."""
    for idx, (ty, tz) in enumerate(offsets):
        add_cyl(f"ThrusterBell_{idx}", radius * 0.82, radius * 1.12, depth, 14, (x_aft, ty, tz), root, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.012, smooth=False)
        add_cyl(f"ThrusterCore_{idx}", radius * 0.70, radius * 0.70, depth * 0.22, 14, (x_aft - depth * 0.44, ty, tz), root, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def add_ian_turret(name, loc, size, root, mats, rot_z=0.0, z_dir=1.0):
    """Heavy Prussian twin-barrel naval turret."""
    tx, ty, tz = loc
    add_cyl(f"{name}_Base", size * 0.58, size * 0.46, size * 0.36, 10, (tx, ty, tz), root, mats["hull_dark"], bevel_w=0.012, smooth=False)
    add_box(f"{name}_Head", (size * 0.88, size * 0.72, size * 0.42), (tx, ty, tz + z_dir * size * 0.22), root, mats["hull_steel"], rot=(0.0, 0.0, rot_z), bevel_w=0.015)
    cos_r, sin_r = math.cos(rot_z), math.sin(rot_z)
    for b_off in (-size * 0.18, size * 0.18):
        bx = tx + cos_r * (size * 0.72) - sin_r * b_off
        by = ty + sin_r * (size * 0.72) + cos_r * b_off
        add_cyl(
            f"{name}_Brl_{b_off:.2f}",
            size * 0.085,
            size * 0.068,
            size * 0.88,
            8,
            (bx, by, tz + z_dir * size * 0.24),
            root,
            mats["dark"],
            rot=(0.0, math.pi * 0.5, rot_z),
            bevel_w=0.0,
        )


def add_ian_citadel(x_pos, length, width, height, root, mats, tiers=2):
    """Angular terraced Prussian command superstructure with crimson+brass accent & ice-blue bridge slit."""
    for t in range(tiers):
        frac = 1.0 - t * 0.24
        tl = length * frac
        tw = width * frac
        th = height * (0.46 if t == 0 else 0.36)
        tz = height * 0.30 + sum(height * (0.46 if k == 0 else 0.36) * 0.85 for k in range(t))
        mat = mats["hull_steel"] if t == 0 else mats["hull_dark"]
        add_box(f"Citadel_T{t}", (tl, tw, th), (x_pos - t * 0.05, 0.0, tz), root, mat, bevel_w=0.024)
        if t == tiers - 1:
            add_box("Citadel_Brass", (tl * 0.94, tw * 1.04, th * 0.16), (x_pos - t * 0.05, 0.0, tz + th * 0.46), root, mats["brass"], bevel_w=0.006)
            add_box("Citadel_Slit", (tl * 0.14, tw * 0.74, th * 0.28), (x_pos - t * 0.05 + tl * 0.46, 0.0, tz + th * 0.06), root, mats["cyan"], bevel_w=0.004)


def add_swept_t_hammerhead(
    prefix,
    x_pos,
    span,
    chord,
    height,
    root,
    mats,
    is_fore=True,
    sweep_deg=18.0,
    edge_glow=True,
    endcaps=True,
):
    """
    Swept Prussian eagle-wing / T-hammerhead with brass+crimson livery stripes,
    wingtip endcaps, and optional ice-cyan leading/trailing impeller strips.
    """
    add_box(f"{prefix}_Hub", (chord * 1.15, span * 0.36, height * 1.06), (x_pos, 0.0, 0.0), root, mats["hull_steel"], bevel_w=0.045)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        rot_z = side * math.radians(-sweep_deg if is_fore else sweep_deg)
        wing_x = x_pos + (-0.22 if is_fore else 0.22)
        wing_y = side * (span * 0.30)
        wing_len = span * 0.44
        add_box(
            f"{prefix}_Wing_{sname}",
            (chord * 0.92, wing_len, height * 0.84),
            (wing_x, wing_y, 0.0),
            root,
            mats["hull_steel"],
            rot=(0.0, 0.0, rot_z),
            bevel_w=0.038,
        )
        # Crimson + Brass imperial stripe down each wing
        add_prussian_stripe(
            f"{prefix}_Stripe_{sname}",
            (chord * 0.20, wing_len * 0.94, height * 0.90),
            (wing_x, wing_y, 0.0),
            root,
            mats,
            rot=(0.0, 0.0, rot_z),
        )
        if edge_glow:
            gx_off = (chord * 0.46) if is_fore else (-chord * 0.46)
            add_box(
                f"{prefix}_CyanEdge_{sname}",
                (chord * 0.12, wing_len * 0.82, height * 0.48),
                (wing_x + gx_off * math.cos(rot_z), wing_y + gx_off * math.sin(rot_z), 0.0),
                root,
                mats["cyan"],
                rot=(0.0, 0.0, rot_z),
                bevel_w=0.0,
            )
        if endcaps:
            cap_x = wing_x - math.sin(rot_z) * (wing_len * 0.50 * side)
            cap_y = side * (span * 0.50)
            add_box(
                f"{prefix}_Cap_{sname}",
                (chord * 1.08, span * 0.08, height * 0.94),
                (cap_x, cap_y, 0.0),
                root,
                mats["hull_dark"],
                bevel_w=0.025,
            )


# ==================== 7 ANDERMANI WAVE 3 HULL BUILDERS ====================

def build_escort(mats):
    """IAN DD / FF (Gepard / Falke): Diamond midship bulge, T-hammerheads with cylindrical ice-cyan ring pods."""
    root = make_root("IAN_Escort_Root")
    sections = [
        (-4.5, 0.34, 0.28),
        (-3.4, 0.44, 0.36),
        (-2.2, 0.46, 0.38),
        (-0.8, 1.08, 0.62),  # Iconic diamond/hexagonal midship bulge (matching escort.webp!)
        (0.2, 0.98, 0.58),
        (1.2, 0.52, 0.40),
        (2.8, 0.44, 0.36),
        (3.8, 0.50, 0.38),
        (4.6, 0.30, 0.24),
    ]
    add_faceted_loft("Escort_Hull", sections, root, mats["hull_steel"])
    add_box("Escort_Spine", (7.6, 0.42, 0.22), (0.0, 0.0, 0.44), root, mats["hull_dark"], bevel_w=0.028)
    add_box("Escort_Keel", (5.4, 0.28, 0.38), (-0.2, 0.0, -0.52), root, mats["hull_dark"], bevel_w=0.025)
    # Forward crimson + brass chevron collar & midship crimson trim
    add_prussian_stripe("Escort_FwdChev", (0.28, 1.06, 0.82), (2.15, 0.0, 0.0), root, mats)
    add_prussian_stripe("Escort_MidTrim", (0.22, 2.22, 0.24), (-0.35, 0.0, 0.24), root, mats)

    # Fore & Aft T-hammerheads capped with cylindrical glowing ice-blue impeller pods!
    for hx, pname, span in [(3.85, "Fore", 3.10), (-3.80, "Aft", 3.05)]:
        add_box(f"Escort_{pname}_Bar", (0.92, span * 0.78, 0.46), (hx, 0.0, 0.0), root, mats["hull_steel"], bevel_w=0.04)
        add_box(f"Escort_{pname}_Conduit", (0.14, span * 0.82, 0.52), (hx, 0.0, 0.0), root, mats["cyan"], bevel_w=0.0)
        for side, sname in [(-1.0, "P"), (1.0, "S")]:
            py = side * (span * 0.44)
            add_cyl(f"Escort_{pname}_Pod_{sname}", 0.42, 0.36, 0.62, 14, (hx, py, 0.0), root, mats["hull_dark"], rot=(math.pi * 0.5, 0.0, 0.0), bevel_w=0.02, smooth=False)
            add_cyl(f"Escort_{pname}_Ring_{sname}", 0.46, 0.46, 0.14, 14, (hx, py, 0.0), root, mats["cyan"], rot=(math.pi * 0.5, 0.0, 0.0), bevel_w=0.0, smooth=False)

    add_ian_citadel(-0.55, 1.50, 0.74, 0.54, root, mats, tiers=2)
    add_ian_turret("Escort_Tur1", (0.45, 0.0, 0.52), 0.42, root, mats, rot_z=0.0)
    add_ian_turret("Escort_Tur2", (1.65, 0.0, 0.46), 0.36, root, mats, rot_z=0.0)
    add_ian_thrusters(-4.65, [(0.0, 0.0), (-0.36, 0.0), (0.36, 0.0)], 0.18, 0.42, root, mats)
    return root, 10.8


def build_cruiser(mats):
    """IAN CL / CA (Prinz Adalbert / Prinz Eugen): Iconic spearhead arrow-prow + full-width ice-cyan transverse strips."""
    root = make_root("IAN_Cruiser_Root")
    sections = [
        (-4.8, 0.56, 0.40),
        (-3.6, 1.48, 0.62),  # Wide tapered aft hammerhead
        (-2.2, 0.68, 0.50),
        (-1.0, 0.92, 0.64),
        (1.0, 0.90, 0.64),
        (2.1, 0.68, 0.50),
        (2.8, 1.62, 0.66),   # Broad spearhead shoulder
        (4.1, 0.72, 0.42),   # Narrowing spearhead prow
        (5.1, 0.18, 0.18),   # Pointed arrow tip!
    ]
    add_faceted_loft("Cruiser_Hull", sections, root, mats["hull_steel"])
    # Twin parallel crimson + brass dorsal & ventral racing stripes
    add_box("Cruiser_Spine", (6.4, 0.54, 0.24), (0.0, 0.0, 0.62), root, mats["hull_dark"], bevel_w=0.03)
    add_box("Cruiser_Keel", (5.6, 0.48, 0.36), (-0.1, 0.0, -0.66), root, mats["hull_dark"], bevel_w=0.03)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"Cruiser_BrassRail_{sname}", (6.8, 0.12, 0.10), (0.1, side * 0.42, 0.66), root, mats["brass"], bevel_w=0.008)
        add_box(f"Cruiser_CrimRail_{sname}", (6.8, 0.14, 0.10), (0.1, side * 0.56, 0.64), root, mats["crimson"], bevel_w=0.008)
        # 5-cell recessed broadside missile launcher banks along midship waist
        add_box(f"Cruiser_MslBank_{sname}", (2.2, 0.38, 0.60), (-0.25, side * 0.96, 0.0), root, mats["hull_dark"], bevel_w=0.025)
        for mi in range(5):
            mx = -1.10 + mi * 0.42
            add_box(f"Cruiser_MslCell_{sname}_{mi}", (0.26, 0.42, 0.42), (mx, side * 1.00, 0.0), root, mats["dark"], bevel_w=0.008)

    # Full-width glowing ice-cyan transverse impeller bars across fore spearhead & aft hammerhead!
    for gx, gspan, gname in [(2.85, 3.40, "Fore"), (-3.55, 3.15, "Aft")]:
        add_box(f"Cruiser_{gname}_GlowRim", (0.34, gspan * 1.01, 1.38), (gx, 0.0, 0.0), root, mats["dark"], bevel_w=0.015)
        add_box(f"Cruiser_{gname}_GlowBar", (0.18, gspan * 1.04, 1.44), (gx, 0.0, 0.0), root, mats["cyan"], bevel_w=0.0)
        add_prussian_stripe(f"Cruiser_{gname}_Trim", (0.16, gspan * 0.96, 1.32), (gx + (0.34 if gname == "Fore" else -0.34), 0.0, 0.0), root, mats)

    add_ian_citadel(-1.55, 1.65, 0.78, 0.60, root, mats, tiers=2)
    add_ian_turret("Cruiser_ForeTur", (3.65, 0.0, 0.52), 0.44, root, mats)
    add_ian_turret("Cruiser_MidTur", (2.25, 0.0, 0.58), 0.44, root, mats)
    add_ian_thrusters(-4.95, [(0.0, 0.0), (-0.54, 0.0), (0.54, 0.0)], 0.22, 0.48, root, mats)
    return root, 11.4


def build_battlecruiser(mats):
    """IAN BC (Derfflinger / Seydlitz): Swept eagle-wing forward hammerhead, twin ice-cyan waist collars, 4 dorsal turrets."""
    root = make_root("IAN_Battlecruiser_Root")
    sections = [
        (-4.9, 0.42, 0.34),
        (-3.6, 0.68, 0.52),
        (-2.2, 1.06, 0.70),
        (-0.5, 1.12, 0.72),
        (1.6, 0.78, 0.58),
        (3.2, 0.68, 0.52),
        (4.8, 0.36, 0.28),
    ]
    add_faceted_loft("BC_Hull", sections, root, mats["hull_steel"])
    add_box("BC_DorsalDeck", (7.4, 0.68, 0.26), (0.0, 0.0, 0.68), root, mats["hull_dark"], bevel_w=0.03)
    add_box("BC_CrimCenter", (6.8, 0.22, 0.10), (0.2, 0.0, 0.82), root, mats["crimson"], bevel_w=0.01)
    add_box("BC_VentralKeel", (6.0, 0.48, 0.44), (-0.2, 0.0, -0.72), root, mats["hull_dark"], bevel_w=0.032)
    add_prussian_stripe("BC_KeelTrim", (5.2, 0.24, 0.14), (-0.2, 0.0, -0.94), root, mats)

    # Swept-back eagle-wing forward hammerhead with tip endplates!
    add_swept_t_hammerhead("BC_ForeWing", 3.65, 4.10, 1.15, 0.66, root, mats, is_fore=True, sweep_deg=24.0, edge_glow=False, endcaps=True)
    # Twin-pod stern engine nacelles flanking the tail (matching battlecruiser.webp!)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"BC_AftPod_{sname}", (1.65, 0.58, 0.56), (-4.15, side * 0.88, 0.0), root, mats["hull_steel"], bevel_w=0.035)
        add_prussian_stripe(f"BC_AftPodTrim_{sname}", (0.26, 0.62, 0.60), (-4.35, side * 0.88, 0.0), root, mats)
        # Broadside twin turrets
        for bx_i, bx in enumerate([-1.35, -0.45, 0.85, 1.55]):
            add_ian_turret(f"BC_SideTur_{sname}_{bx_i}", (bx, side * 1.06, 0.12), 0.38, root, mats, rot_z=side * math.pi * 0.5)

    # Twin glowing ice-cyan waist impeller collars fore & aft!
    add_cyan_collar("BC_ForeCollar", 2.75, 0.72, 0.44, root, mats, flanked=True)
    add_cyan_collar("BC_AftCollar", -3.15, 0.72, 0.44, root, mats, flanked=True)

    add_ian_citadel(-1.45, 2.05, 0.90, 0.72, root, mats, tiers=3)
    # 4 heavy centerline dorsal turrets stepping forward along the spine
    for ti, tx in enumerate([0.15, 1.05, 1.95, 3.25]):
        add_ian_turret(f"BC_CenterTur_{ti}", (tx, 0.0, 0.76), 0.44, root, mats)

    add_ian_thrusters(-5.05, [(0.0, 0.0), (-0.88, 0.0), (0.88, 0.0)], 0.25, 0.52, root, mats)
    return root, 11.8


def build_waller(mats):
    """IAN DN / SD (Kaiser Wilhelm / Friedrich der Grosse): Massive asymmetric T-hammerhead + twin crimson/brass/cyan collars."""
    root = make_root("IAN_Waller_Root")
    sections = [
        (-4.9, 0.64, 0.50),
        (-3.6, 0.88, 0.68),
        (-2.2, 1.08, 0.82),
        (0.0, 1.18, 0.88),
        (2.2, 1.04, 0.80),
        (3.6, 0.92, 0.72),
        (4.9, 0.56, 0.44),
    ]
    add_faceted_loft("Waller_Hull", sections, root, mats["hull_steel"])
    # Heavy broadside armored casemates with crimson+brass midship cross-crest
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"Waller_Casemate_{sname}", (4.6, 0.54, 0.92), (0.0, side * 1.14, 0.0), root, mats["hull_dark"], bevel_w=0.045)
        add_prussian_stripe(f"Waller_MidCrest_{sname}", (0.85, 0.62, 0.98), (0.0, side * 1.16, 0.0), root, mats)
        # Broadside triple-rack missile/graser banks (aft) & twin turrets (fore)
        for bi, bx in enumerate([-1.70, -1.15, -0.60]):
            add_box(f"Waller_Rack_{sname}_{bi}", (0.42, 0.36, 0.66), (bx, side * 1.44, 0.0), root, mats["dark"], bevel_w=0.015)
        for gi, gx in enumerate([0.75, 1.25, 1.75]):
            add_ian_turret(f"Waller_SideTur_{sname}_{gi}", (gx, side * 1.34, 0.16), 0.38, root, mats, rot_z=side * math.pi * 0.5)

    add_box("Waller_DorsalArmor", (5.4, 0.96, 0.28), (0.0, 0.0, 0.88), root, mats["hull_dark"], bevel_w=0.04)
    add_box("Waller_VentralKeel", (5.2, 0.80, 0.46), (0.0, 0.0, -0.92), root, mats["hull_dark"], bevel_w=0.04)
    add_prussian_stripe("Waller_KeelTrim", (4.4, 0.34, 0.14), (0.0, 0.0, -1.14), root, mats)

    # Massive asymmetric wide swept-T forward hammerhead + narrower swept aft stabilizer fins!
    add_swept_t_hammerhead("Waller_Fore", 3.80, 4.45, 1.38, 0.96, root, mats, is_fore=True, sweep_deg=18.0, edge_glow=False, endcaps=True)
    add_swept_t_hammerhead("Waller_Aft", -3.95, 2.95, 1.12, 0.84, root, mats, is_fore=False, sweep_deg=16.0, edge_glow=False, endcaps=False)

    # Twin full-circumference crimson + brass + ice-cyan impeller ring collars!
    add_cyan_collar("Waller_ForeCollar", 2.65, 0.98, 0.50, root, mats, flanked=True)
    add_cyan_collar("Waller_AftCollar", -2.75, 0.96, 0.50, root, mats, flanked=True)

    add_ian_citadel(-0.15, 2.20, 1.06, 0.88, root, mats, tiers=3)
    add_ian_turret("Waller_ForeTur", (1.25, 0.0, 0.92), 0.54, root, mats)
    add_ian_turret("Waller_AftTur", (-1.45, 0.0, 0.92), 0.54, root, mats)
    add_ian_thrusters(
        -5.08,
        [(0.0, 0.0), (-0.72, 0.22), (0.72, 0.22), (-0.72, -0.22), (0.72, -0.22)],
        0.25,
        0.54,
        root,
        mats,
    )
    return root, 12.0


def build_podnought(mats):
    """IAN SD(P) (Asgard / Bismarck): Colossal twin-row open spinal pod-trough superdreadnought."""
    root = make_root("IAN_Podnought_Root")
    sections = [
        (-4.9, 0.72, 0.58),
        (-3.6, 1.06, 0.82),
        (-2.2, 1.14, 0.86),
        (-1.2, 1.52, 0.96),
        (1.2, 1.52, 0.96),
        (2.2, 1.08, 0.82),
        (3.6, 1.04, 0.82),
        (4.9, 0.62, 0.48),
    ]
    add_faceted_loft("Pod_Hull", sections, root, mats["hull_steel"])

    # Signature open twin-row spinal pod-trough down the center of the ship (matching podnought.webp!)
    add_box("Pod_TroughBed", (3.65, 1.82, 0.26), (-0.20, 0.0, 0.88), root, mats["dark"], bevel_w=0.02)
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        # Crimson + brass flanking rails outside the pod trough
        add_box(f"Pod_BrassRail_{sname}", (4.2, 0.14, 0.18), (-0.20, side * 1.18, 0.92), root, mats["brass"], bevel_w=0.008)
        add_box(f"Pod_CrimRail_{sname}", (4.2, 0.16, 0.18), (-0.20, side * 1.32, 0.90), root, mats["crimson"], bevel_w=0.008)
        # 10 individual armored grey missile pods in each dorsal row (2x10 = 20 pods!)
        for pi in range(10):
            px = -1.78 + pi * 0.35
            add_box(f"Pod_DorsalCell_{sname}_{pi}", (0.26, 0.58, 0.24), (px, side * 0.44, 1.02), root, mats["hull_steel"], bevel_w=0.015)
            # Ventral pod drop-bay doors with crisp ice-cyan readiness strips (looks awesome at 180 deg roll!)
            if pi % 2 == 0:
                add_box(f"Pod_VentralDoor_{sname}_{pi}", (0.56, 0.62, 0.16), (px + 0.16, side * 0.46, -0.98), root, mats["dark"], bevel_w=0.01)
                add_box(f"Pod_VentralGlow_{sname}_{pi}", (0.38, 0.40, 0.08), (px + 0.16, side * 0.46, -1.06), root, mats["cyan"], bevel_w=0.0)
        # Broadside heavy defensive turrets
        for ti, tx in enumerate([-1.30, -0.55, 0.95]):
            add_ian_turret(f"Pod_SideTur_{sname}_{ti}", (tx, side * 1.48, 0.20), 0.42, root, mats, rot_z=side * math.pi * 0.5)

    # Massive swept-T forward hammerhead + narrower aft hammerhead with ice-cyan edge glow strips!
    add_swept_t_hammerhead("Pod_Fore", 3.80, 4.45, 1.44, 0.98, root, mats, is_fore=True, sweep_deg=18.0, edge_glow=True, endcaps=True)
    add_swept_t_hammerhead("Pod_Aft", -3.75, 3.75, 1.32, 0.92, root, mats, is_fore=False, sweep_deg=16.0, edge_glow=True, endcaps=True)

    # Forward & aft command citadels bookending the open pod trough
    add_ian_citadel(2.25, 1.45, 0.92, 0.72, root, mats, tiers=2)
    add_ian_citadel(-2.75, 1.35, 0.88, 0.66, root, mats, tiers=2)
    add_ian_thrusters(
        -5.06,
        [(0.0, 0.22), (0.0, -0.22), (-0.72, 0.24), (0.72, 0.24), (-0.72, -0.24), (0.72, -0.24)],
        0.24,
        0.54,
        root,
        mats,
    )
    return root, 12.0


def build_clac(mats):
    """IAN CLAC (Lützow): Heavy armored carrier with twin opposing lateral LAC hangar bays & warm amber guide lights."""
    root = make_root("IAN_CLAC_Root")
    sections = [
        (-4.8, 0.62, 0.52),
        (-3.6, 0.96, 0.76),
        (-2.2, 0.92, 0.74),
        (-1.1, 1.42, 0.90),
        (1.1, 1.42, 0.90),
        (2.2, 0.92, 0.74),
        (3.6, 0.98, 0.76),
        (4.8, 0.52, 0.44),
    ]
    add_faceted_loft("CLAC_Hull", sections, root, mats["hull_steel"])
    # Armored central spine dividing the two huge opposing lateral hangar bays (matching clac.webp!)
    add_box("CLAC_CenterSpine", (5.8, 0.96, 1.36), (0.0, 0.0, 0.08), root, mats["hull_dark"], bevel_w=0.04)
    # Transverse crimson bulkhead frames fore & aft of the hangar bays
    for bx in (-1.28, 1.28):
        add_box(f"CLAC_CrimBulk_{bx:.1f}", (0.24, 2.94, 1.62), (bx, 0.0, 0.0), root, mats["crimson"], bevel_w=0.015)

    # Twin huge opposing recessed lateral LAC hangar bays with warm amber guide light strips!
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        add_box(f"CLAC_BayDeck_{sname}", (2.26, 0.98, 0.96), (0.0, side * 1.06, 0.0), root, mats["dark"], bevel_w=0.025)
        add_box(f"CLAC_BayRoof_{sname}", (2.34, 0.42, 0.18), (0.0, side * 1.46, 0.56), root, mats["hull_steel"], bevel_w=0.02)
        add_box(f"CLAC_BayFloor_{sname}", (2.34, 0.42, 0.18), (0.0, side * 1.46, -0.56), root, mats["hull_steel"], bevel_w=0.02)
        # Warm amber hangar guide light bars along top & bottom rims
        for lz in (-0.36, 0.36):
            add_box(f"CLAC_Amber_{sname}_{lz:.1f}", (2.05, 0.14, 0.10), (0.0, side * 1.38, lz), root, mats["amber_bay"], bevel_w=0.0)
        # Longitudinal crimson hull stripe
        add_box(f"CLAC_SideCrim_{sname}", (7.0, 0.14, 0.14), (0.0, side * 0.92, 0.72), root, mats["crimson"], bevel_w=0.008)

    # Ventral recovery bay slot with warm amber guide glow
    add_box("CLAC_VentralBay", (2.40, 1.40, 0.18), (0.0, 0.0, -0.88), root, mats["dark"], bevel_w=0.015)
    add_box("CLAC_VentralGlow", (2.00, 0.96, 0.08), (0.0, 0.0, -0.96), root, mats["amber_bay"], bevel_w=0.0)

    # Heavy fore & aft hammerheads with crisp ice-cyan impeller strips
    add_swept_t_hammerhead("CLAC_Fore", 3.85, 3.85, 1.28, 0.88, root, mats, is_fore=True, sweep_deg=14.0, edge_glow=True, endcaps=True)
    add_swept_t_hammerhead("CLAC_Aft", -3.80, 3.80, 1.26, 0.86, root, mats, is_fore=False, sweep_deg=14.0, edge_glow=True, endcaps=True)

    add_ian_citadel(-1.35, 1.75, 0.82, 0.68, root, mats, tiers=2)
    add_ian_turret("CLAC_ForeTur1", (1.25, 0.0, 0.78), 0.48, root, mats)
    add_ian_turret("CLAC_ForeTur2", (2.45, 0.0, 0.72), 0.44, root, mats)
    add_ian_thrusters(-4.95, [(0.0, 0.0), (-0.62, 0.20), (0.62, 0.20), (-0.62, -0.20), (0.62, -0.20)], 0.22, 0.48, root, mats)
    return root, 12.0


def add_single_ian_lac(prefix, offset, root, mats):
    """Single Prussian heavy gunship LAC: swept-forward canard + swept-back main wings with ice-cyan edge strips & nose graser."""
    sub = bpy.data.objects.new(prefix, None)
    bpy.context.scene.collection.objects.link(sub)
    sub.parent = root
    sub.location = offset

    sections = [
        (-1.18, 0.44, 0.28),
        (-0.30, 0.60, 0.36),
        (0.58, 0.48, 0.30),
        (1.38, 0.22, 0.16),
    ]
    add_faceted_loft(f"{prefix}_Hull", sections, sub, mats["hull_steel"])
    add_prussian_stripe(f"{prefix}_Trim", (0.28, 0.96, 0.42), (0.68, 0.0, 0.04), sub, mats)

    # Swept-forward canards & swept-back main wings with ice-cyan edge strips & endplates!
    for side, sname in [(-1.0, "P"), (1.0, "S")]:
        # Rear main swept wing
        r_rot = side * math.radians(20.0)
        add_box(f"{prefix}_MainWing_{sname}", (0.58, 0.96, 0.12), (-0.64, side * 0.78, 0.0), sub, mats["hull_steel"], rot=(0.0, 0.0, r_rot), bevel_w=0.015)
        add_box(f"{prefix}_MainCrim_{sname}", (0.18, 0.84, 0.14), (-0.74, side * 0.78, 0.0), sub, mats["crimson"], rot=(0.0, 0.0, r_rot), bevel_w=0.005)
        add_box(f"{prefix}_MainGlow_{sname}", (0.10, 0.78, 0.14), (-0.36, side * 0.80, 0.0), sub, mats["cyan"], rot=(0.0, 0.0, r_rot), bevel_w=0.0)
        add_box(f"{prefix}_MainCap_{sname}", (0.62, 0.10, 0.18), (-0.64, side * 1.24, 0.0), sub, mats["hull_dark"], bevel_w=0.01)

        # Forward canard wing
        f_rot = side * math.radians(-22.0)
        add_box(f"{prefix}_Canard_{sname}", (0.48, 0.78, 0.11), (0.64, side * 0.68, 0.0), sub, mats["hull_steel"], rot=(0.0, 0.0, f_rot), bevel_w=0.014)
        add_box(f"{prefix}_CanGlow_{sname}", (0.09, 0.62, 0.13), (0.86, side * 0.70, 0.0), sub, mats["cyan"], rot=(0.0, 0.0, f_rot), bevel_w=0.0)
        add_box(f"{prefix}_CanCap_{sname}", (0.48, 0.09, 0.16), (0.64, side * 1.06, 0.0), sub, mats["hull_dark"], bevel_w=0.01)

    # Dorsal turret + long heavy nose graser barrel
    add_ian_turret(f"{prefix}_Tur", (-0.52, 0.0, 0.34), 0.36, sub, mats)
    add_cyl(f"{prefix}_NoseGraser", 0.062, 0.048, 0.96, 10, (1.62, 0.0, 0.0), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)
    # Triple aft thrusters
    for ty in (-0.28, 0.0, 0.28):
        add_cyl(f"{prefix}_Eng_{ty:.1f}", 0.12, 0.15, 0.30, 10, (-1.28, ty, 0.0), sub, mats["dark"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.01)
        add_cyl(f"{prefix}_GlowE_{ty:.1f}", 0.09, 0.09, 0.08, 10, (-1.42, ty, 0.0), sub, mats["engine"], rot=(0.0, math.pi * 0.5, 0.0), bevel_w=0.0)


def build_lac(mats):
    """IAN LAC: 3-ship tight Prussian V-formation gunship squadron."""
    root = make_root("IAN_LAC_Root")
    add_single_ian_lac("ILAC_Lead", (1.32, 0.0, 0.18), root, mats)
    add_single_ian_lac("ILAC_Port", (-0.98, -1.86, -0.14), root, mats)
    add_single_ian_lac("ILAC_Stbd", (-0.98, 1.86, -0.14), root, mats)
    return root, 7.6


def render_hull(tier, builder_fn, res_x, res_y, is_square=False):
    tier_dir = os.path.join(OUT_ROOT, tier)
    os.makedirs(tier_dir, exist_ok=True)
    scene, cam = reset_scene()
    mats = create_andermani_materials()
    root, ortho_scale = builder_fn(mats)

    # 1. 3/4 Hero beauty thumbnail (512x288)
    root.rotation_euler = (0.0, 0.0, 0.0)
    cam.data.type = "PERSP"
    cam.data.lens = 42.0
    cam_dist = 0.76 if is_square else 1.0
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

    print(f"WAVE3_RENDERED: {tier} ({res_x}x{res_y} x36)", flush=True)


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
    print("WAVE3_ALL_RENDERS_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
