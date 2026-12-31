"""Build 355: Full-Fleet Real-Time 3D .glb Warship, Pirate, Merchant & Station Builder.

Builds the remaining 50/52 sculpted Honorverse 3D .glb models (skipping the 2 Build 354 pilot
models manticore/cruiser.glb and manticore/podnought.glb unless --rebuild-pilot is passed):
- 6 Major Navies x 7 classes (42 total; 40 built here):
    manticore, haven, andermani, silesia, grayson, solarian
    x {escort, cruiser, battlecruiser, waller, podnought, clac, lac}
- 4 Pirate models: pirates/{escort, cruiser, battlecruiser, station}.glb
- 2 Misc models:   misc/{merchant, platform}.glb
- 4 Station models: stations/{station, depot, shipyard, fort}.glb

Every model enforces:
- Sculpted faceted Honorverse geometry via hull_kit.py (zero Duplo blocks, zero checkerboard noise)
- Genuine per-faction silhouette & architectural differentiation
- ~55% paint / ~45% whitespace (+/- 10%) high-contrast glTF-native PBR livery
- Centered at origin, normalized X length == 1.0, standard glTF 2.0 Y-up export

Run via:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/build_all_ships_glb.py
"""

import math
import os
import sys
import json

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import hull_kit as hk

MODELS_ROOT = os.path.join(REPO_ROOT, "assets", "ship_models")

# Per-faction architectural DNA (silhouette, hull sides, chine sharpness, intro-painting style)
FACTION_ARCH = {
    "manticore": {
        "n_sides": 14,
        "beam_scale": 1.00,
        "depth_scale": 0.98,
        "bow_flare": 1.18,
        "aft_flare": 0.92,
        "chine_flat": 0.16,
        "ridge": 0.05,
        "style": "royal_sleek",
    },
    "haven": {
        "n_sides": 8,
        "beam_scale": 1.14,
        "depth_scale": 1.08,
        "bow_flare": 1.08,
        "aft_flare": 1.06,
        "chine_flat": 0.26,
        "ridge": 0.02,
        "style": "republican_heavy",
    },
    "andermani": {
        "n_sides": 14,
        "beam_scale": 0.98,
        "depth_scale": 0.96,
        "bow_flare": 1.24,
        "aft_flare": 0.86,
        "chine_flat": 0.10,
        "ridge": 0.03,
        "style": "imperial_angular",
    },
    "silesia": {
        "n_sides": 8,
        "beam_scale": 1.08,
        "depth_scale": 1.00,
        "bow_flare": 0.82,
        "aft_flare": 1.02,
        "chine_flat": 0.24,
        "ridge": 0.04,
        "style": "frontier_modular",
    },
    "grayson": {
        "n_sides": 10,
        "beam_scale": 1.12,
        "depth_scale": 1.02,
        "bow_flare": 1.18,
        "aft_flare": 0.98,
        "chine_flat": 0.28,
        "ridge": 0.06,
        "style": "steadholder_shielded",
    },
    "solarian": {
        "n_sides": 16,
        "beam_scale": 0.88,
        "depth_scale": 0.88,
        "bow_flare": 0.92,
        "aft_flare": 1.02,
        "chine_flat": 0.10,
        "ridge": 0.07,
        "style": "league_ceremonial",
    },
    "pirates": {
        "n_sides": 8,
        "beam_scale": 1.04,
        "depth_scale": 0.98,
        "bow_flare": 0.92,
        "aft_flare": 1.06,
        "chine_flat": 0.24,
        "ridge": 0.03,
        "style": "corsair_kitbash",
    },
}

# Per-class proportion & feature blueprint
CLASS_SPECS = {
    "escort": {
        "ry_mid": 0.36, "rz_mid": 0.28,
        "ry_bow": 0.60, "rz_bow": 0.42,
        "ry_aft": 0.54, "rz_aft": 0.39,
        "casemates": 3, "impeller_pairs": 1, "turrets": 2,
        "citadel_scale": 0.76, "fin_span": 0.32,
    },
    "cruiser": {
        "ry_mid": 0.45, "rz_mid": 0.35,
        "ry_bow": 0.78, "rz_bow": 0.52,
        "ry_aft": 0.69, "rz_aft": 0.48,
        "casemates": 4, "impeller_pairs": 2, "turrets": 2,
        "citadel_scale": 0.90, "fin_span": 0.36,
    },
    "battlecruiser": {
        "ry_mid": 0.50, "rz_mid": 0.39,
        "ry_bow": 0.89, "rz_bow": 0.60,
        "ry_aft": 0.78, "rz_aft": 0.54,
        "casemates": 5, "impeller_pairs": 2, "turrets": 3,
        "citadel_scale": 0.98, "fin_span": 0.40,
    },
    "waller": {
        "ry_mid": 0.67, "rz_mid": 0.52,
        "ry_bow": 1.06, "rz_bow": 0.74,
        "ry_aft": 0.96, "rz_aft": 0.68,
        "casemates": 6, "impeller_pairs": 2, "turrets": 4,
        "citadel_scale": 1.14, "fin_span": 0.42,
    },
    "podnought": {
        "ry_mid": 0.66, "rz_mid": 0.50,
        "ry_bow": 1.07, "rz_bow": 0.74,
        "ry_aft": 0.94, "rz_aft": 0.67,
        "casemates": 5, "impeller_pairs": 2, "turrets": 4,
        "citadel_scale": 1.10, "fin_span": 0.42,
    },
    "clac": {
        "ry_mid": 0.76, "rz_mid": 0.58,
        "ry_bow": 1.02, "rz_bow": 0.72,
        "ry_aft": 0.98, "rz_aft": 0.70,
        "casemates": 4, "impeller_pairs": 2, "turrets": 3,
        "citadel_scale": 1.06, "fin_span": 0.38,
    },
    "lac": {
        "ry_mid": 0.62, "rz_mid": 0.36,
        "ry_bow": 0.72, "rz_bow": 0.40,
        "ry_aft": 0.86, "rz_aft": 0.46,
        "casemates": 0, "impeller_pairs": 1, "turrets": 1,
        "citadel_scale": 0.55, "fin_span": 0.55,
    },
}


# ---------- Standard Warship Builder (Escort, Cruiser, BC, Waller, Podnought, CLAC) ----------

