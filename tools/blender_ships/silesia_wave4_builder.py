"""
Honor of the Fleet — Wave 4: Silesian Confederacy Navy (SCN) 7-Hull 3D Roll-Sprite Builder
Headless Blender Cycles CPU renderer producing 36-frame (10-deg step) longitudinal roll
sequences + 3/4 hero beauty renders for all 7 Silesian Confederacy Navy hull classes:
  1. escort         (Gryf / Cheslav — rugged frontier hammerhead with seafoam-mint drums)
  2. cruiser        (Korsarz / Krak — tubular armored hull with beaded mint neck collars & 8-tube broadside banks)
  3. battlecruiser  (Hetman / Husarz — broadside-bristling warlord BC with huge ribbed mint impeller rings)
  4. waller         (Jagiello / Sobieski — heavy bulbous armored ring dreadnought with amber+cyan slit emitters)
  5. podnought      (Sarmata / Kresy — catamaran twin-outrigger pod-carrier superdreadnought)
  6. clac           (Batory — open-well gantry LAC carrier with 4 corner outrigger circular impeller pods)
  7. lac            (3-Ship Heavy Twin-Fork Frontier Gunship Wing)

Grounded directly in assets/ship_sprites/silesia/*.webp (zero brick/subway-tile textures).
Run:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/silesia_wave4_builder.py
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_ROOT = "/tmp/silesia_wave4_renders"


# ---------------------------------------------------------------------------
# Scene, Lighting & Silesian Confederacy Navy Material Shaders (ZERO brick/tile)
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
    scene.view_settings.exposure = 0.20

    world = bpy.data.worlds.new("SCNWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.045, 0.052, 0.048, 1.0)
        bg.inputs[1].default_value = 0.55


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

    # Warm frontier starlight key + cool deep-space fill + crisp rim
    add_area("KeyLight", (8.0, -7.0, 14.0), (26.0, 22.0, -18.0), 1600.0, 7.5, (1.0, 0.96, 0.88))
    add_area("FillLight", (-7.0, 9.0, 8.0), (-42.0, -24.0, 22.0), 520.0, 10.0, (0.72, 0.86, 0.84))
    add_area("RimLight", (-11.0, -3.0, 6.0), (14.0, -56.0, 8.0), 740.0, 6.5, (0.85, 0.98, 0.92))
    add_area("UnderFill", (2.0, 2.0, -11.0), (168.0, 8.0, 0.0), 340.0, 9.0, (0.70, 0.82, 0.78))


def make_weathered_armor_mat(name, base_col, grime_col, rust_col, metallic=0.62, roughness=0.46, rust_amt=0.22):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness

    tc = nt.nodes.new("ShaderNodeTexCoord")

    # Organic broad hull weathering (zero bricks/tiles)
    noise1 = nt.nodes.new("ShaderNodeTexNoise")
    noise1.inputs["Scale"].default_value = 4.2
    noise1.inputs["Detail"].default_value = 6.0
    noise1.inputs["Roughness"].default_value = 0.62

    noise2 = nt.nodes.new("ShaderNodeTexNoise")
    noise2.inputs["Scale"].default_value = 11.5
    noise2.inputs["Detail"].default_value = 5.0
    noise2.inputs["Roughness"].default_value = 0.55

    ramp_grime = nt.nodes.new("ShaderNodeValToRGB")
    ramp_grime.color_ramp.elements[0].position = 0.34
    ramp_grime.color_ramp.elements[0].color = base_col
    ramp_grime.color_ramp.elements[1].position = 0.70
    ramp_grime.color_ramp.elements[1].color = grime_col

    ramp_rust = nt.nodes.new("ShaderNodeValToRGB")
    ramp_rust.color_ramp.elements[0].position = 0.60
    ramp_rust.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp_rust.color_ramp.elements[1].position = 0.80
    ramp_rust.color_ramp.elements[1].color = (rust_amt, rust_amt, rust_amt, 1.0)

    mix_rust = nt.nodes.new("ShaderNodeMix")
    mix_rust.data_type = "RGBA"
    mix_rust.inputs[7].default_value = rust_col

    rough_map = nt.nodes.new("ShaderNodeMapRange")
    rough_map.inputs["From Min"].default_value = 0.25
    rough_map.inputs["From Max"].default_value = 0.75
    rough_map.inputs["To Min"].default_value = max(0.18, roughness - 0.14)
    rough_map.inputs["To Max"].default_value = min(0.85, roughness + 0.16)

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.07
    bump.inputs["Distance"].default_value = 0.02

    nt.links.new(tc.outputs["Object"], noise1.inputs["Vector"])
    nt.links.new(tc.outputs["Object"], noise2.inputs["Vector"])
    nt.links.new(noise1.outputs["Fac"], ramp_grime.inputs["Fac"])
    nt.links.new(noise2.outputs["Fac"], ramp_rust.inputs["Fac"])
    nt.links.new(ramp_rust.outputs["Color"], mix_rust.inputs["Factor"])
    nt.links.new(ramp_grime.outputs["Color"], mix_rust.inputs[6])
    nt.links.new(mix_rust.outputs[2], bsdf.inputs["Base Color"])
    nt.links.new(noise1.outputs["Fac"], rough_map.inputs["Value"])
    nt.links.new(rough_map.outputs["Result"], bsdf.inputs["Roughness"])
    nt.links.new(noise2.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_emissive_mat(name, color, strength=7.0):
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
        "hull_olive": make_weathered_armor_mat(
            "SCN_HullOlive",
            (0.28, 0.30, 0.25, 1.0),
            (0.16, 0.18, 0.15, 1.0),
            (0.32, 0.17, 0.10, 1.0),
            metallic=0.60,
            roughness=0.46,
            rust_amt=0.28,
        ),
        "hull_light": make_weathered_armor_mat(
            "SCN_HullLight",
            (0.38, 0.40, 0.34, 1.0),
            (0.24, 0.26, 0.22, 1.0),
            (0.34, 0.19, 0.11, 1.0),
            metallic=0.55,
            roughness=0.42,
            rust_amt=0.20,
        ),
        "hull_dark": make_weathered_armor_mat(
            "SCN_HullDark",
            (0.12, 0.13, 0.12, 1.0),
            (0.06, 0.07, 0.06, 1.0),
            (0.22, 0.12, 0.07, 1.0),
            metallic=0.72,
            roughness=0.50,
            rust_amt=0.18,
        ),
        "hull_slate": make_weathered_armor_mat(
            "SCN_HullSlate",
            (0.25, 0.28, 0.30, 1.0),
            (0.14, 0.16, 0.18, 1.0),
            (0.28, 0.16, 0.10, 1.0),
            metallic=0.64,
            roughness=0.44,
            rust_amt=0.18,
        ),
        "ochre": make_weathered_armor_mat(
            "SCN_Ochre",
            (0.68, 0.48, 0.14, 1.0),
            (0.42, 0.28, 0.08, 1.0),
            (0.30, 0.15, 0.07, 1.0),
            metallic=0.38,
            roughness=0.48,
            rust_amt=0.20,
        ),
        "bronze": make_weathered_armor_mat(
            "SCN_Bronze",
            (0.48, 0.36, 0.20, 1.0),
            (0.28, 0.20, 0.11, 1.0),
            (0.24, 0.13, 0.07, 1.0),
            metallic=0.78,
            roughness=0.36,
            rust_amt=0.14,
        ),
        "bay_dark": make_weathered_armor_mat(
            "SCN_BayDark",
            (0.055, 0.062, 0.068, 1.0),
            (0.032, 0.036, 0.040, 1.0),
            (0.08, 0.06, 0.05, 1.0),
            metallic=0.45,
            roughness=0.68,
            rust_amt=0.06,
        ),
        "canopy": make_weathered_armor_mat(
            "SCN_Canopy",
            (0.04, 0.09, 0.11, 1.0),
            (0.02, 0.05, 0.07, 1.0),
            (0.04, 0.09, 0.11, 1.0),
            metallic=0.92,
            roughness=0.10,
            rust_amt=0.0,
        ),
        "impeller_mint": make_emissive_mat("SCN_ImpellerMint", (0.28, 1.0, 0.78, 1.0), 7.2),
        "impeller_cyan": make_emissive_mat("SCN_ImpellerCyan", (0.22, 0.90, 1.0, 1.0), 6.8),
        "impeller_amber": make_emissive_mat("SCN_ImpellerAmber", (1.0, 0.56, 0.14, 1.0), 6.6),
        "engine_glow": make_emissive_mat("SCN_EngineGlow", (0.26, 1.0, 0.76, 1.0), 8.0),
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
    """Beveled trapezoidal hull section from x0 (half-width y0, half-height z0) to x1 (y1, z1)."""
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
    """Chamfered octagonal hull section along X."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    c = 0.62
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


