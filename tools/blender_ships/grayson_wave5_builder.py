"""
Honor of the Fleet — Wave 5: Grayson Space Navy (GSN) 7-Hull 3D Roll-Sprite Builder
Headless Blender Cycles CPU renderer producing 36-frame (10-deg step) longitudinal roll
sequences + 3/4 hero beauty renders for all 7 Grayson Space Navy hull classes:
  1. escort         (Madrigal / David — agile slate-steel hammerhead with full-span ice-cyan strips & antique gold bands)
  2. cruiser        (Austin / James — symmetric double-ended hammerhead, 6-cell missile racks & 7-bell stern bank)
  3. battlecruiser  (Courvosier / Benjamin — 5-turret fast BC with aft armor canisters & outer-tip cyan impeller bands)
  4. waller         (Harrington / Protector — broadside-bristling armored DN/SD with twin cyan hammerhead bands)
  5. podnought      (Harrington SD(P) — 2x10 recessed pod hatches, heavy broadside triple batteries & swept-T hammerheads)
  6. clac           (Tornado / Steadholder — cerulean-navy 4-bay quad-hangar CLAC with 4 corner impeller nacelles)
  7. lac            (Katana Squadron — 3-ship V-formation of swept-delta split-nose heavy GSN LACs)

Grounded directly in assets/ship_sprites/grayson/*.webp (zero brick/subway-tile textures).
Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/grayson_wave5_builder.py
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

OUT_ROOT = "/tmp/grayson_wave5_renders"


# ---------------------------------------------------------------------------
# Scene, Lighting & Grayson Space Navy Material Shaders (ZERO brick/tile)
# ---------------------------------------------------------------------------
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(scene, width, height, samples=24):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.cycles.transparent_max_bounces = 4
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.22

    world = bpy.data.worlds.new("GSNWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.042, 0.052, 0.068, 1.0)
        bg.inputs[1].default_value = 0.58


def setup_lighting():
    def add_area(name, loc, rot_deg, energy, size, color):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = color
        obj = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(obj)
        obj.location = loc
        obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        return obj

    # Crisp cool Yeltsin starlight key + steel-blue fill + bright icy rim
    add_area("KeyLight", (8.0, -7.0, 14.0), (26.0, 22.0, -18.0), 1650.0, 7.5, (0.98, 0.99, 1.0))
    add_area("FillLight", (-7.0, 9.0, 8.0), (-42.0, -24.0, 22.0), 540.0, 10.0, (0.74, 0.86, 0.98))
    add_area("RimLight", (-11.0, -3.0, 6.0), (14.0, -56.0, 8.0), 780.0, 6.5, (0.80, 0.94, 1.0))
    add_area("UnderFill", (2.0, 2.0, -11.0), (168.0, 8.0, 0.0), 360.0, 9.0, (0.72, 0.82, 0.94))


def make_naval_armor_mat(name, base_col, dark_col, metallic=0.68, roughness=0.38, wear_amt=0.18):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness

    tc = nt.nodes.new("ShaderNodeTexCoord")

    # Smooth brushed/streaked naval armor weathering (zero bricks/tiles)
    noise1 = nt.nodes.new("ShaderNodeTexNoise")
    noise1.inputs["Scale"].default_value = 3.8
    noise1.inputs["Detail"].default_value = 5.0
    noise1.inputs["Roughness"].default_value = 0.56

    noise2 = nt.nodes.new("ShaderNodeTexNoise")
    noise2.inputs["Scale"].default_value = 12.0
    noise2.inputs["Detail"].default_value = 4.0
    noise2.inputs["Roughness"].default_value = 0.50

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.34
    ramp.color_ramp.elements[0].color = base_col
    ramp.color_ramp.elements[1].position = 0.72
    ramp.color_ramp.elements[1].color = dark_col

    rough_map = nt.nodes.new("ShaderNodeMapRange")
    rough_map.inputs["From Min"].default_value = 0.25
    rough_map.inputs["From Max"].default_value = 0.75
    rough_map.inputs["To Min"].default_value = max(0.14, roughness - wear_amt * 0.6)
    rough_map.inputs["To Max"].default_value = min(0.80, roughness + wear_amt * 0.7)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.045
    bump.inputs["Distance"].default_value = 0.015

    nt.links.new(tc.outputs["Object"], noise1.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], noise2.inputs["Vector"])
    nt.links.new(noise1.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(noise1.outputs["Fac"], rough_map.inputs["Value"])
    nt.links.new(rough_map.outputs["Result"], bsdf.inputs["Roughness"])
    nt.links.new(noise2.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_emissive_mat(name, color, strength=7.5):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def build_materials():
    return {
        "hull_slate": make_naval_armor_mat(
            "GSN_HullSlate",
            (0.28, 0.34, 0.40, 1.0),
            (0.16, 0.21, 0.26, 1.0),
            metallic=0.68,
            roughness=0.38,
            wear_amt=0.16,
        ),
        "hull_light": make_naval_armor_mat(
            "GSN_HullLight",
            (0.40, 0.46, 0.52, 1.0),
            (0.26, 0.31, 0.37, 1.0),
            metallic=0.64,
            roughness=0.34,
            wear_amt=0.14,
        ),
        "hull_dark": make_naval_armor_mat(
            "GSN_HullDark",
            (0.11, 0.14, 0.18, 1.0),
            (0.06, 0.08, 0.10, 1.0),
            metallic=0.76,
            roughness=0.44,
            wear_amt=0.12,
        ),
        "hull_navy": make_naval_armor_mat(
            "GSN_HullNavy",
            (0.18, 0.27, 0.38, 1.0),
            (0.10, 0.16, 0.24, 1.0),
            metallic=0.66,
            roughness=0.36,
            wear_amt=0.14,
        ),
        "gold": make_naval_armor_mat(
            "GSN_AntiqueGold",
            (0.68, 0.57, 0.33, 1.0),
            (0.46, 0.37, 0.19, 1.0),
            metallic=0.80,
            roughness=0.30,
            wear_amt=0.12,
        ),
        "cerulean": make_naval_armor_mat(
            "GSN_CeruleanStripe",
            (0.16, 0.54, 0.72, 1.0),
            (0.10, 0.36, 0.52, 1.0),
            metallic=0.52,
            roughness=0.32,
            wear_amt=0.10,
        ),
        "bay_dark": make_naval_armor_mat(
            "GSN_BayDark",
            (0.055, 0.072, 0.095, 1.0),
            (0.032, 0.042, 0.056, 1.0),
            metallic=0.50,
            roughness=0.55,
            wear_amt=0.06,
        ),
        "canopy": make_naval_armor_mat(
            "GSN_Canopy",
            (0.06, 0.11, 0.16, 1.0),
            (0.03, 0.06, 0.10, 1.0),
            metallic=0.92,
            roughness=0.10,
            wear_amt=0.02,
        ),
        "impeller_cyan": make_emissive_mat("GSN_ImpellerCyan", (0.40, 0.94, 1.0, 1.0), 7.4),
        "bay_amber": make_emissive_mat("GSN_BayAmber", (1.0, 0.70, 0.26, 1.0), 5.6),
        "engine_glow": make_emissive_mat("GSN_EngineGlow", (0.36, 0.92, 1.0, 1.0), 8.2),
    }


# ---------------------------------------------------------------------------
# Geometry Helpers
# ---------------------------------------------------------------------------
def link_obj(obj, parent):
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def add_box(parent, name, loc, dim, mat, bevel=0.025, rot=(0.0, 0.0, 0.0)):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(dim), verts=bm.verts)
    if bevel > 0.0:
        b = min(bevel, min(dim) * 0.24)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=2, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    assign_mat(obj, mat)
    return link_obj(obj, parent)


def add_tapered_prism(parent, name, x0, x1, y0, y1, z0, z1, mat, bevel=0.03):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [
        bm.verts.new((x0, -y0, -z0)),
        bm.verts.new((x0, y0, -z0)),
        bm.verts.new((x0, y0, z0)),
        bm.verts.new((x0, -y0, z0)),
        bm.verts.new((x1, -y1, -z1)),
        bm.verts.new((x1, y1, -z1)),
        bm.verts.new((x1, y1, z1)),
        bm.verts.new((x1, -y1, z1)),
    ]
    faces = [
        (0, 3, 2, 1),
        (4, 5, 6, 7),
        (0, 1, 5, 4),
        (2, 3, 7, 6),
        (1, 2, 6, 5),
        (3, 0, 4, 7),
    ]
    for f in faces:
        bm.faces.new([verts[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    assign_mat(obj, mat)
    return link_obj(obj, parent)


def add_oct_hull(parent, name, x0, x1, ry0, ry1, rz0, rz1, mat, bevel=0.02):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    c = 0.64
    prof = [
        (-1.0, -c), (-c, -1.0), (c, -1.0), (1.0, -c),
        (1.0, c), (c, 1.0), (-c, 1.0), (-1.0, c),
    ]
    ring0 = [bm.verts.new((x0, py * ry0, pz * rz0)) for py, pz in prof]
    ring1 = [bm.verts.new((x1, py * ry1, pz * rz1)) for py, pz in prof]
    bm.faces.new(list(reversed(ring0)))
    bm.faces.new(ring1)
    for i in range(8):
        j = (i + 1) % 8
        bm.faces.new((ring0[i], ring0[j], ring1[j], ring1[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    assign_mat(obj, mat)
    return link_obj(obj, parent)


def add_cylinder(parent, name, loc, radius, depth, mat, rot=(0.0, 0.0, 0.0), segs=24):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=radius,
        depth=depth,
    )
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    assign_mat(obj, mat)
    return link_obj(obj, parent)


def add_turret(parent, name, loc, scale, mats, barrels=2, flip_z=False, yaw=0.0):
    sign = -1.0 if flip_z else 1.0
    g = bpy.data.objects.new(name, None)
    g.location = loc
    g.rotation_euler = (0.0, 0.0, yaw)
    link_obj(g, parent)
    add_cylinder(g, f"{name}_base", (0.0, 0.0, 0.0), 0.14 * scale, 0.08 * scale, mats["hull_dark"], segs=12)
    add_box(
        g,
        f"{name}_head",
        (-0.02 * scale, 0.0, sign * 0.06 * scale),
        (0.24 * scale, 0.20 * scale, 0.10 * scale),
        mats["hull_light"],
        bevel=0.015 * scale,
    )
    offsets = [-0.045 * scale, 0.045 * scale] if barrels == 2 else [-0.055 * scale, 0.0, 0.055 * scale]
    for idx, oy in enumerate(offsets):
        add_cylinder(
            g,
            f"{name}_b{idx}",
            (0.20 * scale, oy, sign * 0.06 * scale),
            0.018 * scale,
            0.28 * scale,
            mats["hull_dark"],
            rot=(0.0, math.pi / 2.0, 0.0),
            segs=8,
        )


def add_thruster_bell(parent, name, loc, radius, length, mats):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=16,
        radius1=radius * 1.15,
        radius2=radius * 0.72,
        depth=length,
    )
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = (0.0, math.pi / 2.0, 0.0)
    assign_mat(obj, mats["hull_dark"])
    link_obj(obj, parent)
    add_cylinder(
        parent,
        f"{name}_glow",
        (loc[0] - length * 0.44, loc[1], loc[2]),
        radius * 0.76,
        length * 0.22,
        mats["engine_glow"],
        rot=(0.0, math.pi / 2.0, 0.0),
        segs=14,
    )


def add_sym_box(parent, name, x, y, z, dim, mat, bevel=0.02):
    add_box(parent, f"{name}_P", (x, y, z), dim, mat, bevel=bevel)
    add_box(parent, f"{name}_S", (x, -y, z), dim, mat, bevel=bevel)


# ---------------------------------------------------------------------------
# 1. GSN ESCORT (Madrigal / David)
# ---------------------------------------------------------------------------
def build_escort(root, mats):
    # Sleek slate-steel spine, bulbous mid-aft armored citadel, twin full-span cyan hammerheads
    add_oct_hull(root, "SpineCore", -2.80, 3.05, 0.36, 0.32, 0.32, 0.28, mats["hull_slate"], bevel=0.025)
    add_box(root, "SpineDorsal", (0.15, 0.0, 0.28), (5.20, 0.42, 0.16), mats["hull_light"], bevel=0.02)
    add_box(root, "SpineVentral", (0.10, 0.0, -0.28), (5.00, 0.40, 0.16), mats["hull_dark"], bevel=0.02)

    # Bulbous mid-aft armored citadel & command tower
    add_tapered_prism(root, "CitadelAft", -1.45, -0.80, 0.42, 0.68, 0.36, 0.44, mats["hull_slate"], bevel=0.03)
    add_box(root, "CitadelMid", (-0.52, 0.0, 0.0), (0.62, 1.36, 0.86), mats["hull_slate"], bevel=0.03)
    add_tapered_prism(root, "CitadelFwd", -0.22, 0.35, 0.68, 0.50, 0.44, 0.38, mats["hull_slate"], bevel=0.03)
    add_box(root, "BridgeTower", (-0.65, 0.0, 0.42), (0.76, 0.48, 0.24), mats["hull_light"], bevel=0.025)
    add_box(root, "BridgeGold", (-0.36, 0.0, 0.48), (0.20, 0.24, 0.16), mats["gold"], bevel=0.01)

    # Mid-forward lateral 3-cell armored missile canisters
    for sy in (-1.0, 1.0):
        for ci in range(3):
            cx = 0.22 + ci * 0.34
            add_box(root, f"Canister_{sy}_{ci}", (cx, sy * 0.48, 0.0), (0.28, 0.28, 0.52), mats["hull_light"], bevel=0.015)

    # Wide swept-trapezoid Forward Hammerhead + full-span ice-cyan strip & twin antique gold bands
    add_tapered_prism(root, "FwdHH", 2.02, 2.86, 1.30, 0.92, 0.30, 0.24, mats["hull_slate"], bevel=0.03)
    add_box(root, "FwdProwCap", (2.82, 0.0, 0.0), (0.62, 0.52, 0.46), mats["hull_light"], bevel=0.02)
    add_box(root, "FwdCyanStrip", (2.42, 0.0, 0.0), (0.09, 2.38, 0.62), mats["impeller_cyan"], bevel=0.005)
    add_box(root, "FwdGoldA", (2.28, 0.0, 0.0), (0.07, 2.36, 0.60), mats["gold"], bevel=0.005)
    add_box(root, "FwdGoldB", (2.56, 0.0, 0.0), (0.07, 2.26, 0.58), mats["gold"], bevel=0.005)
    add_box(root, "ProwGoldBand", (2.94, 0.0, 0.0), (0.14, 0.54, 0.48), mats["gold"], bevel=0.008)

    # Aft Hammerhead + full-span ice-cyan strip & twin antique gold bands
    add_tapered_prism(root, "AftHH", -2.74, -1.96, 1.00, 1.16, 0.30, 0.32, mats["hull_slate"], bevel=0.03)
    add_box(root, "AftCyanStrip", (-2.34, 0.0, 0.0), (0.09, 2.24, 0.64), mats["impeller_cyan"], bevel=0.005)
    add_box(root, "AftGoldA", (-2.20, 0.0, 0.0), (0.07, 2.24, 0.62), mats["gold"], bevel=0.005)
    add_box(root, "AftGoldB", (-2.48, 0.0, 0.0), (0.07, 2.18, 0.62), mats["gold"], bevel=0.005)

    # Hull antique-gold structural trim rings
    for gx, gy, gz in [(-1.85, 0.72, 0.66), (-0.82, 1.38, 0.88), (-0.28, 1.36, 0.86), (1.16, 0.94, 0.66), (2.02, 0.78, 0.60)]:
        add_box(root, f"HullGold_{gx}", (gx, 0.0, 0.0), (0.11, gy, gz), mats["gold"], bevel=0.006)

    # Dorsal, ventral & flanking turrets
    add_turret(root, "TurD1", (-1.45, 0.0, 0.37), 0.90, mats, barrels=2)
    add_turret(root, "TurD2", (1.62, 0.0, 0.36), 0.95, mats, barrels=2)
    add_turret(root, "TurV1", (0.55, 0.0, -0.37), 0.90, mats, barrels=2, flip_z=True)
    for sy in (-1.0, 1.0):
        add_turret(root, f"SideTur_{sy}", (-0.52, sy * 0.74, 0.0), 0.72, mats, barrels=2, yaw=sy * math.pi * 0.5)

    # Twin heavy stern thruster bells
    for sy in (-1.0, 1.0):
        add_thruster_bell(root, f"Thr_{sy}", (-3.02, sy * 0.28, 0.0), 0.21, 0.42, mats)


# ---------------------------------------------------------------------------
# 2. GSN CRUISER (Austin / James)
# ---------------------------------------------------------------------------
def build_cruiser(root, mats):
    # Symmetric double-ended hammerhead with ribbed neck joints, 6-cell missile racks & 7-bell stern row
    add_oct_hull(root, "SpineCore", -2.90, 2.95, 0.44, 0.42, 0.38, 0.36, mats["hull_slate"], bevel=0.03)
    add_box(root, "MidArmorHull", (0.0, 0.0, 0.0), (2.72, 1.18, 0.76), mats["hull_slate"], bevel=0.035)
    add_tapered_prism(root, "MidTaperAft", -1.68, -1.32, 0.44, 0.59, 0.38, 0.38, mats["hull_slate"], bevel=0.025)
    add_tapered_prism(root, "MidTaperFwd", 1.32, 1.68, 0.59, 0.44, 0.38, 0.38, mats["hull_slate"], bevel=0.025)
    add_box(root, "SpineDorsal", (0.0, 0.0, 0.36), (5.45, 0.54, 0.20), mats["hull_light"], bevel=0.025)
    add_box(root, "SpineVentral", (0.0, 0.0, -0.36), (5.20, 0.54, 0.20), mats["hull_dark"], bevel=0.025)

    # Ribbed dark mechanical neck joints fore & aft
    for nx in (-1.85, 1.85):
        add_box(root, f"NeckCore_{nx}", (nx, 0.0, 0.0), (0.48, 0.94, 0.56), mats["hull_dark"], bevel=0.015)
        for ri in range(4):
            rx = nx - 0.18 + ri * 0.12
            add_box(root, f"NeckRib_{nx}_{ri}", (rx, 0.0, 0.0), (0.05, 1.00, 0.62), mats["hull_light"], bevel=0.008)

    # Wide symmetric Forward & Aft Hammerheads with glowing ice-cyan strips & gold trim
    add_tapered_prism(root, "FwdHH", 2.02, 3.00, 1.48, 1.04, 0.34, 0.28, mats["hull_slate"], bevel=0.03)
    add_tapered_prism(root, "AftHH", -3.00, -2.02, 1.04, 1.48, 0.34, 0.32, mats["hull_slate"], bevel=0.03)
    for cx in (-2.50, 2.50):
        add_box(root, f"HHCyan_{cx}", (cx, 0.0, 0.0), (0.09, 2.74, 0.68), mats["impeller_cyan"], bevel=0.005)
        add_box(root, f"HHGoldA_{cx}", (cx - 0.14, 0.0, 0.0), (0.06, 2.70, 0.66), mats["gold"], bevel=0.005)
        add_box(root, f"HHGoldB_{cx}", (cx + 0.14, 0.0, 0.0), (0.06, 2.60, 0.64), mats["gold"], bevel=0.005)
        for sy in (-1.0, 1.0):
            add_box(root, f"HHTipGold_{cx}_{sy}", (cx, sy * 1.18, 0.0), (0.58, 0.08, 0.64), mats["gold"], bevel=0.005)

    # Antique-gold transverse hull bands
    for gx, gy in [(-1.20, 1.22), (1.20, 1.22), (-2.04, 0.72), (2.04, 0.72)]:
        add_box(root, f"HullGold_{gx}", (gx, 0.0, 0.0), (0.10, gy, 0.80), mats["gold"], bevel=0.006)

    # Twin 6-cell missile launcher racks dorsal, lateral & ventral
    for sy in (-1.0, 1.0):
        for mi in range(6):
            mx = -0.82 + mi * 0.33
            add_box(root, f"MslD_{sy}_{mi}", (mx, sy * 0.44, 0.40), (0.24, 0.22, 0.10), mats["hull_light"], bevel=0.01)
            add_box(root, f"MslS_{sy}_{mi}", (mx, sy * 0.61, 0.0), (0.24, 0.10, 0.34), mats["hull_dark"], bevel=0.01)
            add_box(root, f"MslV_{sy}_{mi}", (mx, sy * 0.44, -0.40), (0.24, 0.22, 0.10), mats["hull_light"], bevel=0.01)

    # 4 centerline dorsal twin-barrel turrets + 2 ventral turrets
    for tx in (-2.24, -0.68, 0.68, 2.24):
        add_turret(root, f"TurD_{tx}", (tx, 0.0, 0.47), 1.00, mats, barrels=2)
    for tx in (-0.65, 0.65):
        add_turret(root, f"TurV_{tx}", (tx, 0.0, -0.47), 0.95, mats, barrels=2, flip_z=True)

    # Signature 7-bell stern thruster row spanning the aft hammerhead
    for y_off, rad in [(-1.02, 0.14), (-0.70, 0.15), (-0.36, 0.16), (0.0, 0.14), (0.36, 0.16), (0.70, 0.15), (1.02, 0.14)]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.14, y_off, 0.0), rad, 0.36, mats)


# ---------------------------------------------------------------------------
# 3. GSN BATTLECRUISER (Courvosier / Benjamin)
# ---------------------------------------------------------------------------
def build_battlecruiser(root, mats):
    # Long 5-turret armored BC with aft armor wing canisters, mid-fwd missile banks & outer-tip cyan bands
    add_oct_hull(root, "SpineCore", -3.00, 3.25, 0.46, 0.40, 0.40, 0.36, mats["hull_slate"], bevel=0.03)
    add_box(root, "SpineDorsal", (0.10, 0.0, 0.36), (5.60, 0.56, 0.22), mats["hull_light"], bevel=0.025)
    add_box(root, "SpineVentral", (0.05, 0.0, -0.36), (5.40, 0.54, 0.22), mats["hull_dark"], bevel=0.025)

    # Bulbous aft armored citadel with 3-pack armored canisters on each flank
    add_tapered_prism(root, "AftBulgeBack", -1.62, -1.22, 0.48, 0.78, 0.40, 0.46, mats["hull_slate"], bevel=0.03)
    add_box(root, "AftBulgeMid", (-0.82, 0.0, 0.0), (0.86, 1.56, 0.88), mats["hull_slate"], bevel=0.03)
    add_tapered_prism(root, "AftBulgeFwd", -0.40, 0.0, 0.78, 0.54, 0.46, 0.40, mats["hull_slate"], bevel=0.03)
    add_box(root, "BridgeCitadel", (-0.98, 0.0, 0.46), (0.82, 0.62, 0.24), mats["hull_light"], bevel=0.025)
    for sy in (-1.0, 1.0):
        for ci in range(3):
            cx = -1.10 + ci * 0.28
            add_box(root, f"AftCan_{sy}_{ci}", (cx, sy * 0.84, 0.0), (0.22, 0.24, 0.62), mats["hull_light"], bevel=0.015)

    # Mid-forward 5-cell missile banks
    add_box(root, "MidFwdCore", (0.58, 0.0, 0.0), (1.35, 1.18, 0.76), mats["hull_slate"], bevel=0.03)
    for sy in (-1.0, 1.0):
        for mi in range(5):
            mx = 0.08 + mi * 0.24
            add_box(root, f"MslD_{sy}_{mi}", (mx, sy * 0.42, 0.40), (0.18, 0.20, 0.10), mats["hull_light"], bevel=0.01)
            add_box(root, f"MslV_{sy}_{mi}", (mx, sy * 0.42, -0.40), (0.18, 0.20, 0.10), mats["hull_light"], bevel=0.01)

    # Wide swept Forward & Aft Hammerheads with outer-tip glowing ice-cyan impeller bands & gold collars
    add_tapered_prism(root, "FwdHH", 2.10, 3.05, 1.56, 1.08, 0.34, 0.28, mats["hull_slate"], bevel=0.03)
    add_box(root, "FwdProw", (3.00, 0.0, 0.0), (0.72, 0.74, 0.54), mats["hull_light"], bevel=0.025)
    add_tapered_prism(root, "AftHH", -3.02, -2.02, 1.10, 1.50, 0.34, 0.34, mats["hull_slate"], bevel=0.03)
    for cx, span in [(-2.54, 1.24), (2.56, 1.26)]:
        for sy in (-1.0, 1.0):
            # Outer-tip horizontal glowing cyan band + gold collar
            add_box(root, f"TipCyan_{cx}_{sy}", (cx, sy * span, 0.0), (0.82, 0.12, 0.66), mats["impeller_cyan"], bevel=0.008)
            add_box(root, f"TipGold_{cx}_{sy}", (cx, sy * (span - 0.16), 0.0), (0.84, 0.08, 0.64), mats["gold"], bevel=0.006)
            add_box(root, f"TipCap_{cx}_{sy}", (cx, sy * (span + 0.14), 0.0), (0.66, 0.18, 0.58), mats["hull_dark"], bevel=0.015)

    # Antique-gold transverse hull accents
    for gx, gy in [(-2.45, 0.88), (-0.08, 1.20), (1.02, 1.18), (2.28, 0.82)]:
        add_box(root, f"HullGold_{gx}", (gx, 0.0, 0.0), (0.11, gy, 0.82), mats["gold"], bevel=0.006)

    # 5 centerline dorsal twin-barrel turrets + 2 ventral turrets
    for tx, tz in [(-1.62, 0.46), (-0.98, 0.58), (-0.18, 0.47), (1.72, 0.46), (2.58, 0.44)]:
        add_turret(root, f"TurD_{tx}", (tx, 0.0, tz), 1.02, mats, barrels=2)
    for tx in (-0.62, 1.12):
        add_turret(root, f"TurV_{tx}", (tx, 0.0, -0.47), 1.00, mats, barrels=2, flip_z=True)

    # 3 heavy armored stern thruster pods
    for y_off, rad in [(-0.56, 0.24), (0.0, 0.26), (0.56, 0.24)]:
        add_box(root, f"SternPod_{y_off}", (-2.68, y_off, 0.0), (0.98, 0.44, 0.54), mats["hull_light"], bevel=0.025)
        add_thruster_bell(root, f"Thr_{y_off}", (-3.26, y_off, 0.0), rad, 0.40, mats)


# ---------------------------------------------------------------------------
# 4. GSN WALLER (Harrington / Protector)
# ---------------------------------------------------------------------------
def build_waller(root, mats):
    # Broadside-bristling armored DN/SD with twin cyan hammerhead bands & heavy flank turrets
    add_oct_hull(root, "WallerCore", -2.90, 3.05, 0.62, 0.56, 0.52, 0.48, mats["hull_slate"], bevel=0.035)
    add_tapered_prism(root, "MidAft", -1.65, -1.15, 0.62, 0.96, 0.52, 0.56, mats["hull_slate"], bevel=0.03)
    add_box(root, "MidMain", (-0.10, 0.0, 0.0), (2.15, 1.92, 1.08), mats["hull_slate"], bevel=0.04)
    add_tapered_prism(root, "MidFwd", 0.95, 1.50, 0.96, 0.60, 0.56, 0.50, mats["hull_slate"], bevel=0.03)

    # Raised armored centerline dorsal & ventral spine with gold cross-bands
    add_box(root, "DorsalSpine", (-0.05, 0.0, 0.52), (5.05, 0.64, 0.26), mats["hull_light"], bevel=0.03)
    add_box(root, "VentralKeel", (-0.05, 0.0, -0.52), (4.80, 0.64, 0.26), mats["hull_dark"], bevel=0.03)
    for gx, gy in [(-1.72, 1.24), (-0.12, 1.94), (1.58, 1.24)]:
        add_box(root, f"SpineGold_{gx}", (gx, 0.0, 0.0), (0.14, gy, 1.12), mats["gold"], bevel=0.008)

    # Huge Forward Hammerhead + compact Aft Hammerhead with glowing horizontal cyan bands & gold collars
    add_tapered_prism(root, "FwdHH", 2.02, 3.10, 1.68, 1.18, 0.42, 0.34, mats["hull_slate"], bevel=0.035)
    add_box(root, "FwdProw", (3.08, 0.0, 0.0), (0.48, 0.84, 0.58), mats["hull_light"], bevel=0.025)
    add_tapered_prism(root, "AftHH", -3.05, -2.02, 1.08, 1.38, 0.42, 0.42, mats["hull_slate"], bevel=0.035)

    for cx, span, w in [(-2.54, 1.06, 0.84), (2.56, 1.26, 0.96)]:
        for sy in (-1.0, 1.0):
            add_box(root, f"HHCyan_{cx}_{sy}", (cx, sy * span, 0.0), (w, 0.12, 0.82), mats["impeller_cyan"], bevel=0.008)
            add_box(root, f"HHGold1_{cx}_{sy}", (cx, sy * (span - 0.16), 0.0), (w + 0.04, 0.08, 0.80), mats["gold"], bevel=0.006)
            add_box(root, f"HHGold2_{cx}_{sy}", (cx, sy * (span + 0.16), 0.0), (w * 0.88, 0.08, 0.78), mats["gold"], bevel=0.006)

    # Heavy broadside twin-turrets (port & starboard) + dorsal secondary battery rows
    for sy in (-1.0, 1.0):
        for bx in (-0.42, 0.24):
            add_turret(root, f"BroadTurD_{sy}_{bx}", (bx, sy * 0.88, 0.46), 1.12, mats, barrels=2, yaw=sy * math.pi * 0.5)
            add_turret(root, f"BroadTurV_{sy}_{bx}", (bx, sy * 0.88, -0.46), 1.05, mats, barrels=2, flip_z=True, yaw=sy * math.pi * 0.5)
        for bi in range(4):
            sx = -0.88 + bi * 0.52
            add_box(root, f"SecCasemate_{sy}_{bi}", (sx, sy * 0.54, 0.54), (0.24, 0.22, 0.14), mats["hull_light"], bevel=0.012)
        add_box(root, f"BroadRack_{sy}", (-0.10, sy * 0.98, 0.0), (1.76, 0.14, 0.56), mats["hull_dark"], bevel=0.015)

    # Fore & Aft heavy centerline turrets
    add_turret(root, "TurFore", (1.28, 0.0, 0.64), 1.18, mats, barrels=2)
    add_turret(root, "TurAft", (-1.42, 0.0, 0.64), 1.18, mats, barrels=2)
    add_turret(root, "TurVent", (0.0, 0.0, -0.64), 1.15, mats, barrels=2, flip_z=True)

    # 5-bell stern thruster bank
    for y_off, rad in [(-0.76, 0.20), (-0.40, 0.24), (0.0, 0.18), (0.40, 0.24), (0.76, 0.20)]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.22, y_off, 0.0), rad, 0.40, mats)


# ---------------------------------------------------------------------------
# 5. GSN PODNOUGHT (Harrington SD(P) / Protectorate)
# ---------------------------------------------------------------------------
def build_podnought(root, mats):
    # Broad armored hull with 2x10 recessed dorsal & ventral missile pod hatches + heavy triple broadsides
    add_oct_hull(root, "PodCore", -2.95, 3.05, 0.56, 0.52, 0.48, 0.44, mats["hull_slate"], bevel=0.035)
    add_tapered_prism(root, "PodAft", -1.78, -1.28, 0.56, 0.98, 0.48, 0.54, mats["hull_slate"], bevel=0.03)
    add_box(root, "PodMidHull", (0.0, 0.0, 0.0), (2.60, 1.98, 1.04), mats["hull_slate"], bevel=0.04)
    add_tapered_prism(root, "PodFwd", 1.28, 1.78, 0.98, 0.54, 0.54, 0.46, mats["hull_slate"], bevel=0.03)

    # Raised armored centerline spine + gold structural cross-bands
    add_box(root, "CenterSpineD", (0.0, 0.0, 0.52), (5.50, 0.42, 0.22), mats["hull_light"], bevel=0.025)
    add_box(root, "CenterSpineV", (0.0, 0.0, -0.52), (5.20, 0.42, 0.22), mats["hull_dark"], bevel=0.025)
    for gx, gy in [(-1.26, 2.00), (1.26, 2.00), (-0.06, 2.02)]:
        add_box(root, f"CrossGold_{gx}", (gx, 0.0, 0.0), (0.14, gy, 1.08), mats["gold"], bevel=0.008)

    # Wide swept-T Forward Hammerhead + compact Aft Hammerhead with full-span ice-cyan impeller strips
    add_tapered_prism(root, "FwdHH", 2.08, 3.12, 1.68, 1.12, 0.38, 0.30, mats["hull_slate"], bevel=0.035)
    add_box(root, "FwdProw", (3.12, 0.0, 0.0), (0.44, 0.64, 0.48), mats["hull_light"], bevel=0.02)
    add_tapered_prism(root, "AftHH", -3.12, -2.14, 1.08, 1.38, 0.38, 0.38, mats["hull_slate"], bevel=0.035)

    for cx, span in [(-2.68, 2.52), (2.56, 3.04)]:
        add_box(root, f"HHCyan_{cx}", (cx, 0.0, 0.0), (0.09, span, 0.78), mats["impeller_cyan"], bevel=0.005)
        for sy in (-1.0, 1.0):
            add_box(root, f"HHGoldA_{cx}_{sy}", (cx, sy * (span * 0.34), 0.0), (0.64, 0.07, 0.74), mats["gold"], bevel=0.005)
            add_box(root, f"HHGoldB_{cx}_{sy}", (cx, sy * (span * 0.41), 0.0), (0.58, 0.07, 0.72), mats["gold"], bevel=0.005)
            add_box(root, f"HHTipCap_{cx}_{sy}", (cx, sy * (span * 0.50), 0.0), (0.74, 0.22, 0.66), mats["hull_dark"], bevel=0.02)

    # Signature 2x8 recessed missile pod hatches flanking the spine (dorsal & ventral)
    for sy in (-1.0, 1.0):
        add_box(root, f"PodTroughD_{sy}", (0.0, sy * 0.56, 0.48), (2.36, 0.58, 0.14), mats["bay_dark"], bevel=0.01)
        add_box(root, f"PodTroughV_{sy}", (0.0, sy * 0.56, -0.48), (2.36, 0.58, 0.14), mats["bay_dark"], bevel=0.01)
        for pi in range(8):
            px = -1.04 + pi * 0.295
            if abs(px + 0.06) < 0.12:
                continue
            add_box(root, f"PodHatchD_{sy}_{pi}", (px, sy * 0.56, 0.55), (0.20, 0.42, 0.08), mats["hull_light"], bevel=0.01)
            add_box(root, f"PodHatchV_{sy}_{pi}", (px, sy * 0.56, -0.55), (0.20, 0.42, 0.08), mats["hull_light"], bevel=0.01)
        # Heavy triple-barrel broadside graser batteries aft-midship
        for bx in (-0.82, -0.42):
            add_turret(root, f"GraserBat_{sy}_{bx}", (bx, sy * 0.98, 0.44), 1.10, mats, barrels=3, yaw=sy * math.pi * 0.5)
            add_turret(root, f"GraserBatV_{sy}_{bx}", (bx, sy * 0.98, -0.44), 1.05, mats, barrels=3, flip_z=True, yaw=sy * math.pi * 0.5)

    # Centerline fore & aft turrets
    add_turret(root, "TurFore", (1.68, 0.0, 0.56), 1.05, mats, barrels=2)
    add_turret(root, "TurAft", (-1.68, 0.0, 0.56), 1.05, mats, barrels=2)

    # 6-bell stern thruster bank
    for y_off, rad in [(-0.82, 0.15), (-0.50, 0.17), (-0.18, 0.18), (0.18, 0.18), (0.50, 0.17), (0.82, 0.15)]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.26, y_off, 0.0), rad, 0.38, mats)


# ---------------------------------------------------------------------------
# 6. GSN LAC CARRIER (Tornado / Steadholder — 4-Bay Quad-Hangar CLAC)
# ---------------------------------------------------------------------------
def build_clac(root, mats):
    # Deep cerulean-navy steel hull with 4 recessed quad hangar bays + 4 corner impeller nacelles
    add_oct_hull(root, "ClacCore", -2.95, 3.05, 0.58, 0.52, 0.46, 0.42, mats["hull_navy"], bevel=0.03)
    add_tapered_prism(root, "MidAft", -1.72, -1.26, 0.58, 1.02, 0.46, 0.50, mats["hull_navy"], bevel=0.03)
    add_box(root, "MidHangarHull", (0.0, 0.0, 0.0), (2.68, 2.04, 0.96), mats["hull_navy"], bevel=0.04)
    add_tapered_prism(root, "MidFwd", 1.26, 1.72, 1.02, 0.54, 0.50, 0.44, mats["hull_navy"], bevel=0.03)

    # Centerline raised spine with cerulean stripe & gold chevrons
    add_box(root, "CenterSpineD", (0.0, 0.0, 0.48), (5.50, 0.40, 0.18), mats["hull_light"], bevel=0.02)
    add_box(root, "CenterSpineV", (0.0, 0.0, -0.48), (5.20, 0.40, 0.18), mats["hull_dark"], bevel=0.02)
    add_box(root, "CeruleanCenter", (0.0, 0.0, 0.56), (3.40, 0.14, 0.05), mats["cerulean"], bevel=0.005)
    for gx in (-1.05, 1.05, 2.65):
        add_box(root, f"GoldChev_{gx}", (gx, 0.0, 0.57), (0.14, 0.32, 0.05), mats["gold"], bevel=0.005)

    # Signature 4 recessed quad hangar bays (2 port, 2 starboard — dorsal & ventral!)
    for bx in (-0.66, 0.68):
        for sy in (-1.0, 1.0):
            by = sy * 0.56
            # Dark recessed bay interior + armored rim
            add_box(root, f"BayRimD_{bx}_{sy}", (bx, by, 0.47), (0.98, 0.62, 0.12), mats["hull_light"], bevel=0.02)
            add_box(root, f"BayWellD_{bx}_{sy}", (bx, by, 0.50), (0.84, 0.48, 0.10), mats["bay_dark"], bevel=0.01)
            add_box(root, f"BayRimV_{bx}_{sy}", (bx, by, -0.47), (0.98, 0.62, 0.12), mats["hull_light"], bevel=0.02)
            add_box(root, f"BayWellV_{bx}_{sy}", (bx, by, -0.50), (0.84, 0.48, 0.10), mats["bay_dark"], bevel=0.01)
            # Crisp cyan & warm amber hangar deck corner worklights!
            for lx in (-0.30, 0.30):
                add_box(root, f"BayCyanD_{bx}_{sy}_{lx}", (bx + lx, by - sy * 0.18, 0.55), (0.08, 0.06, 0.03), mats["impeller_cyan"], bevel=0.004)
                add_box(root, f"BayAmbD_{bx}_{sy}_{lx}", (bx + lx, by + sy * 0.18, 0.55), (0.08, 0.06, 0.03), mats["bay_amber"], bevel=0.004)
                add_box(root, f"BayCyanV_{bx}_{sy}_{lx}", (bx + lx, by - sy * 0.18, -0.55), (0.08, 0.06, 0.03), mats["impeller_cyan"], bevel=0.004)
                add_box(root, f"BayAmbV_{bx}_{sy}_{lx}", (bx + lx, by + sy * 0.18, -0.55), (0.08, 0.06, 0.03), mats["bay_amber"], bevel=0.004)

    # Transverse mid-hull bridge & twin circular dorsal sensor/turret domes between the bays
    add_box(root, "MidBridgeBar", (0.0, 0.0, 0.46), (0.28, 2.06, 0.18), mats["hull_light"], bevel=0.02)
    for sy in (-1.0, 1.0):
        add_cylinder(root, f"BayDome_{sy}", (0.0, sy * 0.56, 0.54), 0.20, 0.14, mats["hull_light"], segs=18)

    # Fore & Aft Hammerheads with 4 thick corner cylindrical/podded impeller nacelles + cyan vents
    add_tapered_prism(root, "FwdHH", 2.02, 2.98, 1.38, 1.02, 0.34, 0.28, mats["hull_navy"], bevel=0.03)
    add_tapered_prism(root, "AftHH", -2.98, -2.02, 1.02, 1.38, 0.34, 0.34, mats["hull_navy"], bevel=0.03)
    for cx in (-2.50, 2.50):
        for sy in (-1.0, 1.0):
            ny = sy * 1.18
            # Thick armored corner impeller pod
            add_box(root, f"NacBody_{cx}_{sy}", (cx, ny, 0.0), (0.82, 0.42, 0.62), mats["hull_slate"], bevel=0.04)
            add_box(root, f"NacCapA_{cx}_{sy}", (cx - 0.38, ny, 0.0), (0.14, 0.38, 0.56), mats["hull_dark"], bevel=0.02)
            add_box(root, f"NacCapB_{cx}_{sy}", (cx + 0.38, ny, 0.0), (0.14, 0.38, 0.56), mats["hull_dark"], bevel=0.02)
            # Glowing ice-cyan emitter channel along inner face of nacelle
            add_box(root, f"NacCyan_{cx}_{sy}", (cx, ny - sy * 0.14, 0.0), (0.58, 0.09, 0.66), mats["impeller_cyan"], bevel=0.006)
            # Cerulean + gold accent stripe on hammerhead arm
            add_box(root, f"HHCer_{cx}_{sy}", (cx + (0.18 if cx > 0 else -0.18), sy * 0.72, 0.0), (0.10, 0.68, 0.66), mats["cerulean"], bevel=0.006)
            add_box(root, f"HHGold_{cx}_{sy}", (cx, sy * 0.72, 0.0), (0.07, 0.66, 0.64), mats["gold"], bevel=0.005)

    # Fore & aft command turrets
    add_turret(root, "TurFore", (1.68, 0.0, 0.54), 1.00, mats, barrels=2)
    add_turret(root, "TurAft", (-1.68, 0.0, 0.54), 1.00, mats, barrels=2)

    # 3 heavy stern thrusters
    for y_off, rad in [(-0.56, 0.22), (0.0, 0.24), (0.56, 0.22)]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.14, y_off, 0.0), rad, 0.38, mats)


# ---------------------------------------------------------------------------
# 7. GSN LAC SQUADRON (Katana 3-Ship Swept-Delta Heavy LAC Wing)
# ---------------------------------------------------------------------------
def build_single_katana(parent, name, offset, scale, mats):
    g = bpy.data.objects.new(name, None)
    g.location = offset
    g.scale = (scale, scale, scale)
    link_obj(g, parent)

    # Iconic Katana swept-delta diamond heavy fuselage with split-prong nose & central graser
    add_oct_hull(g, f"{name}_Core", -0.88, 0.78, 0.44, 0.32, 0.26, 0.18, mats["hull_navy"], bevel=0.02)
    # Split-prong forward nose + central heavy graser cannon
    for sy in (-1.0, 1.0):
        add_tapered_prism(g, f"{name}_Prong_{sy}", 0.52, 1.38, 0.24, 0.08, 0.14, 0.06, mats["hull_slate"], bevel=0.015)
        bpy.data.objects[f"{name}_Prong_{sy}"].location.y = sy * 0.22
        # Wide swept-delta diamond wings
        add_tapered_prism(g, f"{name}_Wing_{sy}", -0.58, 0.52, 0.96, 0.32, 0.10, 0.07, mats["hull_navy"], bevel=0.015)
        bpy.data.objects[f"{name}_Wing_{sy}"].location.y = sy * 0.58
        # Cerulean leading-edge wing stripe
        add_box(g, f"{name}_Cer_{sy}", (0.12, sy * 0.54, 0.0), (0.76, 0.06, 0.22), mats["cerulean"], bevel=0.005, rot=(0.0, 0.0, -sy * 0.52))
        # Gold nose chevron accent
        add_box(g, f"{name}_Gold_{sy}", (0.78, sy * 0.24, 0.0), (0.32, 0.05, 0.18), mats["gold"], bevel=0.004, rot=(0.0, 0.0, -sy * 0.38))
        # Wing-root twin laser cannon pods
        add_box(g, f"{name}_GunPod_{sy}", (0.20, sy * 0.52, 0.14), (0.46, 0.12, 0.10), mats["hull_dark"], bevel=0.01)
        # Aft flanking thruster shoulders
        add_box(g, f"{name}_AftPod_{sy}", (-0.72, sy * 0.42, 0.0), (0.58, 0.24, 0.24), mats["hull_slate"], bevel=0.02)
        add_box(g, f"{name}_AftCer_{sy}", (-0.78, sy * 0.42, 0.0), (0.09, 0.26, 0.26), mats["cerulean"], bevel=0.005)

    # Central heavy chin/nose graser barrel
    add_cylinder(g, f"{name}_NoseGraser", (0.98, 0.0, 0.0), 0.055, 0.56, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=10)
    # Sleek dorsal spine canopy ridge
    add_tapered_prism(g, f"{name}_Canopy", -0.32, 0.58, 0.20, 0.10, 0.14, 0.08, mats["canopy"], bevel=0.015)
    bpy.data.objects[f"{name}_Canopy"].location.z = 0.22
    # Single large glowing ice-cyan annular stern thruster
    add_thruster_bell(g, f"{name}_MainThr", (-1.04, 0.0, 0.0), 0.23, 0.34, mats)


def build_lac(root, mats):
    # Tight 3-ship V-formation of Grayson Katana swept-delta heavy LACs
    build_single_katana(root, "Katana_Lead", (0.64, 0.0, 0.0), 0.80, mats)
    build_single_katana(root, "Katana_Port", (-0.60, 1.16, 0.08), 0.76, mats)
    build_single_katana(root, "Katana_Stbd", (-0.60, -1.16, -0.08), 0.76, mats)


# ---------------------------------------------------------------------------
# Camera Framing & Rendering
# ---------------------------------------------------------------------------
def render_tier(tier_name, builder_fn, frame_size, ortho_scale):
    clear_scene()
    scene = bpy.context.scene
    setup_lighting()
    mats = build_materials()

    root = bpy.data.objects.new(f"GSN_{tier_name}", None)
    bpy.context.collection.objects.link(root)
    builder_fn(root, mats)

    out_dir = os.path.join(OUT_ROOT, tier_name)
    os.makedirs(out_dir, exist_ok=True)

    # 1. Hero 3/4 beauty render
    setup_render(scene, 512, 320, samples=28)
    cam_data = bpy.data.cameras.new("HeroCam")
    cam_data.lens = 42.0
    cam_obj = bpy.data.objects.new("HeroCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    dist = ortho_scale * 1.18
    cam_obj.location = (dist * 0.54, -dist * 0.74, dist * 0.56)
    direction = Vector((0.0, 0.0, 0.0)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    root.rotation_euler = (0.0, 0.0, 0.0)
    scene.render.filepath = os.path.join(out_dir, "hero.png")
    bpy.ops.render.render(write_still=True)

    # 2. 36-frame orthographic top-down longitudinal roll (0..350 deg around X axis)
    fw, fh = frame_size
    setup_render(scene, fw, fh, samples=20)
    ortho_data = bpy.data.cameras.new("OrthoCam")
    ortho_data.type = "ORTHO"
    ortho_data.ortho_scale = ortho_scale
    ortho_obj = bpy.data.objects.new("OrthoCam", ortho_data)
    bpy.context.collection.objects.link(ortho_obj)
    scene.camera = ortho_obj
    ortho_obj.location = (0.0, 0.0, 20.0)
    ortho_obj.rotation_euler = (0.0, 0.0, 0.0)

    for idx in range(36):
        deg = idx * 10
        root.rotation_euler = (math.radians(deg), 0.0, 0.0)
        scene.render.filepath = os.path.join(out_dir, f"roll_{idx:02d}_{deg:03d}deg.png")
        bpy.ops.render.render(write_still=True)

    print(f"WAVE5_RENDERED: {tier_name} ({fw}x{fh} x36)")


def main():
    os.makedirs(OUT_ROOT, exist_ok=True)
    specs = [
        ("escort", build_escort, (320, 128), 7.4),
        ("cruiser", build_cruiser, (320, 128), 8.2),
        ("battlecruiser", build_battlecruiser, (320, 128), 8.4),
        ("waller", build_waller, (320, 128), 8.8),
        ("podnought", build_podnought, (320, 128), 8.8),
        ("clac", build_clac, (320, 128), 8.4),
        ("lac", build_lac, (256, 256), 4.8),
    ]
    only = set()
    if "--" in sys.argv:
        idx = sys.argv.index("--")
        only = set(a.strip().lower() for a in sys.argv[idx + 1:] if a.strip())
    for tier_name, fn, fsize, oscale in specs:
        if only and tier_name not in only:
            continue
        render_tier(tier_name, fn, fsize, oscale)
    print("WAVE5_ALL_RENDERS_COMPLETE")


if __name__ == "__main__":
    main()