def build_lac(faction_key):
    """Builds a sleek faction-specific Light Attack Craft (LAC) — agile wedge/dart gunboat."""
    hk.reset_scene()
    pal = hk.build_faction_palette(faction_key)
    arch = FACTION_ARCH[faction_key]
    style = arch["style"]
    n = 10 if arch["n_sides"] >= 10 else 8
    bs = arch["beam_scale"]
    ds = arch["depth_scale"]

    stations = [
        {"x": -3.20, "profile": hk.chamfered_ring_profile(n, 0.46 * bs, 0.28 * ds, 0.16), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
        {"x": -2.70, "profile": hk.chamfered_ring_profile(n, 0.82 * bs, 0.44 * ds, 0.20, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -1.75, "profile": hk.chamfered_ring_profile(n, 0.94 * bs, 0.48 * ds, 0.20, 0.05), "band_mat": "paint_primary", "dorsal_mat": "paint_primary"},
        {"x": -1.20, "profile": hk.chamfered_ring_profile(n, 0.84 * bs, 0.44 * ds, 0.18, 0.04), "band_mat": "gold"},
        {"x": -1.02, "profile": hk.chamfered_ring_profile(n, 0.80 * bs, 0.43 * ds, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        {"x": 0.20,  "profile": hk.chamfered_ring_profile(n, 0.72 * bs, 0.39 * ds, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": 1.45,  "profile": hk.chamfered_ring_profile(n, 0.62 * bs, 0.34 * ds, 0.16, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": 2.15,  "profile": hk.chamfered_ring_profile(n, 0.56 * bs, 0.30 * ds, 0.16, 0.03), "band_mat": "paint_primary", "dorsal_mat": "paint_accent"},
        {"x": 2.85,  "profile": hk.chamfered_ring_profile(n, 0.32 * bs, 0.19 * ds, 0.12), "band_mat": "paint_primary"},
        {"x": 3.30,  "profile": hk.chamfered_ring_profile(n, 0.14 * bs, 0.10 * ds, 0.10), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
    ]
    hk.create_lofted_mesh(f"{faction_key}_LAC_Hull", stations, pal, cap_ends=True, smooth_angle_deg=30.0)

    hk.create_recessed_impeller_ring("LAC_Imp_Aft", -2.18, 0.18, 0.90 * bs, 0.47 * ds, pal, n_sides=n)
    hk.create_recessed_impeller_ring("LAC_Imp_Fwd", 1.80, 0.14, 0.60 * bs, 0.33 * ds, pal, n_sides=n)

    hk.create_beveled_armor_module(
        "LAC_Cockpit_Base",
        center=(0.15, 0.0, 0.44 * ds),
        size=(2.20, 0.46 * bs, 0.18 * ds),
        mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
        bevel_width=0.025, taper_top=0.68, taper_bow=0.62,
    )
    hk.create_beveled_armor_module(
        "LAC_Cockpit_Canopy",
        center=(0.75, 0.0, 0.54 * ds),
        size=(0.78, 0.28 * bs, 0.11 * ds),
        mat_top="emit_bridge", mat_side="gunmetal", mat_slots=pal,
        bevel_width=0.014, taper_top=0.72, taper_bow=0.65,
    )
    hk.create_beveled_armor_module(
        "LAC_SpinalLance",
        center=(2.60, 0.0, 0.0),
        size=(1.65, 0.16 * bs, 0.14 * ds),
        mat_top="gunmetal", mat_side="paint_secondary", mat_slots=pal,
        bevel_width=0.015, taper_top=0.80, taper_bow=0.72,
    )

    wing_span = 0.88 if style in ("royal_sleek", "imperial_angular", "league_ceremonial") else 0.72
    hk.create_swept_fin("LAC_DeltaWing", -2.45, 0.65, 0.72 * bs, 0.0, wing_span, 0.0, 0.09, "paint_primary", pal, mirror_y=True, mirror_z=False)
    hk.create_swept_fin("LAC_TailFin", -2.85, -1.45, 0.0, 0.38 * ds, 0.0, 0.42, 0.07, "hull_white", pal, mirror_y=False, mirror_z=True)

    for ys in (-1.0, 1.0):
        hk.create_beveled_armor_module(
            f"LAC_WeaponPod_{int(ys)}",
            center=(-0.35, ys * (0.98 * bs), -0.02),
            size=(1.70, 0.24 * bs, 0.20 * ds),
            mat_top="hull_white", mat_side="paint_secondary", mat_slots=pal,
            bevel_width=0.020, taper_top=0.76, taper_bow=0.70,
        )

    # Twin compact stern thruster pods on LAC
    hk.create_thruster_pod_cluster(
        "LAC_Thrusters", -3.00, 0.52, 0.20 * bs,
        [(-0.24 * bs, 0.0), (0.24 * bs, 0.0)],
        "paint_secondary", "emit_thruster", pal, n_sides=8,
    )
    hk.create_nav_running_lights(
        "LAC_Nav", x_wing=-1.25, y_wing=0.72 * bs + wing_span * 0.88, z_wing=0.05,
        x_dorsal=-1.95, z_dorsal=0.46 * ds + 0.34, mat_slots=pal, size=0.048,
    )

    out_path = os.path.join(MODELS_ROOT, faction_key, "lac.glb")
    return hk.finalize_and_export_glb(out_path, ship_name=f"{faction_key.upper()}_LAC")


def build_warship(faction_key, tier_key):
    """Builds an intro-painting-faithful Honorverse warship (escort..clac) per faction."""
    if tier_key == "lac":
        return build_lac(faction_key)

    hk.reset_scene()
    pal = hk.build_faction_palette(faction_key)
    arch = FACTION_ARCH[faction_key]
    spec = CLASS_SPECS[tier_key]
    style = arch["style"]

    n = arch["n_sides"]
    bs = arch["beam_scale"]
    ds = arch["depth_scale"]
    bf = arch["bow_flare"]
    af = arch["aft_flare"]
    cf = arch["chine_flat"]
    rd = arch["ridge"]

    ry_mid = spec["ry_mid"] * bs
    rz_mid = spec["rz_mid"] * ds
    ry_bow = spec["ry_bow"] * bs * bf
    rz_bow = spec["rz_bow"] * ds * (0.5 + 0.5 * bf)
    ry_aft = spec["ry_aft"] * bs * af
    rz_aft = spec["rz_aft"] * ds * (0.5 + 0.5 * af)

    mid_flank = "hull_white" if style in ("league_ceremonial", "republican_heavy") else "hull_pearl"

    # ---------- Faction-Specific Lofted Hull Profile (matching assets/intro/*.webp) ----------
    if style == "frontier_modular":
        # Silesia: angular weathered bronze-olive wedge hull with beveled flat-nose prow (no round hammerhead)
        stations = [
            {"x": -4.85, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.62, rz_aft * 0.56, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
            {"x": -4.45, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.94, rz_aft * 0.86, cf), "band_mat": "paint_secondary"},
            {"x": -3.65, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.02, rz_aft * 0.94, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": -2.95, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.12, rz_mid * 1.06, cf, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": -1.65, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.08, rz_mid * 1.04, cf, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": -0.20, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.04, rz_mid * 1.02, cf, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 1.35,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.98, rz_mid * 0.98, cf, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 2.45,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.92, rz_mid * 0.92, cf, rd), "band_mat": "gold"},
            {"x": 2.58,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.90, rz_mid * 0.90, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 3.75,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.84, rz_bow * 0.82, cf, rd), "band_mat": "paint_primary", "dorsal_mat": "paint_accent"},
            {"x": 4.65,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.62, rz_bow * 0.60, cf), "band_mat": "paint_secondary", "dorsal_mat": "hull_white"},
            {"x": 5.15,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.44, rz_bow * 0.42, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    elif style == "imperial_angular":
        # Andermani: sleek cylindrical/oval Prussian steel-grey fuselage + broad rounded pill hammerhead bow
        stations = [
            {"x": -4.90, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.34, rz_aft * 0.34, 0.08), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
            {"x": -4.45, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.68, rz_aft * 0.66, 0.08), "band_mat": "paint_primary"},
            {"x": -3.65, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.86, rz_aft * 0.84, 0.10), "band_mat": "paint_primary", "flank_mat": "hull_pearl"},
            {"x": -3.05, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.04, rz_mid * 1.02, 0.10), "band_mat": "gold"},
            {"x": -2.95, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.00, rz_mid * 1.00, 0.10), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": -1.45, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, 0.10), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 0.45,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, 0.10), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 2.35,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.00, rz_mid * 0.98, 0.10), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 2.95,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.72, rz_bow * 0.74, 0.10), "band_mat": "gold"},
            {"x": 3.08,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.86, rz_bow * 0.78, 0.10), "band_mat": "paint_primary", "chine_mat": "paint_accent"},
            {"x": 3.70,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.14, rz_bow * 0.84, 0.10), "band_mat": "paint_primary", "chine_mat": "paint_accent"},
            {"x": 4.35,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.12, rz_bow * 0.80, 0.10), "band_mat": "paint_primary", "dorsal_mat": "paint_primary"},
            {"x": 4.85,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.78, rz_bow * 0.54, 0.08), "band_mat": "hull_white"},
            {"x": 5.18,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.36, rz_bow * 0.24, 0.06), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    elif style == "republican_heavy":
        # Haven: brutalist industrial armored box-hull with bold crimson transverse bands
        stations = [
            {"x": -4.88, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.56, rz_aft * 0.54, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
            {"x": -4.45, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.92, rz_aft * 0.90, cf), "band_mat": "paint_secondary"},
            {"x": -3.65, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.00, rz_aft * 0.98, cf), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": -3.15, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.14, rz_mid * 1.10, cf), "band_mat": "hull_white"},
            {"x": -2.35, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, cf), "band_mat": "paint_primary"},
            {"x": -1.85, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, cf), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": -0.55, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.04, rz_mid * 1.02, cf), "band_mat": "paint_primary"},
            {"x": -0.05, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.04, rz_mid * 1.02, cf), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 1.35,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, cf), "band_mat": "paint_primary"},
            {"x": 1.85,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.00, cf), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 2.95,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.84, rz_bow * 0.86, cf), "band_mat": "paint_secondary"},
            {"x": 3.55,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.02, rz_bow * 0.96, cf), "band_mat": "hull_white", "dorsal_mat": "hull_white", "flank_mat": "paint_primary"},
            {"x": 4.45,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.04, rz_bow * 0.94, cf), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 4.95,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.72, rz_bow * 0.66, cf), "band_mat": "paint_secondary"},
            {"x": 5.20,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.42, rz_bow * 0.38, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    elif style == "steadholder_shielded":
        # Grayson: wider armored double-chine hull + broad faceted prow shield to blunt ram-nose
        stations = [
            {"x": -4.85, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.58, rz_aft * 0.54, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
            {"x": -4.45, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.94, rz_aft * 0.88, cf), "band_mat": "paint_secondary"},
            {"x": -3.70, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.06, rz_aft * 0.96, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": -3.05, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.16, rz_mid * 1.04, cf, rd), "band_mat": "gold"},
            {"x": -2.92, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.12, rz_mid * 1.02, cf, rd), "band_mat": "hull_white", "flank_mat": "paint_primary"},
            {"x": -1.55, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.18, rz_mid * 1.06, cf * 1.1, rd), "band_mat": "hull_white", "flank_mat": "paint_secondary", "chine_mat": "paint_primary"},
            {"x": 0.15,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.20, rz_mid * 1.06, cf * 1.1, rd), "band_mat": "hull_white", "flank_mat": "paint_secondary", "chine_mat": "paint_primary"},
            {"x": 1.65,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.14, rz_mid * 1.04, cf * 1.1, rd), "band_mat": "hull_white", "flank_mat": "paint_primary"},
            {"x": 2.65,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.88, rz_bow * 0.86, cf, rd), "band_mat": "gold"},
            {"x": 2.82,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.06, rz_bow * 0.96, cf * 1.1, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 3.70,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.18, rz_bow * 1.02, cf * 1.15, rd * 1.2), "band_mat": "paint_primary", "dorsal_mat": "hull_white", "chine_mat": "paint_secondary"},
            {"x": 4.45,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.96, rz_bow * 0.82, cf, rd), "band_mat": "paint_secondary", "dorsal_mat": "paint_primary"},
            {"x": 4.96,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.62, rz_bow * 0.54, cf), "band_mat": "hull_pearl"},
            {"x": 5.20,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.44, rz_bow * 0.38, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    elif style == "league_ceremonial":
        # Solarian: elongated cathedral-white needle-spindle (+5.55) with slim waist & ceremonial collars
        stations = [
            {"x": -4.92, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.40, rz_aft * 0.40, 0.08), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
            {"x": -4.55, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.82, rz_aft * 0.80, 0.10, rd), "band_mat": "paint_primary"},
            {"x": -3.80, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.04, rz_aft * 0.98, 0.10, rd * 1.2), "band_mat": "hull_white", "chine_mat": "paint_primary"},
            {"x": -3.28, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.96, rz_aft * 0.92, 0.10, rd), "band_mat": "gold"},
            {"x": -3.14, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.98, rz_mid * 0.96, 0.10, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": -1.75, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.90, rz_mid * 0.90, 0.10, rd), "band_mat": "hull_white", "flank_mat": "hull_white"},
            {"x": 0.00,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.88, rz_mid * 0.88, 0.10, rd), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
            {"x": 1.65,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.92, rz_mid * 0.90, 0.10, rd), "band_mat": "hull_white", "flank_mat": "hull_white"},
            {"x": 2.75,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.84, rz_bow * 0.82, 0.10, rd), "band_mat": "gold"},
            {"x": 2.92,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.90, rz_bow * 0.86, 0.10, rd), "band_mat": "hull_white", "chine_mat": "paint_primary"},
            {"x": 3.65,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.94, rz_bow * 0.86, 0.10, rd * 1.2), "band_mat": "hull_white", "dorsal_mat": "paint_primary"},
            {"x": 4.45,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.64, rz_bow * 0.58, 0.08, rd), "band_mat": "paint_primary", "dorsal_mat": "hull_white"},
            {"x": 5.05,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.34, rz_bow * 0.30, 0.06, rd * 0.5), "band_mat": "hull_white"},
            {"x": 5.55,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.11, rz_bow * 0.10, 0.04), "band_mat": "gold", "cap_mat": "gunmetal"},
        ]
    elif style == "corsair_kitbash":
        # Pirates: converted freighter recessed waist with mismatched rust, primer, and raw steel plates
        stations = [
            {"x": -4.85, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.58, rz_aft * 0.52, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
            {"x": -4.40, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.02, rz_aft * 0.92, cf), "band_mat": "paint_secondary"},
            {"x": -3.55, "profile": hk.chamfered_ring_profile(n, ry_aft * 1.08, rz_aft * 0.96, cf), "band_mat": "paint_primary", "flank_mat": "hull_pearl"},
            {"x": -2.85, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.84, rz_mid * 0.80, cf), "band_mat": "paint_secondary"},
            {"x": -1.80, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.82, rz_mid * 0.78, cf), "band_mat": "hull_pearl", "dorsal_mat": "paint_primary"},
            {"x": -0.60, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.86, rz_mid * 0.82, cf), "band_mat": "paint_primary", "flank_mat": "paint_secondary"},
            {"x": 0.65,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.84, rz_mid * 0.80, cf), "band_mat": "hull_white", "chine_mat": "paint_primary"},
            {"x": 1.95,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.86, rz_mid * 0.82, cf), "band_mat": "paint_secondary", "dorsal_mat": "hull_pearl"},
            {"x": 2.95,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.98, rz_bow * 0.88, cf), "band_mat": "paint_primary", "dorsal_mat": "paint_secondary"},
            {"x": 3.85,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.96, rz_bow * 0.86, cf), "band_mat": "hull_pearl", "flank_mat": "paint_primary"},
            {"x": 4.65,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.68, rz_bow * 0.60, cf), "band_mat": "paint_secondary"},
            {"x": 5.10,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.42, rz_bow * 0.36, cf), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    else:
        # Manticore (flared cruciform diamond bow)
        stations = [
            {"x": -4.85, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.46, rz_aft * 0.46, cf * 0.8), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
            {"x": -4.50, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.76, rz_aft * 0.74, cf), "band_mat": "paint_secondary"},
            {"x": -4.05, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.96, rz_aft * 0.94, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": -3.55, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.98, rz_aft * 0.96, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": -3.22, "profile": hk.chamfered_ring_profile(n, ry_aft * 0.84, rz_aft * 0.84, cf, rd * 0.8), "band_mat": "hull_white"},
            {"x": -3.02, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.12, rz_mid * 1.10, cf * 0.9, rd * 0.7), "band_mat": "gold"},
            {"x": -2.92, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.06, rz_mid * 1.04, cf * 0.9, rd * 0.7), "band_mat": "hull_white"},
            {"x": -2.30, "profile": hk.chamfered_ring_profile(n, ry_mid * 0.96, rz_mid * 0.96, cf, rd * 0.8), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": -1.35, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.00, rz_mid * 1.00, cf, rd), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": -0.35, "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.02, cf, rd), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": 0.65,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.02, rz_mid * 1.02, cf, rd), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": 1.65,  "profile": hk.chamfered_ring_profile(n, ry_mid * 1.00, rz_mid * 1.00, cf, rd), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": 2.45,  "profile": hk.chamfered_ring_profile(n, ry_mid * 0.99, rz_mid * 0.99, cf, rd * 0.8), "band_mat": "hull_white", "flank_mat": mid_flank},
            {"x": 2.98,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.76, rz_bow * 0.78, cf, rd * 0.8), "band_mat": "gold"},
            {"x": 3.08,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.84, rz_bow * 0.82, cf, rd), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 3.65,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.02, rz_bow * 0.96, cf * 1.1, rd * 1.2), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 4.22,  "profile": hk.chamfered_ring_profile(n, ry_bow * 1.00, rz_bow * 0.94, cf * 1.1, rd * 1.2), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
            {"x": 4.68,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.72, rz_bow * 0.70, cf, rd), "band_mat": "paint_primary", "dorsal_mat": "paint_accent"},
            {"x": 5.00,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.42, rz_bow * 0.42, cf * 0.8, rd * 0.5), "band_mat": "hull_white"},
            {"x": 5.28,  "profile": hk.chamfered_ring_profile(n, ry_bow * 0.18, rz_bow * 0.18, cf * 0.6), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
        ]
    hk.create_lofted_mesh(f"{faction_key}_{tier_key}_Hull", stations, pal, cap_ends=True, smooth_angle_deg=30.0)

    # Recessed glowing impeller emitter rings fore & aft (Andermani uses open annular shroud aft!)
    if style == "imperial_angular":
        hk.create_recessed_impeller_ring("Imp_Fwd1", 3.45, 0.12, ry_bow * 1.04, rz_bow * 0.82, pal, n_sides=n)
        if spec["impeller_pairs"] >= 2:
            hk.create_recessed_impeller_ring("Imp_Fwd2", 3.96, 0.12, ry_bow * 1.14, rz_bow * 0.84, pal, n_sides=n)
        # Iconic Andermani open circular stern impeller shroud framing the rear drive core
        hk.create_open_annular_shroud(
            "IAN_SternShroud", x_center=-4.28, width=0.52,
            outer_ry=ry_aft * 1.44, outer_rz=rz_aft * 1.44, thickness=0.17,
            mat_ring="paint_primary", mat_trim="gold", mat_glow="emit_impeller",
            mat_slots=pal, n_seg=16,
        )
    elif style == "frontier_modular":
        hk.create_recessed_impeller_ring("Imp_Fwd1", 3.25, 0.13, ry_bow * 0.88, rz_bow * 0.86, pal, n_sides=n)
        hk.create_recessed_impeller_ring("Imp_Aft1", -3.95, 0.13, ry_aft * 0.99, rz_aft * 0.92, pal, n_sides=n)
    else:
        if spec["impeller_pairs"] >= 2:
            hk.create_recessed_impeller_ring("Imp_Fwd1", 3.45, 0.13, ry_bow * 0.98, rz_bow * 0.94, pal, n_sides=n)
            hk.create_recessed_impeller_ring("Imp_Fwd2", 3.95, 0.13, ry_bow * 1.02, rz_bow * 0.96, pal, n_sides=n)
            hk.create_recessed_impeller_ring("Imp_Aft1", -3.65, 0.13, ry_aft * 0.98, rz_aft * 0.96, pal, n_sides=n)
            hk.create_recessed_impeller_ring("Imp_Aft2", -4.15, 0.13, ry_aft * 0.94, rz_aft * 0.92, pal, n_sides=n)
        else:
            hk.create_recessed_impeller_ring("Imp_Fwd1", 3.72, 0.14, ry_bow * 1.00, rz_bow * 0.95, pal, n_sides=n)
            hk.create_recessed_impeller_ring("Imp_Aft1", -3.90, 0.14, ry_aft * 0.96, rz_aft * 0.94, pal, n_sides=n)

    # ---------- Faction-Specific Stern Thruster Pod Clusters (matching intro paintings) ----------
    if style == "frontier_modular" or style == "corsair_kitbash":
        # Silesia / Pirates: twin large side-by-side glowing amber-orange stern thruster bells
        pr = max(0.18, ry_aft * 0.34)
        hk.create_thruster_pod_cluster(
            "TwinSternBells", -4.65, 0.72, pr,
            [(-ry_aft * 0.44, 0.0), (ry_aft * 0.44, 0.0)],
            "paint_secondary", "emit_thruster", pal, n_sides=10,
        )
    elif style == "republican_heavy":
        # Haven: clustered industrial glowing orange-amber stern thruster nozzles (2x2 or 3x2)
        pr = max(0.14, ry_aft * 0.24)
        if tier_key in ("waller", "podnought", "clac"):
            offs = [
                (-ry_aft * 0.48,  rz_aft * 0.30), (0.0,  rz_aft * 0.34), (ry_aft * 0.48,  rz_aft * 0.30),
                (-ry_aft * 0.48, -rz_aft * 0.30), (0.0, -rz_aft * 0.34), (ry_aft * 0.48, -rz_aft * 0.30),
            ]
        else:
            offs = [
                (-ry_aft * 0.36,  rz_aft * 0.28), (ry_aft * 0.36,  rz_aft * 0.28),
                (-ry_aft * 0.36, -rz_aft * 0.28), (ry_aft * 0.36, -rz_aft * 0.28),
            ]
        hk.create_thruster_pod_cluster(
            "HavenSternCluster", -4.65, 0.68, pr, offs,
            "paint_secondary", "emit_thruster", pal, n_sides=8,
        )
    elif style != "imperial_angular":
        # Manticore / Grayson / Solarian: 2x2 cluster of 4 cylindrical rear thruster pods (intro painting!)
        pr = max(0.14, ry_aft * 0.25)
        offs = [
            (-ry_aft * 0.38,  rz_aft * 0.30), (ry_aft * 0.38,  rz_aft * 0.30),
            (-ry_aft * 0.38, -rz_aft * 0.30), (ry_aft * 0.38, -rz_aft * 0.30),
        ]
        hk.create_thruster_pod_cluster(
            "SternPodCluster", -4.62, 0.72, pr, offs,
            "paint_secondary", "emit_thruster", pal, n_sides=12,
        )

    # Midship structural hull-section seam rings
    for sx in (-1.45, 0.55):
        hk.create_recessed_impeller_ring(
            f"HullSeam_{sx:+.1f}", sx, 0.036, ry_mid * 1.01, rz_mid * 1.01, pal,
            ring_mat="gunmetal", cowling_mat="hull_pearl", n_sides=n,
        )

    # ---------- Class-Specific Midship Superstructure ----------
    if tier_key == "podnought":
        # Sleek faired dorsal & ventral armored pod-bay spine (Medusa standard, zero Duplo blocks)
        for zs in (1.0, -1.0):
            tag = "D" if zs > 0 else "V"
            z_base = zs * (rz_mid * 0.96)
            for ys in (-1.0, 1.0):
                hk.create_beveled_armor_module(
                    f"PodCheek_{tag}_{int(ys)}",
                    center=(0.15, ys * (ry_mid * 0.45), z_base + zs * 0.052),
                    size=(3.90, ry_mid * 0.27, 0.105),
                    mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                    bevel_width=0.022, taper_top=0.72, taper_bow=0.88,
                )
            hk.create_beveled_armor_module(
                f"PodTrough_{tag}",
                center=(0.15, 0.0, z_base + zs * 0.024),
                size=(3.70, ry_mid * 0.52, 0.055),
                mat_top="gunmetal", mat_side="gunmetal", mat_slots=pal,
                bevel_width=0.010, taper_top=0.92, taper_bow=0.95,
            )
            for bi in range(5):
                bx = -1.25 + bi * 0.72
                for ly in (-0.115 * ry_mid, 0.115 * ry_mid):
                    hk.create_beveled_armor_module(
                        f"PodDoor_{tag}_{bi}_{int(ly*100)}",
                        center=(bx, ly, z_base + zs * 0.056),
                        size=(0.54, ry_mid * 0.20, 0.032),
                        mat_top="paint_accent", mat_side="gunmetal", mat_slots=pal,
                        bevel_width=0.009, taper_top=0.86, taper_bow=0.96,
                    )
                if bi < 4:
                    hk.create_beveled_armor_module(
                        f"PodRib_{tag}_{bi}",
                        center=(bx + 0.36, 0.0, z_base + zs * 0.068),
                        size=(0.065, ry_mid * 0.94, 0.040),
                        mat_top="hull_white", mat_side="paint_secondary", mat_slots=pal,
                        bevel_width=0.008, taper_top=0.82, taper_bow=1.0,
                    )
    elif tier_key == "clac":
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"CLAC_HangarDeck_{int(ys)}",
                center=(-0.10, ys * (ry_mid * 1.06), 0.0),
                size=(4.55, ry_mid * 0.42, rz_mid * 0.92),
                mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.032, taper_top=0.78, taper_bow=0.86,
            )
            for hi in range(3):
                hx = -1.45 + hi * 1.35
                hk.create_beveled_armor_module(
                    f"CLAC_BayGlow_{int(ys)}_{hi}",
                    center=(hx, ys * (ry_mid * 1.25), 0.0),
                    size=(0.82, 0.07, rz_mid * 0.34),
                    mat_top="emit_bridge", mat_side="emit_bridge", mat_slots=pal,
                    bevel_width=0.008, taper_top=0.92, taper_bow=0.95,
                )
        for zs in (1.0, -1.0):
            hk.create_beveled_armor_module(
                f"CLAC_FlightSpine_{int(zs)}",
                center=(0.15, 0.0, zs * (rz_mid * 1.02)),
                size=(4.10, ry_mid * 0.72, 0.14),
                mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
                bevel_width=0.025, taper_top=0.76, taper_bow=0.88,
            )
            hk.create_beveled_armor_module(
                f"CLAC_FlightStripe_{int(zs)}",
                center=(0.15, 0.0, zs * (rz_mid * 1.09)),
                size=(3.60, ry_mid * 0.18, 0.035),
                mat_top="paint_accent", mat_side="gold", mat_slots=pal,
                bevel_width=0.006, taper_top=0.88, taper_bow=0.92,
            )
    else:
        spine_w = ry_mid * (0.64 if tier_key == "waller" else 0.56)
        spine_h = 0.13 if tier_key == "waller" else 0.10
        for zs in (1.0, -1.0):
            hk.create_beveled_armor_module(
                f"SpineStrake_{int(zs)}",
                center=(0.10, 0.0, zs * (rz_mid * 1.02)),
                size=(4.15, spine_w, spine_h),
                mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.022, taper_top=0.68, taper_bow=0.84,
            )
            hk.create_beveled_armor_module(
                f"SpineTrim_{int(zs)}",
                center=(0.10, 0.0, zs * (rz_mid * 1.02 + spine_h * 0.52)),
                size=(3.55, spine_w * 0.30, 0.030),
                mat_top="hull_white", mat_side="gold", mat_slots=pal,
                bevel_width=0.006, taper_top=0.84, taper_bow=0.90,
            )
        if tier_key == "waller":
            for zs in (1.0, -1.0):
                for bx in (-0.35, 1.25):
                    hk.create_beveled_armor_module(
                        f"Waller_ArmoredDeck_{int(zs)}_{int(bx*10)}",
                        center=(bx, 0.0, zs * (rz_mid * 1.12)),
                        size=(1.15, ry_mid * 0.80, 0.12),
                        mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
                        bevel_width=0.022, taper_top=0.74, taper_bow=0.82,
                    )

    # ---------- Broadside Weapon Galleries ----------
    if tier_key != "clac":
        n_case = spec["casemates"]
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"BroadsideBelt_{int(ys)}",
                center=(0.0, ys * (ry_mid * 0.99), 0.0),
                size=(4.00, ry_mid * 0.25, rz_mid * 0.52),
                mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.020, taper_top=0.76, taper_bow=0.90,
            )
            hk.create_beveled_armor_module(
                f"WeaponTrench_{int(ys)}",
                center=(0.0, ys * (ry_mid * 1.09), 0.0),
                size=(3.60, 0.055, rz_mid * 0.22),
                mat_top="gunmetal", mat_side="gunmetal", mat_slots=pal,
                bevel_width=0.006, taper_top=0.90, taper_bow=0.95,
            )
            span = 3.10
            for wi in range(n_case):
                wx = -span * 0.5 + (span * wi / max(1, n_case - 1)) if n_case > 1 else 0.0
                hk.create_beveled_armor_module(
                    f"Casemate_{int(ys)}_{wi}",
                    center=(wx, ys * (ry_mid * 1.10), 0.0),
                    size=(0.22, 0.075, rz_mid * 0.28),
                    mat_top="hull_white", mat_side="paint_accent", mat_slots=pal,
                    bevel_width=0.011, taper_top=0.78, taper_bow=0.85,
                )

    # ---------- Faction-Specific Intro-Painting Architectural Signatures ----------
    if style == "republican_heavy":
        # Haven (assets/intro/haven.webp): wide squared T-bar rectangular hammerhead bow sponsons
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"Haven_TBarBow_{int(ys)}",
                center=(4.15, ys * (ry_bow * 0.88), 0.0),
                size=(1.35, ry_bow * 0.62, rz_bow * 0.82),
                mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
                bevel_width=0.032, taper_top=0.86, taper_bow=0.90,
            )
            hk.create_beveled_armor_module(
                f"Haven_TBarStripe_{int(ys)}",
                center=(4.18, ys * (ry_bow * 0.94), rz_bow * 0.43),
                size=(0.68, ry_bow * 0.48, 0.045),
                mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.008, taper_top=0.90, taper_bow=0.92,
            )
        for rx in (-2.60, 2.55):
            hk.create_beveled_armor_module(
                f"Haven_ArmorCollar_{int(rx*10)}",
                center=(rx, 0.0, 0.0),
                size=(0.30, ry_mid * 2.16, rz_mid * 1.88),
                mat_top="hull_white", mat_side="hull_pearl", mat_slots=pal,
                bevel_width=0.028, taper_top=0.88, taper_bow=0.92,
            )
    elif style == "imperial_angular":
        # Andermani (assets/intro/andermani.webp): recessed dark forward sensor slit + gold pinstripes
        hk.create_beveled_armor_module(
            "IAN_BowSensorSlit",
            center=(4.92, 0.0, 0.02),
            size=(0.45, ry_bow * 0.92, rz_bow * 0.24),
            mat_top="gunmetal", mat_side="gunmetal", mat_slots=pal,
            bevel_width=0.012, taper_top=0.90, taper_bow=0.85,
        )
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"IAN_GoldPinstripe_{int(ys)}",
                center=(0.0, ys * (ry_mid * 0.88), rz_mid * 0.56),
                size=(5.20, 0.055, 0.045),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.005, taper_top=0.88, taper_bow=0.92,
            )
            hk.create_beveled_armor_module(
                f"IAN_BowGoldTrim_{int(ys)}",
                center=(4.05, ys * (ry_bow * 0.72), rz_bow * 0.74),
                size=(1.25, 0.08, 0.045),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.006, taper_top=0.86, taper_bow=0.80,
            )
    elif style == "frontier_modular":
        # Silesia (assets/intro/silesia.webp): swept-back trapezoidal mid-hull wing sponsons + shoulder turrets
        hk.create_trapezoidal_wing_sponson(
            "SCN_WingSponson", x_aft=-2.45, x_fwd=1.55,
            y_root=ry_mid * 0.86, y_tip=ry_mid * 1.92,
            z_center=0.0, thickness=rz_mid * 0.52,
            mat_top="paint_primary", mat_side="hull_pearl", mat_slots=pal, mirror_y=True,
        )
        t_wing = 0.10 + 0.028 * spec["citadel_scale"]
        for ys in (-1.0, 1.0):
            hk.create_turret_barbette(
                f"SCN_WingTurret_{int(ys)}",
                (-0.45, ys * (ry_mid * 1.36), rz_mid * 0.24),
                t_wing, t_wing * 0.56, "hull_white", "gunmetal", pal,
                dir_vec=(1.0, 0.0, 0.0),
            )
            hk.create_beveled_armor_module(
                f"SCN_WingTrim_{int(ys)}",
                center=(-0.85, ys * (ry_mid * 1.56), rz_mid * 0.26),
                size=(1.40, 0.10, 0.036),
                mat_top="gold", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.006, taper_top=0.84, taper_bow=0.80,
            )
    elif style == "steadholder_shielded":
        for zs in (1.0, -1.0):
            hk.create_beveled_armor_module(
                f"GSN_BowShield_{int(zs)}",
                center=(4.05, 0.0, zs * (rz_bow * 0.92)),
                size=(1.68, ry_bow * 1.06, 0.18),
                mat_top="paint_primary", mat_side="hull_white", mat_slots=pal,
                bevel_width=0.030, taper_top=0.64, taper_bow=0.52,
            )
        # Double-chine armored side bulwarks & flanking citadel shield plates
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"GSN_DoubleChine_{int(ys)}",
                center=(-0.45, ys * (ry_mid * 1.18), 0.0),
                size=(4.60, ry_mid * 0.24, rz_mid * 0.72),
                mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.028, taper_top=0.72, taper_bow=0.84,
            )
            hk.create_beveled_armor_module(
                f"GSN_ShieldPlate_{int(ys)}",
                center=(2.45, ys * (ry_mid * 0.88), rz_mid * 0.68),
                size=(1.55, 0.16, rz_mid * 0.48),
                mat_top="hull_white", mat_side="gold", mat_slots=pal,
                bevel_width=0.018, taper_top=0.76, taper_bow=0.68,
            )
        hk.create_beveled_armor_module(
            "GSN_BowRam",
            center=(5.12, 0.0, 0.0),
            size=(0.68, ry_bow * 0.48, rz_bow * 0.34),
            mat_top="gold", mat_side="gunmetal", mat_slots=pal,
            bevel_width=0.018, taper_top=0.76, taper_bow=0.62,
        )
    elif style == "league_ceremonial":
        hk.create_gold_prow_medallion(
            "SLN_ProwCrest", x_center=3.85, z_top=rz_bow * 0.86,
            rx=0.38, ry=ry_bow * 0.34, thickness=0.065,
            mat_gold="gold", mat_trim="paint_primary", mat_slots=pal,
        )
        # 5 gilded cathedral spine arch ribs along the elongated needle fuselage
        for ri, rx in enumerate((-2.30, -1.10, 0.10, 1.30, 2.40)):
            hk.create_beveled_armor_module(
                f"SLN_GildedRib_{ri}",
                center=(rx, 0.0, rz_mid * 0.94),
                size=(0.14, ry_mid * 1.48, 0.16),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.014, taper_top=0.74, taper_bow=0.90,
            )
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"SLN_GoldStrake_{int(ys)}",
                center=(0.05, ys * (ry_mid * 0.62), rz_mid * 0.82),
                size=(4.85, 0.08, 0.05),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.007, taper_top=0.84, taper_bow=0.88,
            )
            hk.create_beveled_armor_module(
                f"SLN_BowCheek_{int(ys)}",
                center=(3.95, ys * (ry_bow * 0.66), 0.06),
                size=(1.45, ry_bow * 0.24, rz_bow * 0.30),
                mat_top="paint_primary", mat_side="paint_accent", mat_slots=pal,
                bevel_width=0.022, taper_top=0.68, taper_bow=0.58,
            )
    elif style == "corsair_kitbash":
        # Asymmetric bolted-on boxy external cargo/missile pods (port) + welded armor patches (stbd)
        for pi, px in enumerate((-1.45, 0.55)):
            hk.create_beveled_armor_module(
                f"PIR_ExtPod_{pi}",
                center=(px, ry_mid * 1.24, 0.04 * (1 if pi == 0 else -1)),
                size=(1.42, ry_mid * 0.48, rz_mid * 0.66),
                mat_top="paint_primary" if pi == 0 else "hull_pearl",
                mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.024, taper_top=0.86, taper_bow=0.92,
            )
        hk.create_beveled_armor_module(
            "PIR_WeldPatch",
            center=(-0.85, -ry_mid * 1.12, -0.04),
            size=(1.85, ry_mid * 0.30, rz_mid * 0.52),
            mat_top="hull_pearl", mat_side="paint_accent", mat_slots=pal,
            bevel_width=0.018, taper_top=0.82, taper_bow=0.84,
        )
        hk.create_beveled_armor_module(
            "PIR_HazardBar",
            center=(3.85, 0.0, rz_bow * 0.88),
            size=(0.68, ry_bow * 0.72, 0.060),
            mat_top="gold", mat_side="paint_secondary", mat_slots=pal,
            bevel_width=0.008, taper_top=0.84, taper_bow=0.78,
        )
        # Jagged kitbashed ram bumper + asymmetric radar mast
        hk.create_beveled_armor_module(
            "PIR_RamBumper",
            center=(4.95, 0.14, 0.0),
            size=(0.62, ry_bow * 0.58, rz_bow * 0.40),
            mat_top="gunmetal", mat_side="paint_primary", mat_slots=pal,
            bevel_width=0.016, taper_top=0.80, taper_bow=0.68,
            rot_euler=(0.0, 0.0, math.radians(-8.0)),
        )
        hk.create_beveled_armor_module(
            "PIR_OffsetMast",
            center=(1.25, -ry_mid * 0.52, rz_mid * 1.15),
            size=(0.14, 0.14, 0.56),
            mat_top="gunmetal", mat_side="gold", mat_slots=pal,
            bevel_width=0.008, taper_top=0.60, taper_bow=0.80,
        )
    else:
        # Manticore (assets/intro/manticore.webp): flared diamond/cruciform bow wings + ornate gold prow medallion
        hk.create_gold_prow_medallion(
            "RMN_ProwMedallion", x_center=4.12, z_top=rz_bow * 0.92,
            rx=0.44, ry=ry_bow * 0.36, thickness=0.075,
            mat_gold="gold", mat_trim="paint_primary", mat_slots=pal,
        )
        hk.create_beveled_armor_module(
            "RMN_ForecastleCowl",
            center=(3.48, 0.0, rz_bow * 0.88),
            size=(1.15, ry_bow * 0.72, 0.14),
            mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
            bevel_width=0.024, taper_top=0.70, taper_bow=0.64,
        )
        hk.create_swept_fin(
            "RMN_BowWingBlade", 3.35, 4.65, ry_bow * 0.86, 0.0,
            ry_bow * 0.46, 0.0, 0.08, "paint_primary", pal, mirror_y=True, mirror_z=False,
        )
        hk.create_swept_fin(
            "RMN_VentralKeel", 3.20, 4.60, 0.0, -rz_bow * 0.82,
            0.0, -rz_bow * 0.42, 0.07, "paint_secondary", pal, mirror_y=False, mirror_z=False,
        )
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"RMN_GoldBowTrim_{int(ys)}",
                center=(4.26, ys * (ry_bow * 0.48), rz_bow * 0.82),
                size=(0.95, 0.075, 0.042),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.006, taper_top=0.84, taper_bow=0.78,
            )

    # ---------- Stepped Aft-Dorsal Naval Conning Tower / Bridge Island (Intro Painting Silhouette!) ----------
    cs = spec["citadel_scale"]
    if style == "republican_heavy":
        tower_style = "industrial_tower"
        cit_x = -1.85
    elif style == "imperial_angular":
        tower_style = "imperial_sloped"
        cit_x = -1.75
    elif style in ("frontier_modular", "corsair_kitbash"):
        tower_style = "frontier_stepped"
        cit_x = -1.55
    else:
        tower_style = "naval_island"
        cit_x = -1.70
    cit_z = rz_mid * 1.04
    hk.create_aft_conning_tower(
        "ConningTower", x_center=cit_x, z_base=cit_z, scale=cs,
        mat_main="paint_primary", mat_trim="paint_secondary", mat_white="hull_white",
        mat_slots=pal, style=tower_style,
    )

    # ---------- Heavy Turret Barbettes ----------
    t_rad = 0.10 + 0.035 * cs
    if style == "republican_heavy":
        hk.create_turret_barbette("Turret_Fwd1", (2.85, 0.0, rz_mid * 1.08), t_rad, t_rad * 0.62, "hull_white", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
        hk.create_turret_barbette("Turret_Fwd2", (1.25, 0.0, rz_mid * 1.12), t_rad * 0.96, t_rad * 0.60, "paint_accent", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
        if spec["turrets"] >= 3:
            hk.create_turret_barbette("Turret_Mid", (-0.25, 0.0, rz_mid * 1.12), t_rad * 0.92, t_rad * 0.58, "hull_white", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
        if spec["turrets"] >= 4:
            hk.create_turret_barbette("Turret_Aft", (-3.25, 0.0, rz_aft * 0.88), t_rad * 0.92, t_rad * 0.56, "hull_white", "gunmetal", pal, dir_vec=(-1.0, 0.0, 0.0))
    else:
        hk.create_turret_barbette("Turret_Fwd", (2.65, 0.0, rz_mid * 1.08), t_rad, t_rad * 0.58, "hull_white", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
        hk.create_turret_barbette("Turret_Aft", (-3.15, 0.0, rz_aft * 0.80), t_rad * 0.92, t_rad * 0.54, "hull_white", "gunmetal", pal, dir_vec=(-1.0, 0.0, 0.0))
        if spec["turrets"] >= 3:
            hk.create_turret_barbette("Turret_MidD", (0.75, 0.0, rz_mid * 1.14), t_rad * 0.88, t_rad * 0.52, "paint_accent", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
        if spec["turrets"] >= 4:
            hk.create_turret_barbette("Turret_Port", (1.55, ry_mid * 0.72, rz_mid * 0.82), t_rad * 0.78, t_rad * 0.48, "paint_accent", "gunmetal", pal, dir_vec=(0.2, 1.0, 0.0))
            hk.create_turret_barbette("Turret_Stbd", (1.55, -ry_mid * 0.72, rz_mid * 0.82), t_rad * 0.78, t_rad * 0.48, "paint_accent", "gunmetal", pal, dir_vec=(0.2, -1.0, 0.0))

    # ---------- Swept Stabilizer & Sensor Fins ----------
    fs = spec["fin_span"]
    if style == "imperial_angular":
        hk.create_swept_fin("AftFin_Vert", -3.45, -2.75, 0.0, rz_aft * 0.84, 0.0, fs * 0.55, 0.048, "hull_white", pal, mirror_y=False, mirror_z=True)
    elif style == "frontier_modular":
        hk.create_swept_fin("AftFin_Vert", -4.25, -3.45, 0.0, rz_aft * 0.84, 0.0, fs * 0.58, 0.052, "hull_white", pal, mirror_y=False, mirror_z=True)
    else:
        hk.create_swept_fin("AftFin_Lat", -4.45, -3.50, ry_aft * 0.82, 0.0, fs, 0.0, 0.062, "paint_primary", pal, mirror_y=True, mirror_z=False)
        hk.create_swept_fin("AftFin_Vert", -4.35, -3.55, 0.0, rz_aft * 0.84, 0.0, fs * 0.65, 0.052, "hull_white", pal, mirror_y=False, mirror_z=True)
        if style not in ("royal_sleek", "republican_heavy"):
            hk.create_swept_fin("BowFin_Lat", 3.50, 4.28, ry_bow * 0.84, 0.0, fs * 0.52, 0.0, 0.048, "paint_accent", pal, mirror_y=True, mirror_z=False)

    # ---------- Scale Cues: Recessed Warm-Amber Deck Windows & Nav Running Lights ----------
    win_y = ry_mid * (1.28 if tier_key == "clac" else (1.06 if style == "corsair_kitbash" else 1.12))
    win_zs = [rz_mid * 0.40, -rz_mid * 0.40] if tier_key in ("waller", "podnought", "clac") else [rz_mid * 0.36]
    hk.create_deck_window_strips(
        "DeckWindows", x_min=-1.95, x_max=1.85, y_half=win_y, z_levels=win_zs,
        mat_slots=pal, segs=6 if tier_key in ("waller", "podnought", "clac") else 4,
        strip_h=0.026 if tier_key in ("waller", "podnought", "clac") else 0.022,
    )
    hk.create_nav_running_lights(
        "NavLights",
        x_wing=3.85 if style != "league_ceremonial" else 3.65,
        y_wing=ry_bow * (1.06 if style != "imperial_angular" else 1.12),
        z_wing=rz_bow * 0.38,
        x_dorsal=cit_x - 0.14 * cs,
        z_dorsal=cit_z + 0.62 * cs,
        mat_slots=pal,
        size=0.056 if tier_key in ("waller", "podnought", "clac") else 0.048,
    )

    out_path = os.path.join(MODELS_ROOT, faction_key, f"{tier_key}.glb")
    return hk.finalize_and_export_glb(out_path, ship_name=f"{faction_key.upper()}_{tier_key.upper()}")


# ---------- Misc: Merchant & Orbital Missile Platform ----------

def build_merchant():
    """Builds the Honorverse Commercial Freighter / Merchie (misc/merchant.glb)."""
    hk.reset_scene()
    pal = hk.build_faction_palette("merchant")
    n = 12
    stations = [
        {"x": -5.00, "profile": hk.chamfered_ring_profile(n, 0.36, 0.30, 0.16), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
        {"x": -4.60, "profile": hk.chamfered_ring_profile(n, 0.70, 0.54, 0.18), "band_mat": "paint_primary"},
        {"x": -3.85, "profile": hk.chamfered_ring_profile(n, 0.84, 0.62, 0.20), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -3.25, "profile": hk.chamfered_ring_profile(n, 0.62, 0.48, 0.18), "band_mat": "hull_white"},
        {"x": -2.75, "profile": hk.chamfered_ring_profile(n, 0.46, 0.38, 0.16), "band_mat": "hull_white"},
        {"x": 2.75,  "profile": hk.chamfered_ring_profile(n, 0.46, 0.38, 0.16), "band_mat": "hull_white"},
        {"x": 3.30,  "profile": hk.chamfered_ring_profile(n, 0.68, 0.52, 0.18), "band_mat": "gold"},
        {"x": 3.45,  "profile": hk.chamfered_ring_profile(n, 0.74, 0.56, 0.18), "band_mat": "paint_primary"},
        {"x": 4.35,  "profile": hk.chamfered_ring_profile(n, 0.78, 0.56, 0.20), "band_mat": "paint_primary", "dorsal_mat": "hull_white"},
        {"x": 4.92,  "profile": hk.chamfered_ring_profile(n, 0.44, 0.34, 0.16), "band_mat": "hull_white"},
        {"x": 5.20,  "profile": hk.chamfered_ring_profile(n, 0.20, 0.16, 0.12), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
    ]
    hk.create_lofted_mesh("Merchant_Spine", stations, pal, cap_ends=True, smooth_angle_deg=30.0)

    # Impeller rings fore & aft
    hk.create_recessed_impeller_ring("Merch_Imp_Fwd", 3.95, 0.16, 0.76, 0.56, pal, n_sides=12)
    hk.create_recessed_impeller_ring("Merch_Imp_Aft", -4.12, 0.16, 0.82, 0.60, pal, n_sides=12)

    # 4 pairs of chamfered commercial cargo pods along the spine (alternating teal / ochre / white)
    pod_mats = [("paint_primary", "paint_accent"), ("paint_secondary", "hull_white"), ("paint_primary", "hull_pearl"), ("paint_secondary", "paint_primary")]
    for i, px in enumerate((-2.05, -0.70, 0.65, 2.00)):
        mt, ms = pod_mats[i]
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"CargoPod_{i}_{int(ys)}",
                center=(px, ys * 0.74, 0.0),
                size=(1.12, 0.64, 0.72),
                mat_top=mt, mat_side=ms, mat_slots=pal,
                bevel_width=0.045, taper_top=0.90, taper_bow=0.94,
            )
        # Transverse cargo truss rib
        hk.create_beveled_armor_module(
            f"CargoTruss_{i}",
            center=(px, 0.0, 0.42),
            size=(0.16, 1.55, 0.10),
            mat_top="gunmetal", mat_side="hull_pearl", mat_slots=pal,
            bevel_width=0.010, taper_top=0.90, taper_bow=1.0,
        )

    # Forward commercial bridge deckhouse
    hk.create_beveled_armor_module(
        "Merch_Bridge",
        center=(3.75, 0.0, 0.68),
        size=(0.95, 0.52, 0.24),
        mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
        bevel_width=0.022, taper_top=0.80, taper_bow=0.78,
    )
    hk.create_beveled_armor_module(
        "Merch_Viewport",
        center=(4.18, 0.0, 0.71),
        size=(0.14, 0.34, 0.08),
        mat_top="emit_bridge", mat_side="emit_bridge", mat_slots=pal,
        bevel_width=0.005, taper_top=0.90, taper_bow=0.90,
    )
    hk.create_deck_window_strips(
        "Merch_Windows", x_min=-2.40, x_max=2.40, y_half=1.08, z_levels=[0.18],
        mat_slots=pal, segs=4, strip_h=0.028,
    )
    hk.create_nav_running_lights(
        "Merch_Nav", x_wing=4.10, y_wing=0.78, z_wing=0.22,
        x_dorsal=3.70, z_dorsal=0.84, mat_slots=pal, size=0.052,
    )

    out_path = os.path.join(MODELS_ROOT, "misc", "merchant.glb")
    return hk.finalize_and_export_glb(out_path, ship_name="MISC_MERCHANT")


def build_platform():
    """Builds the Orbital Missile Defense Platform (misc/platform.glb)."""
    hk.reset_scene()
    pal = hk.build_faction_palette("station")

    # Central octagonal armored core (axis along Z, compact silhouette)
    hk.create_beveled_armor_module(
        "Plat_Core",
        center=(0.0, 0.0, 0.0),
        size=(1.80, 1.80, 0.86),
        mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
        bevel_width=0.14, taper_top=0.82, taper_bow=1.0,
    )
    hk.create_beveled_armor_module(
        "Plat_UpperDome",
        center=(0.0, 0.0, 0.52),
        size=(1.05, 1.05, 0.30),
        mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
        bevel_width=0.08, taper_top=0.70, taper_bow=1.0,
    )
    hk.create_beveled_armor_module(
        "Plat_SensorCore",
        center=(0.0, 0.0, 0.72),
        size=(0.42, 0.42, 0.16),
        mat_top="emit_impeller", mat_side="gold", mat_slots=pal,
        bevel_width=0.03, taper_top=0.78, taper_bow=1.0,
    )

    # 4 radial armored missile launcher arms
    for ang_deg in (0, 90, 180, 270):
        rad = math.radians(ang_deg)
        cx, cy = math.cos(rad) * 1.48, math.sin(rad) * 1.48
        hk.create_beveled_armor_module(
            f"Plat_PodArm_{ang_deg}",
            center=(cx, cy, 0.0),
            size=(1.15, 0.72, 0.56),
            mat_top="paint_primary", mat_side="hull_white", mat_slots=pal,
            bevel_width=0.05, taper_top=0.80, taper_bow=0.88,
            rot_euler=(0.0, 0.0, rad),
        )
        hk.create_beveled_armor_module(
            f"Plat_LauncherFace_{ang_deg}",
            center=(math.cos(rad) * 2.02, math.sin(rad) * 2.02, 0.0),
            size=(0.14, 0.46, 0.34),
            mat_top="gunmetal", mat_side="emit_bridge", mat_slots=pal,
            bevel_width=0.015, taper_top=0.90, taper_bow=1.0,
            rot_euler=(0.0, 0.0, rad),
        )

    out_path = os.path.join(MODELS_ROOT, "misc", "platform.glb")
    return hk.finalize_and_export_glb(out_path, ship_name="MISC_PLATFORM")


# ---------- Orbital Stations (Standard Station, Depot, Shipyard, Fortress, Pirate Station) ----------

def _add_octagonal_ring(name_prefix, radius, seg_w, seg_h, z_off, mat_top, mat_side, pal, n_seg=8):
    """Creates a sleek segmented chamfered orbital habitat/docking ring."""
    chord = 2.0 * radius * math.sin(math.pi / n_seg) * 1.06
    for i in range(n_seg):
        ang = (2.0 * math.pi * i) / n_seg
        cx = math.cos(ang) * radius
        cy = math.sin(ang) * radius
        hk.create_beveled_armor_module(
            f"{name_prefix}_{i}",
            center=(cx, cy, z_off),
            size=(seg_w, chord, seg_h),
            mat_top=mat_top, mat_side=mat_side, mat_slots=pal,
            bevel_width=0.04, taper_top=0.86, taper_bow=1.0,
            rot_euler=(0.0, 0.0, ang),
        )


def build_orbital_station(kind="station"):
    """Builds stations/{station, depot, shipyard, fort}.glb or pirates/station.glb."""
    hk.reset_scene()
    is_pirate = (kind == "pirate_station")
    pal = hk.build_faction_palette("pirates" if is_pirate else "station")

    if kind == "shipyard":
        # Monumental Twin-Arm Orbital Fleet Shipyard Drydock Cradle (darkened structural steel)
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"Yard_MainArm_{int(ys)}",
                center=(0.0, ys * 1.90, 0.0),
                size=(8.20, 0.92, 0.96),
                mat_top="hull_pearl", mat_side="paint_secondary", mat_slots=pal,
                bevel_width=0.06, taper_top=0.84, taper_bow=0.96,
            )
            # Dark recessed structural gantry trough along the inner slipway face
            hk.create_beveled_armor_module(
                f"Yard_InnerTruss_{int(ys)}",
                center=(0.0, ys * 1.48, 0.0),
                size=(7.60, 0.16, 0.56),
                mat_top="gunmetal", mat_side="gunmetal", mat_slots=pal,
                bevel_width=0.02, taper_top=0.94, taper_bow=0.98,
            )
            # Illuminated internal drydock work-bay strips facing the central slipway
            hk.create_beveled_armor_module(
                f"Yard_WorkLights_{int(ys)}",
                center=(0.0, ys * 1.40, 0.0),
                size=(7.10, 0.08, 0.18),
                mat_top="emit_window", mat_side="emit_window", mat_slots=pal,
                bevel_width=0.012, taper_top=0.95, taper_bow=1.0,
            )
            # Fore & aft crane towers on each arm
            for gx in (-3.30, 0.0, 3.30):
                hk.create_beveled_armor_module(
                    f"Yard_Crane_{int(ys)}_{int(gx*10)}",
                    center=(gx, ys * 2.15, 0.62),
                    size=(0.95, 0.72, 0.44),
                    mat_top="hull_white", mat_side="gunmetal", mat_slots=pal,
                    bevel_width=0.035, taper_top=0.78, taper_bow=0.88,
                )
        # 3 overhead arched gantry bridges spanning across the slipway + aft command head
        for bx in (-3.45, -0.85, 2.35):
            hk.create_beveled_armor_module(
                f"Yard_Arch_{int(bx*10)}",
                center=(bx, 0.0, 0.78),
                size=(0.68, 4.10, 0.28),
                mat_top="hull_pearl", mat_side="gunmetal", mat_slots=pal,
                bevel_width=0.030, taper_top=0.84, taper_bow=1.0,
            )
            hk.create_beveled_armor_module(
                f"Yard_ArchTrim_{int(bx*10)}",
                center=(bx, 0.0, 0.94),
                size=(0.24, 3.40, 0.06),
                mat_top="gold", mat_side="gold", mat_slots=pal,
                bevel_width=0.008, taper_top=0.88, taper_bow=1.0,
            )
        # Aft central engineering bulkhead connecting both drydock arms
        hk.create_beveled_armor_module(
            "Yard_AftHub",
            center=(-4.25, 0.0, 0.0),
            size=(1.30, 4.65, 1.15),
            mat_top="paint_secondary", mat_side="gunmetal", mat_slots=pal,
            bevel_width=0.07, taper_top=0.84, taper_bow=0.92,
        )
        hk.create_beveled_armor_module(
            "Yard_ControlDome",
            center=(-4.25, 0.0, 0.74),
            size=(0.90, 1.45, 0.40),
            mat_top="hull_pearl", mat_side="paint_primary", mat_slots=pal,
            bevel_width=0.04, taper_top=0.74, taper_bow=0.86,
        )
        hk.create_beveled_armor_module(
            "Yard_ReactorCore",
            center=(-4.25, 0.0, 0.98),
            size=(0.48, 0.64, 0.14),
            mat_top="emit_impeller", mat_side="emit_impeller", mat_slots=pal,
            bevel_width=0.015, taper_top=0.85, taper_bow=1.0,
        )
        hk.create_deck_window_strips(
            "Yard_OuterWin", x_min=-3.2, x_max=3.2, y_half=2.36, z_levels=[0.08],
            mat_slots=pal, segs=6, strip_h=0.045, strip_depth=0.036,
        )
        hk.create_nav_running_lights(
            "Yard_Nav", x_wing=4.05, y_wing=2.12, z_wing=0.52,
            x_dorsal=-4.25, z_dorsal=1.10, mat_slots=pal, size=0.11,
        )
        out_path = os.path.join(MODELS_ROOT, "stations", "shipyard.glb")
        return hk.finalize_and_export_glb(out_path, ship_name="STATION_SHIPYARD")

    if kind == "fort":
        # Massive Fortified 6-Spur Orbital Battle Fortress (monumental steel contrast)
        hk.create_beveled_armor_module(
            "Fort_CoreBase",
            center=(0.0, 0.0, 0.0),
            size=(3.20, 3.20, 1.10),
            mat_top="hull_pearl", mat_side="gunmetal", mat_slots=pal,
            bevel_width=0.22, taper_top=0.84, taper_bow=1.0,
        )
        hk.create_beveled_armor_module(
            "Fort_UpperCitadel",
            center=(0.0, 0.0, 0.72),
            size=(2.10, 2.10, 0.52),
            mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
            bevel_width=0.14, taper_top=0.76, taper_bow=1.0,
        )
        hk.create_beveled_armor_module(
            "Fort_CommandCrown",
            center=(0.0, 0.0, 1.08),
            size=(1.10, 1.10, 0.30),
            mat_top="paint_secondary", mat_side="gold", mat_slots=pal,
            bevel_width=0.06, taper_top=0.72, taper_bow=1.0,
        )
        hk.create_beveled_armor_module(
            "Fort_ReactorGlow",
            center=(0.0, 0.0, 1.26),
            size=(0.56, 0.56, 0.12),
            mat_top="emit_impeller", mat_side="emit_impeller", mat_slots=pal,
            bevel_width=0.02, taper_top=0.85, taper_bow=1.0,
        )
        # 6 heavy radial armored bastion spurs with twin heavy turrets
        for i in range(6):
            ang = math.radians(i * 60.0)
            cx, cy = math.cos(ang) * 2.45, math.sin(ang) * 2.45
            hk.create_beveled_armor_module(
                f"Fort_Bastion_{i}",
                center=(cx, cy, 0.0),
                size=(1.95, 1.05, 0.78),
                mat_top="hull_white" if i % 2 == 0 else "paint_primary",
                mat_side="gunmetal" if i % 2 == 0 else "paint_secondary",
                mat_slots=pal,
                bevel_width=0.07, taper_top=0.78, taper_bow=0.82,
                rot_euler=(0.0, 0.0, ang),
            )
            hk.create_turret_barbette(
                f"Fort_Turret_{i}",
                (math.cos(ang) * 2.65, math.sin(ang) * 2.65, 0.42),
                0.28, 0.16, "paint_accent", "gunmetal", pal,
                dir_vec=(math.cos(ang), math.sin(ang), 0.0),
            )
        _add_octagonal_ring("Fort_ArmorRing", 1.95, 0.34, 0.28, -0.10, "gunmetal", "hull_pearl", pal, n_seg=6)
        hk.create_nav_running_lights(
            "Fort_Nav", x_wing=0.0, y_wing=2.95, z_wing=0.45,
            x_dorsal=0.0, z_dorsal=1.34, mat_slots=pal, size=0.11,
        )
        out_path = os.path.join(MODELS_ROOT, "stations", "fort.glb")
        return hk.finalize_and_export_glb(out_path, ship_name="STATION_FORT")

    if kind == "depot":
        # Cruciform Fleet Supply Depot with 4 massive armored fuel/ordnance tank bays
        hk.create_beveled_armor_module(
            "Depot_Hub",
            center=(0.0, 0.0, 0.0),
            size=(2.15, 2.15, 0.96),
            mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
            bevel_width=0.14, taper_top=0.84, taper_bow=1.0,
        )
        hk.create_beveled_armor_module(
            "Depot_Control",
            center=(0.0, 0.0, 0.62),
            size=(1.15, 1.15, 0.38),
            mat_top="paint_primary", mat_side="gold", mat_slots=pal,
            bevel_width=0.06, taper_top=0.76, taper_bow=1.0,
        )
        for i in range(4):
            ang = math.radians(i * 90.0)
            # Spoke docking arm
            hk.create_beveled_armor_module(
                f"Depot_Arm_{i}",
                center=(math.cos(ang) * 2.15, math.sin(ang) * 2.15, 0.0),
                size=(2.35, 0.56, 0.44),
                mat_top="paint_secondary", mat_side="hull_pearl", mat_slots=pal,
                bevel_width=0.04, taper_top=0.84, taper_bow=0.92,
                rot_euler=(0.0, 0.0, ang),
            )
            # Twin storage tank modules flanking each arm
            perp = ang + math.pi * 0.5
            for sgn in (-1.0, 1.0):
                tx = math.cos(ang) * 2.25 + math.cos(perp) * sgn * 0.72
                ty = math.sin(ang) * 2.25 + math.sin(perp) * sgn * 0.72
                hk.create_beveled_armor_module(
                    f"Depot_Tank_{i}_{int(sgn)}",
                    center=(tx, ty, 0.0),
                    size=(1.35, 0.66, 0.64),
                    mat_top="hull_white" if sgn > 0 else "paint_primary",
                    mat_side="paint_accent",
                    mat_slots=pal,
                    bevel_width=0.06, taper_top=0.84, taper_bow=0.90,
                    rot_euler=(0.0, 0.0, ang),
                )
            # Docking beacon tip
            hk.create_beveled_armor_module(
                f"Depot_Beacon_{i}",
                center=(math.cos(ang) * 3.32, math.sin(ang) * 3.32, 0.0),
                size=(0.24, 0.44, 0.24),
                mat_top="emit_bridge", mat_side="emit_impeller", mat_slots=pal,
                bevel_width=0.02, taper_top=0.90, taper_bow=1.0,
                rot_euler=(0.0, 0.0, ang),
            )
        out_path = os.path.join(MODELS_ROOT, "stations", "depot.glb")
        return hk.finalize_and_export_glb(out_path, ship_name="STATION_DEPOT")

    # Standard Orbital Station OR Pirate Corsair Base (ring + central hub + docking arms)
    hk.create_beveled_armor_module(
        "Sta_CentralHub",
        center=(0.0, 0.0, 0.0),
        size=(1.95, 1.95, 1.35),
        mat_top="hull_white", mat_side="paint_primary", mat_slots=pal,
        bevel_width=0.14, taper_top=0.80, taper_bow=1.0,
    )
    hk.create_beveled_armor_module(
        "Sta_CommandDeck",
        center=(0.0, 0.0, 0.84),
        size=(1.12, 1.12, 0.42),
        mat_top="paint_primary", mat_side="paint_secondary", mat_slots=pal,
        bevel_width=0.06, taper_top=0.72, taper_bow=1.0,
    )
    hk.create_beveled_armor_module(
        "Sta_BeaconCrown",
        center=(0.0, 0.0, 1.12),
        size=(0.52, 0.52, 0.18),
        mat_top="emit_impeller", mat_side="gold", mat_slots=pal,
        bevel_width=0.02, taper_top=0.82, taper_bow=1.0,
    )

    ring_r = 2.95 if not is_pirate else 2.65
    n_seg = 8 if not is_pirate else 6
    _add_octagonal_ring("Sta_HabRing", ring_r, 0.68, 0.48, 0.0, "paint_primary", "hull_white", pal, n_seg=n_seg)
    _add_octagonal_ring("Sta_InnerGlow", ring_r - 0.36, 0.10, 0.16, 0.0, "emit_bridge", "emit_bridge", pal, n_seg=n_seg)

    # 4 radial spoke trusses + outer docking piers
    n_spokes = 4 if not is_pirate else 3
    for i in range(n_spokes):
        ang = math.radians(i * (360.0 / n_spokes) + (15.0 if is_pirate else 0.0))
        hk.create_beveled_armor_module(
            f"Sta_Spoke_{i}",
            center=(math.cos(ang) * (ring_r * 0.54), math.sin(ang) * (ring_r * 0.54), 0.0),
            size=(ring_r * 0.92, 0.44, 0.36),
            mat_top="hull_white", mat_side="paint_secondary", mat_slots=pal,
            bevel_width=0.03, taper_top=0.84, taper_bow=1.0,
            rot_euler=(0.0, 0.0, ang),
        )
        hk.create_beveled_armor_module(
            f"Sta_DockPier_{i}",
            center=(math.cos(ang) * (ring_r + 0.62), math.sin(ang) * (ring_r + 0.62), 0.0),
            size=(0.86, 0.54, 0.38),
            mat_top="paint_accent", mat_side="hull_white", mat_slots=pal,
            bevel_width=0.035, taper_top=0.80, taper_bow=0.86,
            rot_euler=(0.0, 0.0, ang),
        )
        if is_pirate:
            hk.create_turret_barbette(
                f"PirSta_Turret_{i}",
                (math.cos(ang) * (ring_r + 0.25), math.sin(ang) * (ring_r + 0.25), 0.28),
                0.22, 0.14, "paint_secondary", "gunmetal", pal,
                dir_vec=(math.cos(ang), math.sin(ang), 0.0),
            )

    hk.create_nav_running_lights(
        "Sta_Nav", x_wing=0.0, y_wing=ring_r + 0.65, z_wing=0.26,
        x_dorsal=0.0, z_dorsal=1.22, mat_slots=pal, size=0.10,
    )
    if is_pirate:
        out_path = os.path.join(MODELS_ROOT, "pirates", "station.glb")
        return hk.finalize_and_export_glb(out_path, ship_name="PIRATES_STATION")
    out_path = os.path.join(MODELS_ROOT, "stations", "station.glb")
    return hk.finalize_and_export_glb(out_path, ship_name="STATION_STANDARD")


def main():
    rebuild_pilot = "--rebuild-pilot" in sys.argv
    pilot_skip = {("manticore", "cruiser"), ("manticore", "podnought")}

    major_navies = ["manticore", "haven", "andermani", "silesia", "grayson", "solarian"]
    navy_classes = ["escort", "cruiser", "battlecruiser", "waller", "podnought", "clac", "lac"]
    pirate_classes = ["escort", "cruiser", "battlecruiser"]

    results = {}
    out_of_band = []

    def _record(key, stats):
        results[key] = stats
        p = stats["paint_pct"]
        if p < 45.0 or p > 65.0:
            out_of_band.append((key, p, stats["white_pct"], stats["tris"]))

    # 1. Major Navies (40 new + 2 pilot)
    for fac in major_navies:
        for cls in navy_classes:
            if not rebuild_pilot and (fac, cls) in pilot_skip:
                print(f"[build_all] Skipping Build 354 pilot model: {fac}/{cls}.glb")
                continue
            stats = build_warship(fac, cls)
            _record(f"{fac}/{cls}", stats)

    # 2. Pirates (3 hulls + 1 station)
    for cls in pirate_classes:
        stats = build_warship("pirates", cls)
        _record(f"pirates/{cls}", stats)
    _record("pirates/station", build_orbital_station("pirate_station"))

    # 3. Misc (merchant + platform)
    _record("misc/merchant", build_merchant())
    _record("misc/platform", build_platform())

    # 4. Orbital Stations (station, depot, shipyard, fort)
    for st_kind in ("station", "depot", "shipyard", "fort"):
        _record(f"stations/{st_kind}", build_orbital_station(st_kind))

    # Summary Audit
    print("\n================ BUILD 355 FLEET EXPORT SUMMARY ================")
    print(f"Models exported this run: {len(results)}")
    tris_list = [v["tris"] for v in results.values()]
    paint_list = [v["paint_pct"] for v in results.values()]
    print(f"Tri budget:   min={min(tris_list)}  median={sorted(tris_list)[len(tris_list)//2]}  max={max(tris_list)}")
    print(f"Paint ratio:  min={min(paint_list):.1f}%  avg={sum(paint_list)/len(paint_list):.1f}%  max={max(paint_list):.1f}%")
    if out_of_band:
        print(f"WARNING — {len(out_of_band)} models outside 45%..65% paint target:")
        for item in out_of_band:
            print(f"  - {item[0]}: paint={item[1]:.1f}% / white={item[2]:.1f}% (tris={item[3]})")
    else:
        print("ALL exported models are cleanly within the 55% +/- 10% (45%-65%) paint/white ratio!")

    audit_path = os.path.join(SCRIPT_DIR, "fleet_3d_audit.json")
    with open(audit_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)
    print(f"Wrote audit report -> {audit_path}")


if __name__ == "__main__":
    main()