def add_torus_ring(parent, name, loc, major_r, minor_r, mat, rot=(0.0, math.pi / 2.0, 0.0), major_segs=32, minor_segs=10):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for i in range(major_segs):
        theta = 2.0 * math.pi * i / major_segs
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_segs):
            phi = 2.0 * math.pi * j / minor_segs
            cp, sp = math.cos(phi), math.sin(phi)
            r = major_r + minor_r * cp
            ring.append(bm.verts.new((r * ct, r * st, minor_r * sp)))
        rings.append(ring)
    for i in range(major_segs):
        ni = (i + 1) % major_segs
        for j in range(minor_segs):
            nj = (j + 1) % minor_segs
            bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    assign_mat(obj, mat)
    return link_obj(obj, parent)


def add_turret(parent, name, loc, scale, mats, barrels=2, flip_z=False):
    sign = -1.0 if flip_z else 1.0
    add_cylinder(parent, f"{name}_base", loc, 0.14 * scale, 0.08 * scale, mats["hull_dark"], segs=12)
    add_box(
        parent,
        f"{name}_head",
        (loc[0] - 0.02 * scale, loc[1], loc[2] + sign * 0.06 * scale),
        (0.24 * scale, 0.20 * scale, 0.10 * scale),
        mats["hull_light"],
        bevel=0.015 * scale,
    )
    offsets = [-0.045 * scale, 0.045 * scale] if barrels == 2 else [-0.055 * scale, 0.0, 0.055 * scale]
    for idx, oy in enumerate(offsets):
        add_cylinder(
            parent,
            f"{name}_b{idx}",
            (loc[0] + 0.20 * scale, loc[1] + oy, loc[2] + sign * 0.06 * scale),
            0.018 * scale,
            0.28 * scale,
            mats["hull_dark"],
            rot=(0.0, math.pi / 2.0, 0.0),
            segs=8,
        )


def add_thruster_bell(parent, name, loc, radius, length, mats, glow_mat="engine_glow"):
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
        mats[glow_mat],
        rot=(0.0, math.pi / 2.0, 0.0),
        segs=14,
    )


def add_sym_box(parent, name, x, y, z, dim, mat, bevel=0.02):
    add_box(parent, f"{name}_P", (x, y, z), dim, mat, bevel=bevel)
    add_box(parent, f"{name}_S", (x, -y, z), dim, mat, bevel=bevel)


