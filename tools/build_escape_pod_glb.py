#!/usr/bin/env python3
"""Generate a clean, PBR-lit glTF 2.0 binary (.glb) Honorverse naval escape pod model.

Convention (matches assets/ship_models/*.glb & scripts/ui/ship_3d_layer.gd):
  - +X = bow/nose (+0.50), -X = stern/thrusters (-0.50), unit length = 1.0
  - +Y = dorsal, +Z = starboard
  - 5 PBR materials: off-white ceramic thermal hull, international rescue-orange
    stripes, dark titanium nosecap/fins/thruster cluster, armored viewport canopy,
    and emissive amber dorsal distress beacon.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_GLB = ROOT / "assets" / "ship_models" / "misc" / "escape_pod.glb"


def _sub(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _cross(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _norm(v: tuple[float, float, float]) -> tuple[float, float, float]:
    l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if l < 1e-8:
        return (0.0, 1.0, 0.0)
    return (v[0] / l, v[1] / l, v[2] / l)


class MeshBucket:
    def __init__(self, mat_idx: int) -> None:
        self.mat_idx = mat_idx
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.indices: list[int] = []

    def add_tri(
        self,
        a: tuple[float, float, float],
        b: tuple[float, float, float],
        c: tuple[float, float, float],
        na: tuple[float, float, float] | None = None,
        nb: tuple[float, float, float] | None = None,
        nc: tuple[float, float, float] | None = None,
    ) -> None:
        if na is None or nb is None or nc is None:
            n = _norm(_cross(_sub(b, a), _sub(c, a)))
            na = nb = nc = n
        base = len(self.positions)
        self.positions.extend([a, b, c])
        self.normals.extend([na, nb, nc])
        self.indices.extend([base, base + 1, base + 2])

    def add_quad(
        self,
        a: tuple[float, float, float],
        b: tuple[float, float, float],
        c: tuple[float, float, float],
        d: tuple[float, float, float],
        na: tuple[float, float, float] | None = None,
        nb: tuple[float, float, float] | None = None,
        nc: tuple[float, float, float] | None = None,
        nd: tuple[float, float, float] | None = None,
    ) -> None:
        self.add_tri(a, b, c, na, nb, nc)
        self.add_tri(a, c, d, na, nc, nd)

    def add_ring_band(
        self,
        x0: float,
        r0: float,
        x1: float,
        r1: float,
        sides: int = 12,
        y_scale: float = 0.92,
        z_scale: float = 1.0,
        smooth: bool = True,
    ) -> None:
        # Build outward-facing cylinder/frustum band along X from x0 (aft) to x1 (fore)
        dx = x1 - x0
        dr = r1 - r0
        # Outward radial slope normal component along X
        slope_x = -dr
        slope_r = dx
        sl = math.sqrt(slope_x * slope_x + slope_r * slope_r) or 1.0
        nx_c = slope_x / sl
        nr_c = slope_r / sl

        for i in range(sides):
            a0 = (2.0 * math.pi * i) / sides
            a1 = (2.0 * math.pi * ((i + 1) % sides)) / sides
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)

            p00 = (x0, r0 * s0 * y_scale, r0 * c0 * z_scale)
            p10 = (x1, r1 * s0 * y_scale, r1 * c0 * z_scale)
            p11 = (x1, r1 * s1 * y_scale, r1 * c1 * z_scale)
            p01 = (x0, r0 * s1 * y_scale, r0 * c1 * z_scale)

            if smooth:
                n0 = _norm((nx_c, nr_c * s0 / y_scale, nr_c * c0 / z_scale))
                n1 = _norm((nx_c, nr_c * s1 / y_scale, nr_c * c1 / z_scale))
                self.add_quad(p00, p01, p11, p10, n0, n1, n1, n0)
            else:
                self.add_quad(p00, p01, p11, p10)

    def add_cap(
        self,
        x: float,
        r: float,
        normal_x: float,
        sides: int = 12,
        y_scale: float = 0.92,
        z_scale: float = 1.0,
        center_offset_x: float = 0.0,
    ) -> None:
        center = (x + center_offset_x, 0.0, 0.0)
        n = (1.0 if normal_x > 0 else -1.0, 0.0, 0.0)
        for i in range(sides):
            a0 = (2.0 * math.pi * i) / sides
            a1 = (2.0 * math.pi * ((i + 1) % sides)) / sides
            p0 = (x, r * math.sin(a0) * y_scale, r * math.cos(a0) * z_scale)
            p1 = (x, r * math.sin(a1) * y_scale, r * math.cos(a1) * z_scale)
            if normal_x > 0:
                self.add_tri(center, p0, p1, n, n, n)
            else:
                self.add_tri(center, p1, p0, n, n, n)

    def add_box(
        self,
        cx: float,
        cy: float,
        cz: float,
        sx: float,
        sy: float,
        sz: float,
    ) -> None:
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        x0, x1 = cx - hx, cx + hx
        y0, y1 = cy - hy, cy + hy
        z0, z1 = cz - hz, cz + hz
        # +X
        self.add_quad((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1))
        # -X
        self.add_quad((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0))
        # +Y
        self.add_quad((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0))
        # -Y
        self.add_quad((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))
        # +Z
        self.add_quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))
        # -Z
        self.add_quad((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0))

    def add_octahedron(self, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float) -> None:
        px = (cx + rx, cy, cz)
        nx = (cx - rx, cy, cz)
        py = (cx, cy + ry, cz)
        ny = (cx, cy - ry, cz)
        pz = (cx, cy, cz + rz)
        nz = (cx, cy, cz - rz)
        for a, b, c in [
            (py, pz, px), (py, px, nz), (py, nz, nx), (py, nx, pz),
            (ny, px, pz), (ny, nz, px), (ny, nx, nz), (ny, pz, nx),
        ]:
            self.add_tri(a, b, c)


def build_escape_pod() -> list[MeshBucket]:
    # Materials:
    # 0 = hull_ceramic (off-white thermal hull)
    # 1 = rescue_orange (high-vis international rescue stripes)
    # 2 = dark_titanium (nosecap, ribs, aft thruster cluster, radial stabilizer fins)
    # 3 = canopy_glass (armored dorsal observation viewport)
    # 4 = beacon_amber (emissive dorsal distress transponder)
    m_hull = MeshBucket(0)
    m_orange = MeshBucket(1)
    m_dark = MeshBucket(2)
    m_canopy = MeshBucket(3)
    m_beacon = MeshBucket(4)

    sides = 12

    # Main pressure-capsule profile along X in [-0.50, +0.50]:
    # Aft thruster shroud (dark titanium)
    m_dark.add_cap(-0.46, 0.165, -1.0, sides)
    m_dark.add_ring_band(-0.46, 0.165, -0.36, 0.215, sides)

    # Aft rescue-orange band
    m_orange.add_ring_band(-0.36, 0.215, -0.24, 0.238, sides)

    # Central ceramic thermal pressure hull
    m_hull.add_ring_band(-0.24, 0.238, 0.14, 0.242, sides)

    # Forward rescue-orange band
    m_orange.add_ring_band(0.14, 0.242, 0.25, 0.218, sides)

    # Forward ceramic nose taper
    m_hull.add_ring_band(0.25, 0.218, 0.40, 0.148, sides)

    # Armored ablative nose heatshield cap (dark titanium)
    m_dark.add_ring_band(0.40, 0.148, 0.48, 0.082, sides)
    m_dark.add_cap(0.48, 0.082, 1.0, sides, center_offset_x=0.02)

    # 3 recessed aft vernier thruster bells (dark titanium)
    for ang_deg in (90.0, 210.0, 330.0):
        rad = math.radians(ang_deg)
        ty = 0.085 * math.sin(rad)
        tz = 0.085 * math.cos(rad)
        m_dark.add_box(-0.48, ty, tz, 0.055, 0.068, 0.068)

    # 4 stubby radial aft stabilizer / retro-thruster fins (dark titanium)
    # Placed at diagonal 45/135/225/315 deg so they read cleanly from dorsal, side, and rolled angles
    for ang_deg in (45.0, 135.0, 225.0, 315.0):
        rad = math.radians(ang_deg)
        sy = math.sin(rad)
        sz = math.cos(rad)
        py = -sz
        pz = sy
        t = 0.020
        r_in = 0.185
        r_out = 0.305
        x_aft = -0.43
        x_fore = -0.18
        x_tip_fore = -0.27

        def pt(x: float, r: float, side: float) -> tuple[float, float, float]:
            return (x, sy * r + py * side * t, sz * r + pz * side * t)

        # Two side faces + outer/leading/trailing edges
        m_dark.add_quad(pt(x_aft, r_in, 1), pt(x_aft, r_out, 1), pt(x_tip_fore, r_out, 1), pt(x_fore, r_in, 1))
        m_dark.add_quad(pt(x_fore, r_in, -1), pt(x_tip_fore, r_out, -1), pt(x_aft, r_out, -1), pt(x_aft, r_in, -1))
        m_dark.add_quad(pt(x_aft, r_out, -1), pt(x_tip_fore, r_out, -1), pt(x_tip_fore, r_out, 1), pt(x_aft, r_out, 1))
        m_dark.add_quad(pt(x_tip_fore, r_out, -1), pt(x_fore, r_in, -1), pt(x_fore, r_in, 1), pt(x_tip_fore, r_out, 1))
        m_dark.add_quad(pt(x_aft, r_in, -1), pt(x_aft, r_out, -1), pt(x_aft, r_out, 1), pt(x_aft, r_in, 1))

    # Dorsal structural spine rail (dark titanium)
    m_dark.add_box(-0.06, 0.228, 0.0, 0.34, 0.036, 0.072)

    # Forward dorsal armored observation canopy (tinted glass)
    m_canopy.add_box(0.16, 0.212, 0.0, 0.16, 0.056, 0.135)

    # Emissive dorsal rescue distress beacon dome (amber-gold)
    m_beacon.add_octahedron(-0.10, 0.268, 0.0, 0.052, 0.044, 0.052)

    return [m_hull, m_orange, m_dark, m_canopy, m_beacon]


def export_glb(buckets: list[MeshBucket], out_path: Path) -> None:
    # Phase 2 (Build 422): Collapse all 5 materials into 1 unified primitive using
    # COLOR_0 (linear RGB + AO=1.0), TEXCOORD_0 (0,0), and TEXCOORD_1 (metallic, roughness)
    # or (-emit_strength, 0.0) for the emissive distress beacon.
    mat_specs = [
        ((0.86, 0.89, 0.92), 0.32, 0.42, False, (0.0, 0.0, 0.0), 0.0),  # hull_ceramic
        ((0.96, 0.36, 0.06), 0.12, 0.44, False, (0.0, 0.0, 0.0), 0.0),  # rescue_orange
        ((0.20, 0.24, 0.29), 0.82, 0.34, False, (0.0, 0.0, 0.0), 0.0),  # dark_titanium
        ((0.08, 0.24, 0.34), 0.90, 0.12, False, (0.0, 0.0, 0.0), 0.0),  # canopy_glass
        ((1.00, 0.80, 0.32), 0.10, 0.25, True,  (1.0, 0.68, 0.20), 2.4),  # beacon_amber
    ]
    materials = [
        {
            "name": "UnifiedEscapePod",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                "metallicFactor": 0.35,
                "roughnessFactor": 0.42,
            },
        },
    ]

    bin_buf = bytearray()
    buffer_views: list[dict] = []
    accessors: list[dict] = []

    def append_bytes(data: bytes, target: int) -> int:
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(data)
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(data),
            "target": target,
        })
        return bv_idx

    pos_bytes = bytearray()
    norm_bytes = bytearray()
    uv0_bytes = bytearray()
    uv1_bytes = bytearray()
    col_bytes = bytearray()
    idx_bytes = bytearray()
    min_v = [float("inf")] * 3
    max_v = [float("-inf")] * 3
    v_count = 0
    total_tris = 0

    for b in buckets:
        if not b.indices:
            continue
        base_rgb, metallic, roughness, is_emit, emit_rgb, emit_str = mat_specs[b.mat_idx]
        rgba = (emit_rgb[0], emit_rgb[1], emit_rgb[2], 1.0) if is_emit else (base_rgb[0], base_rgb[1], base_rgb[2], 1.0)
        uv1 = (-emit_str, 0.0) if is_emit else (metallic, roughness)
        v_base = v_count
        for p in b.positions:
            pos_bytes.extend(struct.pack("<3f", p[0], p[1], p[2]))
            uv0_bytes.extend(struct.pack("<2f", 0.0, 0.0))
            uv1_bytes.extend(struct.pack("<2f", uv1[0], uv1[1]))
            col_bytes.extend(struct.pack("<4f", rgba[0], rgba[1], rgba[2], rgba[3]))
            for k in range(3):
                if p[k] < min_v[k]:
                    min_v[k] = p[k]
                if p[k] > max_v[k]:
                    max_v[k] = p[k]
        for n in b.normals:
            norm_bytes.extend(struct.pack("<3f", n[0], n[1], n[2]))
        for idx in b.indices:
            idx_bytes.extend(struct.pack("<H", v_base + idx))
        v_count += len(b.positions)
        total_tris += len(b.indices) // 3

    pos_bv = append_bytes(bytes(pos_bytes), 34962)
    norm_bv = append_bytes(bytes(norm_bytes), 34962)
    uv0_bv = append_bytes(bytes(uv0_bytes), 34962)
    uv1_bv = append_bytes(bytes(uv1_bytes), 34962)
    col_bv = append_bytes(bytes(col_bytes), 34962)
    idx_bv = append_bytes(bytes(idx_bytes), 34963)

    pos_acc = len(accessors)
    accessors.append({
        "bufferView": pos_bv,
        "componentType": 5126,
        "count": v_count,
        "type": "VEC3",
        "min": [round(v, 6) for v in min_v],
        "max": [round(v, 6) for v in max_v],
    })
    norm_acc = len(accessors)
    accessors.append({
        "bufferView": norm_bv,
        "componentType": 5126,
        "count": v_count,
        "type": "VEC3",
    })
    uv0_acc = len(accessors)
    accessors.append({
        "bufferView": uv0_bv,
        "componentType": 5126,
        "count": v_count,
        "type": "VEC2",
    })
    uv1_acc = len(accessors)
    accessors.append({
        "bufferView": uv1_bv,
        "componentType": 5126,
        "count": v_count,
        "type": "VEC2",
    })
    col_acc = len(accessors)
    accessors.append({
        "bufferView": col_bv,
        "componentType": 5126,
        "count": v_count,
        "type": "VEC4",
    })
    idx_acc = len(accessors)
    accessors.append({
        "bufferView": idx_bv,
        "componentType": 5123,
        "count": total_tris * 3,
        "type": "SCALAR",
    })

    primitives = [{
        "attributes": {
            "POSITION": pos_acc,
            "NORMAL": norm_acc,
            "TEXCOORD_0": uv0_acc,
            "TEXCOORD_1": uv1_acc,
            "COLOR_0": col_acc,
        },
        "indices": idx_acc,
        "material": 0,
    }]

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "Honor of the Fleet Escape Pod Builder"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "EscapePod", "mesh": 0}],
        "meshes": [{"name": "EscapePodMesh", "primitives": primitives}],
        "materials": materials,
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<3I", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<2I", len(bin_buf), 0x004E4942) + bytes(bin_buf)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(header + json_chunk + bin_chunk)
    print(f"Wrote {out_path} ({total_len:,} bytes, {total_tris} triangles, {len(primitives)} primitive)")


if __name__ == "__main__":
    export_glb(build_escape_pod(), OUT_GLB)