# ---------------------------------------------------------------------------
# 1. IAN/SCN ESCORT (Gryf / Cheslav)
# ---------------------------------------------------------------------------
def build_escort(root, mats):
    # Rugged asymmetric frontier hammerhead: wide forward T, bulky midship cargo/weapon blocks, seafoam-mint drums
    add_oct_hull(root, "SpineMain", -2.3, 2.55, 0.34, 0.30, 0.30, 0.27, mats["hull_olive"], bevel=0.025)
    add_box(root, "SpineDorsalRidge", (0.95, 0.0, 0.27), (2.4, 0.34, 0.14), mats["hull_light"], bevel=0.02)
    add_box(root, "SpineVentralKeel", (0.55, 0.0, -0.27), (2.9, 0.32, 0.14), mats["hull_dark"], bevel=0.02)

    # Exposed industrial truss pipes linking aft hammerhead to midship module
    for sy in (-1.0, 1.0):
        for sz in (-0.12, 0.12):
            add_cylinder(root, f"Pipe_{sy}_{sz}", (-1.40, sy * 0.38, sz), 0.038, 1.05, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=8)

    # Midship bulky armored box modules (port/stbd/dorsal/ventral)
    add_box(root, "MidCore", (-0.42, 0.0, 0.0), (1.10, 0.88, 0.62), mats["hull_olive"], bevel=0.03)
    add_sym_box(root, "MidSponson", -0.42, 0.62, 0.0, (0.88, 0.36, 0.44), mats["hull_light"], bevel=0.025)
    add_sym_box(root, "FwdSponson", 0.56, 0.54, 0.0, (0.62, 0.34, 0.36), mats["hull_olive"], bevel=0.02)
    add_box(root, "MidBridge", (-0.45, 0.0, 0.36), (0.66, 0.42, 0.20), mats["hull_light"], bevel=0.02)

    # Forward wide tapered T-hammerhead with twin seafoam-mint drum emitters
    add_tapered_prism(root, "FwdHH", 1.85, 2.75, 1.38, 0.94, 0.32, 0.26, mats["hull_olive"], bevel=0.03)
    add_box(root, "FwdProw", (2.68, 0.0, 0.0), (0.34, 0.54, 0.32), mats["hull_light"], bevel=0.02)
    # Forward chase twin barrels
    add_sym_box(root, "ChaseGun", 2.94, 0.10, 0.0, (0.28, 0.06, 0.06), mats["hull_dark"], bevel=0.01)
    # Forward mint impeller drums at port & starboard tips
    for sy in (-1.0, 1.0):
        add_cylinder(root, f"FwdDrumCap_{sy}", (2.26, sy * 1.38, 0.0), 0.38, 0.36, mats["hull_dark"], rot=(math.pi / 2.0, 0.0, 0.0), segs=20)
        add_cylinder(root, f"FwdDrumGlow_{sy}", (2.26, sy * 1.44, 0.0), 0.39, 0.12, mats["impeller_mint"], rot=(math.pi / 2.0, 0.0, 0.0), segs=20)
        # Ochre racing stripe on forward hammerhead
        add_box(root, f"FwdOchre_{sy}", (2.34, sy * 0.92, 0.0), (0.16, 0.62, 0.60), mats["ochre"], bevel=0.008)

    # Aft narrower hammerhead with seafoam-mint drums + 6-bell stern thruster block
    add_tapered_prism(root, "AftHH", -2.65, -1.78, 1.08, 1.24, 0.34, 0.32, mats["hull_olive"], bevel=0.03)
    add_box(root, "AftCenterBlock", (-2.42, 0.0, 0.0), (0.95, 0.72, 0.56), mats["hull_light"], bevel=0.025)
    for sy in (-1.0, 1.0):
        add_cylinder(root, f"AftDrumCap_{sy}", (-2.18, sy * 1.24, 0.0), 0.35, 0.32, mats["hull_dark"], rot=(math.pi / 2.0, 0.0, 0.0), segs=20)
        add_cylinder(root, f"AftDrumGlow_{sy}", (-2.18, sy * 1.30, 0.0), 0.36, 0.11, mats["impeller_mint"], rot=(math.pi / 2.0, 0.0, 0.0), segs=20)
        add_box(root, f"AftGlowLine_{sy}", (-2.12, sy * 0.56, 0.0), (0.48, 0.05, 0.59), mats["impeller_mint"], bevel=0.005)
        add_box(root, f"AftOchre_{sy}", (-2.15, sy * 0.88, 0.0), (0.14, 0.44, 0.66), mats["ochre"], bevel=0.008)

    # Ochre mid-forward spine bands
    add_box(root, "SpineOchre1", (1.06, 0.0, 0.0), (0.14, 0.64, 0.66), mats["ochre"], bevel=0.006)
    add_box(root, "SpineOchre2", (1.30, 0.0, 0.0), (0.10, 0.64, 0.66), mats["ochre"], bevel=0.006)

    # Turrets dorsal & ventral
    add_turret(root, "TurretD1", (0.28, 0.0, 0.34), 0.95, mats, barrels=2)
    add_turret(root, "TurretD2", (2.05, 0.0, 0.33), 0.90, mats, barrels=2)
    add_turret(root, "TurretV1", (0.85, 0.0, -0.34), 0.85, mats, barrels=2, flip_z=True)

    # 6 stern thruster bells
    for y_off, z_off, rad in [
        (-0.88, 0.0, 0.15), (-0.56, 0.0, 0.14),
        (-0.18, 0.10, 0.14), (0.18, 0.10, 0.14),
        (0.56, 0.0, 0.14), (0.88, 0.0, 0.15),
    ]:
        add_thruster_bell(root, f"Thr_{y_off}_{z_off}", (-2.88, y_off, z_off), rad, 0.36, mats)


# ---------------------------------------------------------------------------
# 2. SCN CRUISER (Korsarz / Krak)
# ---------------------------------------------------------------------------
def build_cruiser(root, mats):
    # Heavy industrial tubular hull with twin narrow seafoam-mint beaded impeller neck collars
    add_oct_hull(root, "HullMain", -2.25, 2.25, 0.64, 0.56, 0.46, 0.42, mats["hull_olive"], bevel=0.03)
    add_box(root, "MidDeckStep", (-0.80, 0.0, 0.0), (1.35, 1.38, 0.72), mats["hull_light"], bevel=0.03)
    add_box(root, "DorsalCommand", (-1.10, 0.0, 0.40), (0.82, 0.62, 0.24), mats["hull_light"], bevel=0.025)
    add_box(root, "VentralKeel", (-0.25, 0.0, -0.40), (2.70, 0.60, 0.22), mats["hull_dark"], bevel=0.025)

    # Forward & Aft blunt trapezoidal hammerheads
    add_tapered_prism(root, "FwdHH", 2.25, 3.05, 1.24, 0.84, 0.38, 0.30, mats["hull_olive"], bevel=0.03)
    add_box(root, "FwdNose", (3.02, 0.0, 0.0), (0.36, 0.74, 0.42), mats["hull_light"], bevel=0.025)
    add_tapered_prism(root, "AftHH", -3.10, -2.25, 1.06, 1.18, 0.40, 0.38, mats["hull_olive"], bevel=0.03)

    # Twin full-circumference seafoam-mint beaded impeller neck collars
    for cx, rad_y, rad_z in [(-2.12, 0.74, 0.56), (2.06, 0.68, 0.52)]:
        add_cylinder(root, f"CollarFrame_{cx}", (cx, 0.0, 0.0), rad_y, 0.30, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=24)
        add_cylinder(root, f"CollarGlow_{cx}", (cx, 0.0, 0.0), rad_y * 1.03, 0.13, mats["impeller_mint"], rot=(0.0, math.pi / 2.0, 0.0), segs=24)
        # Beaded structural ribs around collar
        for a_i in range(12):
            ang = a_i * (2.0 * math.pi / 12.0)
            by = math.cos(ang) * rad_y * 1.03
            bz = math.sin(ang) * rad_y * 1.03
            add_box(root, f"Bead_{cx}_{a_i}", (cx, by, bz), (0.28, 0.07, 0.07), mats["hull_dark"], bevel=0.008)

    # Ochre-yellow livery bands fore, mid & aft
    add_box(root, "OchreFwdHH", (2.64, 0.0, 0.0), (0.20, 2.08, 0.68), mats["ochre"], bevel=0.008)
    add_box(root, "OchreAftHH", (-2.68, 0.0, 0.0), (0.20, 2.22, 0.74), mats["ochre"], bevel=0.008)
    add_box(root, "OchreMid1", (0.48, 0.0, 0.0), (0.22, 1.24, 0.88), mats["ochre"], bevel=0.008)
    add_box(root, "OchreMid2", (1.45, 0.0, 0.0), (0.18, 1.20, 0.86), mats["ochre"], bevel=0.008)

    # Twin recessed 8-tube broadside missile launcher racks (dorsal & lateral)
    for sy in (-1.0, 1.0):
        add_box(root, f"MslRackFrame_{sy}", (0.56, sy * 0.42, 0.44), (1.42, 0.22, 0.10), mats["hull_dark"], bevel=0.01)
        add_box(root, f"MslSideFrame_{sy}", (0.56, sy * 0.61, 0.0), (1.38, 0.12, 0.30), mats["hull_dark"], bevel=0.01)
        for m_i in range(8):
            mx = -0.05 + m_i * 0.175
            add_cylinder(root, f"MslD_{sy}_{m_i}", (mx, sy * 0.42, 0.49), 0.055, 0.06, mats["hull_light"], segs=10)
            add_cylinder(root, f"MslS_{sy}_{m_i}", (mx, sy * 0.67, 0.0), 0.055, 0.08, mats["hull_light"], rot=(math.pi / 2.0, 0.0, 0.0), segs=10)

    # Dorsal & ventral turrets
    add_turret(root, "TurretD1", (0.85, 0.0, 0.46), 1.05, mats, barrels=2)
    add_turret(root, "TurretD2", (2.68, 0.0, 0.38), 1.00, mats, barrels=2)
    add_turret(root, "TurretV1", (0.35, 0.0, -0.47), 0.95, mats, barrels=2, flip_z=True)

    # 6 stern thruster bells
    for y_off, z_off, rad in [
        (-0.84, 0.0, 0.18), (-0.42, 0.08, 0.14),
        (-0.14, 0.0, 0.16), (0.14, 0.0, 0.16),
        (0.42, 0.08, 0.14), (0.84, 0.0, 0.18),
    ]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.28, y_off, z_off), rad, 0.38, mats)


# ---------------------------------------------------------------------------
# 3. SCN BATTLECRUISER (Hetman / Husarz)
# ---------------------------------------------------------------------------
def build_battlecruiser(root, mats):
    # Broadside-bristling warlord BC with massive ribbed seafoam-mint impeller rings & 10-box broadside batteries
    add_oct_hull(root, "SpineCore", -2.30, 2.85, 0.56, 0.48, 0.44, 0.38, mats["hull_olive"], bevel=0.03)
    add_box(root, "SpineDorsalStrip", (0.45, 0.0, 0.36), (3.40, 0.46, 0.22), mats["hull_light"], bevel=0.025)
    add_box(root, "SpineOchreLine", (0.65, 0.0, 0.47), (2.40, 0.12, 0.04), mats["ochre"], bevel=0.005)
    add_box(root, "SpineVentral", (0.20, 0.0, -0.38), (3.60, 0.56, 0.22), mats["hull_dark"], bevel=0.025)

    # Aft armored superstructure block + bridge
    add_box(root, "AftSuper", (-1.15, 0.0, 0.0), (0.82, 1.38, 0.84), mats["hull_olive"], bevel=0.03)
    add_box(root, "AftSuperOchre", (-1.15, 0.0, 0.0), (0.18, 1.42, 0.86), mats["ochre"], bevel=0.008)
    add_box(root, "BridgeTower", (-1.15, 0.0, 0.48), (0.62, 0.56, 0.28), mats["hull_light"], bevel=0.025)

    # Wide trapezoidal forward hammerhead with ochre stripes & wing turrets
    add_tapered_prism(root, "FwdHH", 2.25, 3.22, 1.48, 1.06, 0.38, 0.32, mats["hull_olive"], bevel=0.03)
    add_box(root, "FwdProwNotch", (3.24, 0.0, 0.0), (0.36, 0.64, 0.40), mats["hull_light"], bevel=0.02)
    for sy in (-1.0, 1.0):
        add_box(root, f"FwdOchre_{sy}", (2.76, sy * 0.88, 0.0), (0.18, 0.92, 0.72), mats["ochre"], bevel=0.008)
        add_turret(root, f"WingTur_{sy}", (2.68, sy * 1.04, 0.37), 0.85, mats, barrels=2)

    # Twin huge full-circumference seafoam-mint glowing ribbed impeller rings fore & aft
    for cx, rad in [(-1.82, 0.96), (1.76, 0.94)]:
        add_cylinder(root, f"ImpFrame_{cx}", (cx, 0.0, 0.0), rad * 0.96, 0.42, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=28)
        add_cylinder(root, f"ImpGlow_{cx}", (cx, 0.0, 0.0), rad, 0.26, mats["impeller_mint"], rot=(0.0, math.pi / 2.0, 0.0), segs=28)
        # Heavy dark structural clamp ribs around the ring
        for a_i in range(10):
            ang = a_i * (2.0 * math.pi / 10.0)
            ry = math.cos(ang) * rad * 0.98
            rz = math.sin(ang) * rad * 0.98
            add_box(root, f"Rib_{cx}_{a_i}", (cx, ry, rz), (0.44, 0.08, 0.08), mats["hull_dark"], bevel=0.01)

    # Signature dense twin-row 8-box broadside missile/pod battery flanking midship spine
    for sy in (-1.0, 1.0):
        add_box(root, f"BatRail_{sy}", (0.42, sy * 0.64, 0.0), (2.25, 0.34, 0.72), mats["hull_dark"], bevel=0.02)
        for b_i in range(7):
            bx = -0.52 + b_i * 0.31
            add_box(root, f"MslBoxD_{sy}_{b_i}", (bx, sy * 0.68, 0.35), (0.24, 0.28, 0.14), mats["hull_light"], bevel=0.012)
            add_box(root, f"MslBoxS_{sy}_{b_i}", (bx, sy * 0.83, 0.0), (0.24, 0.10, 0.44), mats["hull_light"], bevel=0.012)
            add_box(root, f"MslBoxV_{sy}_{b_i}", (bx, sy * 0.68, -0.35), (0.24, 0.28, 0.14), mats["hull_light"], bevel=0.012)

    # Heavy dorsal centerline triple-barrel turrets + ventral battery
    add_turret(root, "TurD1", (0.36, 0.0, 0.48), 1.20, mats, barrels=3)
    add_turret(root, "TurD2", (1.22, 0.0, 0.48), 1.20, mats, barrels=3)
    add_turret(root, "TurD3", (2.78, 0.0, 0.39), 1.00, mats, barrels=2)
    add_turret(root, "TurV1", (0.65, 0.0, -0.49), 1.10, mats, barrels=3, flip_z=True)

    # Twin-pod + center stern thruster block
    add_box(root, "SternCenter", (-2.68, 0.0, 0.0), (1.10, 0.62, 0.56), mats["hull_olive"], bevel=0.025)
    for sy in (-1.0, 1.0):
        add_box(root, f"SternPod_{sy}", (-2.62, sy * 0.74, 0.0), (1.16, 0.56, 0.66), mats["hull_olive"], bevel=0.03)
        add_box(root, f"SternOchre_{sy}", (-3.05, sy * 0.74, 0.0), (0.18, 0.58, 0.68), mats["ochre"], bevel=0.01)
        add_thruster_bell(root, f"ThrPod_{sy}", (-3.32, sy * 0.74, 0.0), 0.24, 0.40, mats)
    add_thruster_bell(root, "ThrCenter", (-3.32, 0.0, 0.0), 0.22, 0.38, mats)


# ---------------------------------------------------------------------------
# 4. SCN WALLER (Jagiello / Sobieski)
# ---------------------------------------------------------------------------
def build_waller(root, mats):
    # Heavy bulbous-ring dreadnought with massive curved armored fore/aft impeller rings + amber & cyan slits
    add_oct_hull(root, "WallerCore", -2.25, 2.25, 0.74, 0.68, 0.56, 0.52, mats["hull_olive"], bevel=0.035)
    add_box(root, "MidArmorBulge", (-0.65, 0.0, 0.0), (1.42, 1.66, 0.96), mats["hull_olive"], bevel=0.04)
    add_box(root, "FwdArmorBlock", (0.68, 0.0, 0.0), (1.12, 1.44, 0.90), mats["hull_light"], bevel=0.035)
    add_box(root, "Citadel", (-0.68, 0.0, 0.52), (0.98, 0.86, 0.34), mats["hull_light"], bevel=0.03)
    add_box(root, "VentralKeel", (0.0, 0.0, -0.52), (3.10, 0.84, 0.28), mats["hull_dark"], bevel=0.03)

    # Massive curved rounded-octagonal armored impeller rings fore & aft
    for cx, is_fwd in [(-2.68, False), (2.68, True)]:
        # Thick armored outer collar ring (torus + armored cap plates)
        add_cylinder(root, f"RingHub_{cx}", (cx, 0.0, 0.0), 0.76, 0.95, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=24)
        add_torus_ring(root, f"RingOuter_{cx}", (cx, 0.0, 0.0), 1.18, 0.34, mats["hull_olive"], major_segs=28, minor_segs=10)
        add_torus_ring(root, f"RingRim_{cx}", (cx, 0.0, 0.0), 1.24, 0.14, mats["hull_dark"], major_segs=28, minor_segs=8)
        # Central armored bridge cap across the ring (matches the Waller 2D sprite)
        add_box(root, f"RingCap_{cx}", (cx, 0.0, 0.0), (1.06, 0.78, 1.56), mats["hull_light"], bevel=0.04)
        # Alternating amber-orange & cyan-teal slit emitters embedded around the thick ring
        for a_i in range(12):
            ang = a_i * (2.0 * math.pi / 12.0)
            if abs(math.cos(ang)) < 0.25:
                continue  # skip inside center cap
            ey = math.cos(ang) * 1.18
            ez = math.sin(ang) * 1.18
            emat = mats["impeller_cyan"] if (a_i % 3 == 0) else mats["impeller_amber"]
            add_box(root, f"Slit_{cx}_{a_i}", (cx, ey, ez), (0.34, 0.10, 0.10), emat, bevel=0.005)
        # Tapered neck braces connecting ring to main hull
        nx0 = cx + 0.42 if not is_fwd else cx - 0.92
        nx1 = nx0 + 0.52
        add_tapered_prism(root, f"Neck_{cx}", nx0, nx1, 0.96 if not is_fwd else 0.70, 0.70 if not is_fwd else 0.96, 0.56, 0.56, mats["hull_dark"], bevel=0.03)

    # Twin broadside 3-pack armored launcher blisters + dual broadside turrets
    for sy in (-1.0, 1.0):
        for bi in range(3):
            bx = -0.90 + bi * 0.24
            add_box(root, f"Blister_{sy}_{bi}", (bx, sy * 0.94, 0.0), (0.18, 0.32, 0.64), mats["hull_dark"], bevel=0.015)
        add_box(root, f"BroadsideBat_{sy}", (0.68, sy * 0.80, 0.0), (0.86, 0.22, 0.54), mats["hull_dark"], bevel=0.02)

    # Heavy dorsal & ventral turrets
    add_turret(root, "TurD1", (-1.35, 0.0, 0.56), 1.25, mats, barrels=2)
    add_turret(root, "TurD2", (0.55, 0.0, 0.54), 1.25, mats, barrels=2)
    add_turret(root, "TurD3", (1.35, 0.0, 0.52), 1.15, mats, barrels=2)
    add_turret(root, "TurV1", (-0.55, 0.0, -0.60), 1.20, mats, barrels=2, flip_z=True)
    add_turret(root, "TurV2", (0.85, 0.0, -0.58), 1.15, mats, barrels=2, flip_z=True)

    # Recessed stern thruster cluster
    for y_off, z_off in [(-0.42, 0.0), (0.0, 0.14), (0.0, -0.14), (0.42, 0.0)]:
        add_thruster_bell(root, f"Thr_{y_off}_{z_off}", (-3.22, y_off, z_off), 0.18, 0.34, mats)


# ---------------------------------------------------------------------------
# 5. SCN PODNOUGHT (Sarmata / Kresy — Catamaran Twin-Outrigger Pod-Carrier)
# ---------------------------------------------------------------------------
def build_podnought(root, mats):
    # Central spine with swept-T fore/aft hammerheads + bronze trim + glowing cyan-teal edge strips
    add_oct_hull(root, "CentralSpine", -3.15, 3.15, 0.42, 0.36, 0.36, 0.32, mats["hull_slate"], bevel=0.03)
    add_box(root, "CentralCitadel", (-0.95, 0.0, 0.28), (1.35, 0.78, 0.46), mats["hull_light"], bevel=0.03)
    add_box(root, "BridgeSuper", (-1.05, 0.0, 0.58), (0.68, 0.44, 0.24), mats["hull_slate"], bevel=0.025)
    add_box(root, "VentralKeel", (-0.30, 0.0, -0.34), (4.60, 0.52, 0.22), mats["hull_dark"], bevel=0.025)

    # Swept-T Forward & Aft hammerheads with bronze collars & glowing cyan-teal edge strips
    add_tapered_prism(root, "FwdHH", 2.55, 3.25, 1.32, 0.88, 0.30, 0.24, mats["hull_slate"], bevel=0.025)
    add_tapered_prism(root, "AftHH", -3.28, -2.55, 0.92, 1.32, 0.30, 0.28, mats["hull_slate"], bevel=0.025)
    for cx, glow_x in [(2.96, 3.04), (-2.96, -3.04)]:
        for sy in (-1.0, 1.0):
            add_box(root, f"BronzeTrim_{cx}_{sy}", (cx, sy * 0.84, 0.0), (0.20, 0.84, 0.56), mats["bronze"], bevel=0.01)
            add_box(root, f"CyanStrip_{cx}_{sy}", (glow_x, sy * 0.86, 0.0), (0.07, 0.76, 0.60), mats["impeller_cyan"], bevel=0.005)
    # Bow sensor glow
    add_box(root, "BowGlow", (3.28, 0.0, 0.0), (0.10, 0.24, 0.22), mats["impeller_cyan"], bevel=0.01)

    # Signature colossal twin outrigger pod-carrier sponsons (port & starboard)
    for sy in (-1.0, 1.0):
        oy = sy * 1.18
        # Rear armored bridge pylon connecting outrigger to central citadel
        add_box(root, f"Pylon_{sy}", (-1.05, sy * 0.68, 0.0), (1.15, 0.72, 0.44), mats["hull_dark"], bevel=0.025)
        add_box(root, f"PylonTrim_{sy}", (-1.05, sy * 0.68, 0.0), (1.18, 0.14, 0.48), mats["bronze"], bevel=0.01)
        # Main outrigger hull body
        add_tapered_prism(root, f"OutriggerAft_{sy}", -2.35, -1.75, 0.24, 0.44, 0.24, 0.36, mats["hull_slate"], bevel=0.02)
        add_box(root, f"OutriggerMid_{sy}", (-0.05, oy, 0.0), (3.45, 0.78, 0.64), mats["hull_slate"], bevel=0.03)
        add_box(root, f"OutriggerBronze_{sy}", (-0.05, oy, 0.0), (3.48, 0.82, 0.14), mats["bronze"], bevel=0.01)
        add_tapered_prism(root, f"OutriggerFwd_{sy}", 1.68, 2.28, 0.40, 0.18, 0.30, 0.20, mats["bronze"], bevel=0.02)
        # Translate the tapered prisms to the outrigger Y coordinate
        for nm in (f"OutriggerAft_{sy}", f"OutriggerFwd_{sy}"):
            bpy.data.objects[nm].location.y = oy

        # Dense 2x10 armored missile-pod grid cells recessed into top & bottom of each outrigger!
        add_box(root, f"PodTroughD_{sy}", (-0.12, oy, 0.28), (2.78, 0.50, 0.12), mats["bay_dark"], bevel=0.008)
        add_box(root, f"PodTroughV_{sy}", (-0.12, oy, -0.28), (2.78, 0.50, 0.12), mats["bay_dark"], bevel=0.008)
        for pi in range(10):
            px = -1.32 + pi * 0.265
            for r_off in (-0.11, 0.11):
                add_box(root, f"PodD_{sy}_{pi}_{r_off}", (px, oy + r_off, 0.34), (0.19, 0.16, 0.09), mats["hull_light"], bevel=0.01)
                add_box(root, f"PodV_{sy}_{pi}_{r_off}", (px, oy + r_off, -0.34), (0.19, 0.16, 0.09), mats["hull_light"], bevel=0.01)

        # Outrigger stern thrusters
        add_thruster_bell(root, f"OutThr_{sy}", (-2.42, oy, 0.0), 0.18, 0.30, mats)

    # Dorsal turrets along central spine
    add_turret(root, "TurD1", (1.28, 0.0, 0.37), 0.95, mats, barrels=2)
    add_turret(root, "TurD2", (-1.68, 0.0, 0.38), 0.95, mats, barrels=2)
    add_thruster_bell(root, "CenterThr1", (-3.38, -0.16, 0.0), 0.15, 0.30, mats)
    add_thruster_bell(root, "CenterThr2", (-3.38, 0.16, 0.0), 0.15, 0.30, mats)


# ---------------------------------------------------------------------------
# 6. SCN LAC CARRIER (Batory — Open-Well Gantry CLAC + 4 Corner Outrigger Rings)
# ---------------------------------------------------------------------------
def build_clac(root, mats):
    # Massive rectangular industrial box-frame with recessed open central hangar well & 2 gantry cranes
    # Side armored walls (port & starboard)
    for sy in (-1.0, 1.0):
        add_box(root, f"SideWall_{sy}", (0.05, sy * 0.82, 0.0), (3.45, 0.42, 0.78), mats["hull_olive"], bevel=0.03)
        add_box(root, f"SideRail_{sy}", (0.05, sy * 0.84, 0.0), (3.10, 0.46, 0.16), mats["hull_light"], bevel=0.015)
        # Hazard ochre trim along inner hangar lip
        add_box(root, f"HangarLip_{sy}", (0.05, sy * 0.59, 0.36), (2.55, 0.06, 0.08), mats["ochre"], bevel=0.005)
        add_box(root, f"HangarLipV_{sy}", (0.05, sy * 0.59, -0.36), (2.55, 0.06, 0.08), mats["ochre"], bevel=0.005)

    # Recessed dark central hangar deck (visible both dorsally and ventrally!)
    add_box(root, "HangarFloor", (0.05, 0.0, 0.0), (2.68, 1.24, 0.24), mats["bay_dark"], bevel=0.015)
    # Warm amber recessed guide strips inside hangar bay
    for sy in (-1.0, 1.0):
        add_box(root, f"GuideD_{sy}", (0.05, sy * 0.36, 0.13), (2.40, 0.04, 0.03), mats["impeller_amber"], bevel=0.004)
        add_box(root, f"GuideV_{sy}", (0.05, sy * 0.36, -0.13), (2.40, 0.04, 0.03), mats["impeller_amber"], bevel=0.004)

    # Two heavy transverse structural gantry cranes bridging the open hangar well
    for gx in (-0.52, 0.62):
        add_box(root, f"GantryD_{gx}", (gx, 0.0, 0.38), (0.26, 1.66, 0.16), mats["hull_light"], bevel=0.02)
        add_box(root, f"GantryV_{gx}", (gx, 0.0, -0.38), (0.26, 1.66, 0.16), mats["hull_light"], bevel=0.02)
        add_box(root, f"GantryOchre_{gx}", (gx, 0.0, 0.46), (0.14, 1.48, 0.04), mats["ochre"], bevel=0.005)

    # Forward blunt armored prow & aft bridge/drive block
    add_tapered_prism(root, "FwdProw", 1.72, 3.08, 0.94, 0.42, 0.38, 0.28, mats["hull_olive"], bevel=0.03)
    add_box(root, "FwdSpineBridge", (2.10, 0.0, 0.34), (1.28, 0.56, 0.22), mats["hull_light"], bevel=0.025)
    add_tapered_prism(root, "AftBlock", -2.95, -1.65, 0.72, 0.96, 0.38, 0.40, mats["hull_olive"], bevel=0.03)
    add_box(root, "AftCommand", (-2.15, 0.0, 0.40), (0.84, 0.74, 0.26), mats["hull_light"], bevel=0.025)

    # Signature 4 corner outrigger strut-mounted circular glowing cyan-teal impeller ring pods!
    for cx in (-2.05, 2.02):
        for sy in (-1.0, 1.0):
            # Outrigger strut arm
            add_box(root, f"Strut_{cx}_{sy}", (cx, sy * 0.92, 0.0), (0.34, 0.56, 0.24), mats["hull_light"], bevel=0.02)
            # Horizontal circular impeller ring pod (lying in XY plane, visible as glowing ring from top/bottom and thick disk from side!)
            pod_loc = (cx, sy * 1.18, 0.0)
            add_torus_ring(root, f"PodOuter_{cx}_{sy}", pod_loc, 0.34, 0.10, mats["hull_dark"], rot=(0.0, 0.0, 0.0), major_segs=24, minor_segs=8)
            add_torus_ring(root, f"PodBronze_{cx}_{sy}", pod_loc, 0.29, 0.055, mats["bronze"], rot=(0.0, 0.0, 0.0), major_segs=24, minor_segs=8)
            add_torus_ring(root, f"PodGlow_{cx}_{sy}", pod_loc, 0.24, 0.05, mats["impeller_cyan"], rot=(0.0, 0.0, 0.0), major_segs=24, minor_segs=8)
            add_cylinder(root, f"PodHub_{cx}_{sy}", pod_loc, 0.12, 0.22, mats["hull_dark"], segs=14)

    # Stern triple thruster cluster
    for y_off, rad in [(-0.56, 0.19), (0.0, 0.22), (0.56, 0.19)]:
        add_thruster_bell(root, f"Thr_{y_off}", (-3.12, y_off, 0.0), rad, 0.36, mats)


# ---------------------------------------------------------------------------
# 7. SCN LAC SQUADRON (3-Ship Heavy Twin-Fork Frontier Gunship Wing)
# ---------------------------------------------------------------------------
def build_single_lac(parent, name, offset, scale, mats):
    g = bpy.data.objects.new(name, None)
    g.location = offset
    g.scale = (scale, scale, scale)
    link_obj(g, parent)

    # Chunky central fuselage + twin-forked armored nose prongs
    add_oct_hull(g, f"{name}_Fuse", -0.82, 0.72, 0.42, 0.36, 0.28, 0.22, mats["hull_olive"], bevel=0.02)
    for sy in (-1.0, 1.0):
        add_tapered_prism(g, f"{name}_Fork_{sy}", 0.45, 1.24, 0.26, 0.11, 0.16, 0.08, mats["hull_light"], bevel=0.015)
        bpy.data.objects[f"{name}_Fork_{sy}"].location.y = sy * 0.32
        # Swept trapezoidal heavy fighter wings
        add_tapered_prism(g, f"{name}_Wing_{sy}", -0.45, 0.38, 0.92, 0.48, 0.10, 0.08, mats["hull_olive"], bevel=0.015)
        bpy.data.objects[f"{name}_Wing_{sy}"].location.y = sy * 0.62
        # Twin underwing heavy ordnance missiles
        for mi, my in enumerate([0.78, 0.94]):
            add_cylinder(g, f"{name}_Msl_{sy}_{mi}", (0.34, sy * my, -0.02), 0.036, 0.48, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=8)
        # Dorsal cannon pod
        add_box(g, f"{name}_GunPod_{sy}", (0.28, sy * 0.34, 0.24), (0.30, 0.14, 0.11), mats["hull_dark"], bevel=0.01)
        # Twin outboard stern thruster pods + seafoam-mint exhaust glow
        add_box(g, f"{name}_EngPod_{sy}", (-0.68, sy * 0.46, 0.04), (0.62, 0.28, 0.26), mats["hull_light"], bevel=0.02)
        add_thruster_bell(g, f"{name}_Thr_{sy}", (-1.08, sy * 0.46, 0.04), 0.15, 0.30, mats, glow_mat="engine_glow")

    # Dark 3-pane glazed cockpit canopy
    add_tapered_prism(g, f"{name}_Canopy", -0.05, 0.66, 0.22, 0.13, 0.14, 0.08, mats["canopy"], bevel=0.015)
    bpy.data.objects[f"{name}_Canopy"].location.z = 0.22
    # Center chin graser barrel
    add_cylinder(g, f"{name}_NoseGun", (0.98, 0.0, 0.0), 0.038, 0.46, mats["hull_dark"], rot=(0.0, math.pi / 2.0, 0.0), segs=8)
    # Ochre wing chevron accent
    for sy in (-1.0, 1.0):
        add_box(g, f"{name}_Ochre_{sy}", (-0.08, sy * 0.86, 0.0), (0.14, 0.36, 0.20), mats["ochre"], bevel=0.005)


def build_lac(root, mats):
    # Tight 3-ship V-formation of Silesian heavy twin-fork frontier gunships
    build_single_lac(root, "LAC_Lead", (0.62, 0.0, 0.0), 0.82, mats)
    build_single_lac(root, "LAC_Port", (-0.62, 1.18, 0.08), 0.78, mats)
    build_single_lac(root, "LAC_Stbd", (-0.62, -1.18, -0.08), 0.78, mats)


# ---------------------------------------------------------------------------
# Camera Framing & Rendering
# ---------------------------------------------------------------------------
def render_tier(tier_name, builder_fn, frame_size, ortho_scale):
    clear_scene()
    scene = bpy.context.scene
    setup_lighting()
    mats = build_materials()

    root = bpy.data.objects.new(f"SCN_{tier_name}", None)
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

    print(f"WAVE4_RENDERED: {tier_name} ({fw}x{fh} x36)")


def main():
    os.makedirs(OUT_ROOT, exist_ok=True)
    specs = [
        ("escort", build_escort, (320, 128), 6.8),
        ("cruiser", build_cruiser, (320, 128), 7.2),
        ("battlecruiser", build_battlecruiser, (320, 128), 7.4),
        ("waller", build_waller, (320, 128), 8.4),
        ("podnought", build_podnought, (320, 128), 8.6),
        ("clac", build_clac, (320, 128), 8.6),
        ("lac", build_lac, (256, 256), 4.6),
    ]
    only = set()
    if "--" in sys.argv:
        idx = sys.argv.index("--")
        only = set(a.strip().lower() for a in sys.argv[idx + 1:] if a.strip())
    for tier_name, fn, fsize, oscale in specs:
        if only and tier_name not in only:
            continue
        render_tier(tier_name, fn, fsize, oscale)
    print("WAVE4_ALL_RENDERS_COMPLETE")


if __name__ == "__main__":
    main()
