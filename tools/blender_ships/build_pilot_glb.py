"""Phase 0 Pilot Builder: RMN Medusa SD(P) (podnought.glb) and RMN Fearless CA (cruiser.glb).

Clean sweeping RMN naval livery (~55% Admiralty Emerald paint / ~45% crisp titanium-white plating,
zero checkerboard noise), sculpted faceted Honorverse dumbbell hulls, recessed glowing impeller rings,
flush armored pod-bay spine on Medusa (zero Duplo blocks), and stepped armored command citadels.

Run via:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/build_pilot_glb.py
"""

import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import hull_kit as hk

OUT_DIR = os.path.join(REPO_ROOT, "assets", "ship_models", "manticore")


def build_medusa_sdp():
    """Builds the RMN Medusa-class Pod Superdreadnought (SD(P)) — sleek, imposing, zero Duplo blocks."""
    hk.reset_scene()
    pal = hk.build_rmn_palette()

    # Main 16-sided sculpted dumbbell spindle (-5.0 stern to +5.25 sculpted prow)
    # Clean longitudinal naval color-blocking:
    # - Fore & aft hammerheads: bold RMN Admiralty Emerald cowlings with crisp titanium-white collars & gold trim
    # - Midship spindle: crisp titanium-white dorsal/ventral decks & upper flanks, continuous emerald lower chines & broadside belts
    n = 16
    stations = [
        # Aft stern cap & thruster throat (-5.00 .. -4.72)
        {"x": -5.00, "profile": hk.chamfered_ring_profile(n, 0.34, 0.26, 0.16), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
        {"x": -4.72, "profile": hk.chamfered_ring_profile(n, 0.62, 0.46, 0.18), "band_mat": "paint_secondary"},
        # Aft hammerhead — bold emerald cowling with crisp white aft trim ring (-4.72 .. -3.35)
        {"x": -4.35, "profile": hk.chamfered_ring_profile(n, 0.88, 0.64, 0.20, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -3.85, "profile": hk.chamfered_ring_profile(n, 0.95, 0.68, 0.20, 0.05), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -3.45, "profile": hk.chamfered_ring_profile(n, 0.86, 0.62, 0.18, 0.04), "band_mat": "hull_white"},
        # Aft tapered neck collar — titanium white with thin gold ring (-3.45 .. -2.55)
        {"x": -3.22, "profile": hk.chamfered_ring_profile(n, 0.74, 0.54, 0.17, 0.03), "band_mat": "gold"},
        {"x": -3.14, "profile": hk.chamfered_ring_profile(n, 0.70, 0.51, 0.16, 0.03), "band_mat": "hull_white"},
        {"x": -2.55, "profile": hk.chamfered_ring_profile(n, 0.62, 0.47, 0.16, 0.03), "band_mat": "hull_white"},
        # Long armored midship spindle (-2.55 .. +2.55) — crisp white upper/lower decks, emerald broadside belts
        {"x": -1.70, "profile": hk.chamfered_ring_profile(n, 0.65, 0.49, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": -0.85, "profile": hk.chamfered_ring_profile(n, 0.67, 0.51, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": 0.00,  "profile": hk.chamfered_ring_profile(n, 0.68, 0.52, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": 0.90,  "profile": hk.chamfered_ring_profile(n, 0.67, 0.51, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        {"x": 1.85,  "profile": hk.chamfered_ring_profile(n, 0.65, 0.49, 0.18, 0.04), "band_mat": "hull_white", "flank_mat": "hull_pearl"},
        # Fore tapered neck collar — titanium white into crisp gold admiralty pinstripe (+1.85 .. +3.18)
        {"x": 2.55,  "profile": hk.chamfered_ring_profile(n, 0.64, 0.49, 0.16, 0.03), "band_mat": "hull_white"},
        {"x": 3.04,  "profile": hk.chamfered_ring_profile(n, 0.81, 0.60, 0.18, 0.04), "band_mat": "gold"},
        {"x": 3.13,  "profile": hk.chamfered_ring_profile(n, 0.86, 0.63, 0.19, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        # Forward hammerhead — broad, sculpted, predatory prow (+3.12 .. +5.28)
        {"x": 3.55,  "profile": hk.chamfered_ring_profile(n, 1.05, 0.74, 0.22, 0.06), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": 4.15,  "profile": hk.chamfered_ring_profile(n, 1.08, 0.75, 0.22, 0.06), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": 4.62,  "profile": hk.chamfered_ring_profile(n, 0.84, 0.58, 0.20, 0.05), "band_mat": "paint_primary", "dorsal_mat": "paint_accent"},
        {"x": 4.98,  "profile": hk.chamfered_ring_profile(n, 0.50, 0.35, 0.16, 0.03), "band_mat": "hull_white"},
        {"x": 5.26,  "profile": hk.chamfered_ring_profile(n, 0.22, 0.16, 0.12), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
    ]
    hk.create_lofted_mesh("Medusa_MainHull", stations, pal, cap_ends=True, smooth_angle_deg=30.0)

    # Recessed twin impeller emitter rings fore & aft (signature Honorverse visual anchor)
    hk.create_recessed_impeller_ring("Medusa_Impeller_Fwd1", 3.42, 0.14, 1.03, 0.73, pal, n_sides=16)
    hk.create_recessed_impeller_ring("Medusa_Impeller_Fwd2", 3.92, 0.14, 1.09, 0.76, pal, n_sides=16)
    hk.create_recessed_impeller_ring("Medusa_Impeller_Aft1", -3.65, 0.14, 0.93, 0.67, pal, n_sides=16)
    hk.create_recessed_impeller_ring("Medusa_Impeller_Aft2", -4.15, 0.14, 0.92, 0.66, pal, n_sides=16)

    # Subtle recessed gunmetal hull-section seam rings along midship spindle
    for sx in (-1.70, 0.0, 1.70):
        hk.create_recessed_impeller_ring(
            f"Medusa_HullSeam_{sx:+.1f}", sx, 0.04, 0.67, 0.51, pal,
            ring_mat="gunmetal", cowling_mat="hull_pearl", n_sides=16
        )

    # Signature Medusa Feature: Sleek, Faired Dorsal & Ventral Armored Pod-Bay Spine (ZERO Duplo blocks!)
    for zs in (1.0, -1.0):
        tag = "Dorsal" if zs > 0 else "Ventral"
        z_base = zs * 0.49
        # Twin continuous faired emerald armor cheek rails flanking the pod bay spine
        for ys in (-1.0, 1.0):
            hk.create_beveled_armor_module(
                f"Medusa_PodCheek_{tag}_{int(ys)}",
                center=(-0.22, ys * 0.30, z_base + zs * 0.052),
                size=(4.45, 0.18, 0.105),
                mat_top="paint_primary",
                mat_side="paint_secondary",
                mat_slots=pal,
                bevel_width=0.025,
                taper_top=0.72,
                taper_bow=0.88,
            )
        # Recessed dark gunmetal pod launch bay trough down the centerline
        hk.create_beveled_armor_module(
            f"Medusa_PodTrough_{tag}",
            center=(-0.22, 0.0, z_base + zs * 0.025),
            size=(4.22, 0.36, 0.055),
            mat_top="gunmetal",
            mat_side="gunmetal",
            mat_slots=pal,
            bevel_width=0.010,
            taper_top=0.92,
            taper_bow=0.95,
        )
        # 6 sleek, flush armored pod-bay doors (clean uniform emerald-accent twin-leaf armored hatches)
        for bi in range(6):
            bx = -2.02 + bi * 0.72
            for leaf_y in (-0.078, 0.078):
                hk.create_beveled_armor_module(
                    f"Medusa_PodDoor_{tag}_{bi}_{int(leaf_y*100)}",
                    center=(bx, leaf_y, z_base + zs * 0.058),
                    size=(0.54, 0.135, 0.032),
                    mat_top="paint_accent",
                    mat_side="gunmetal",
                    mat_slots=pal,
                    bevel_width=0.010,
                    taper_top=0.86,
                    taper_bow=0.96,
                )
            # Slender titanium-white transverse structural rib between pod bays
            if bi < 5:
                hk.create_beveled_armor_module(
                    f"Medusa_PodRib_{tag}_{bi}",
                    center=(bx + 0.36, 0.0, z_base + zs * 0.070),
                    size=(0.065, 0.64, 0.042),
                    mat_top="hull_white",
                    mat_side="paint_secondary",
                    mat_slots=pal,
                    bevel_width=0.008,
                    taper_top=0.82,
                    taper_bow=1.0,
                )

    # Port & Starboard Recessed Broadside Graser/Missile Weapon Galleries
    for ys in (-1.0, 1.0):
        hk.create_beveled_armor_module(
            f"Medusa_BroadsideBelt_{int(ys)}",
            center=(0.0, ys * 0.66, 0.0),
            size=(4.20, 0.17, 0.27),
            mat_top="paint_primary",
            mat_side="paint_secondary",
            mat_slots=pal,
            bevel_width=0.025,
            taper_top=0.76,
            taper_bow=0.90,
        )
        hk.create_beveled_armor_module(
            f"Medusa_WeaponTrench_{int(ys)}",
            center=(0.0, ys * 0.735, 0.0),
            size=(3.85, 0.06, 0.115),
            mat_top="gunmetal",
            mat_side="gunmetal",
            mat_slots=pal,
            bevel_width=0.008,
            taper_top=0.90,
            taper_bow=0.95,
        )
        for wi in range(5):
            wx = -1.50 + wi * 0.75
            hk.create_beveled_armor_module(
                f"Medusa_Casemate_{int(ys)}_{wi}",
                center=(wx, ys * 0.74, 0.0),
                size=(0.24, 0.085, 0.14),
                mat_top="hull_white",
                mat_side="paint_accent",
                mat_slots=pal,
                bevel_width=0.014,
                taper_top=0.78,
                taper_bow=0.85,
            )

    # Forward Hammerhead Armored Sensor Cheeks & Royal Gold Bow Stripes
    for ys in (-1.0, 1.0):
        hk.create_beveled_armor_module(
            f"Medusa_BowCheek_{int(ys)}",
            center=(4.24, ys * 0.76, 0.12),
            size=(1.18, 0.32, 0.22),
            mat_top="paint_primary",
            mat_side="paint_secondary",
            mat_slots=pal,
            bevel_width=0.030,
            taper_top=0.70,
            taper_bow=0.66,
        )
        hk.create_beveled_armor_module(
            f"Medusa_BowStripe_{int(ys)}",
            center=(4.34, ys * 0.32, 0.67),
            size=(0.88, 0.075, 0.04),
            mat_top="gold",
            mat_side="gold",
            mat_slots=pal,
            bevel_width=0.008,
            taper_top=0.85,
            taper_bow=0.80,
        )

    # Stepped Armored Command Citadel (Dorsal Forward-Midship — prominent, sleek raked bridge island)
    hk.create_beveled_armor_module(
        "Medusa_Citadel_Base",
        center=(2.46, 0.0, 0.57),
        size=(1.18, 0.58, 0.22),
        mat_top="hull_white",
        mat_side="paint_primary",
        mat_slots=pal,
        bevel_width=0.025,
        taper_top=0.76,
        taper_bow=0.74,
    )
    hk.create_beveled_armor_module(
        "Medusa_Citadel_Bridge",
        center=(2.56, 0.0, 0.73),
        size=(0.70, 0.40, 0.16),
        mat_top="paint_primary",
        mat_side="paint_secondary",
        mat_slots=pal,
        bevel_width=0.018,
        taper_top=0.74,
        taper_bow=0.70,
    )
    hk.create_beveled_armor_module(
        "Medusa_Bridge_Viewport",
        center=(2.86, 0.0, 0.745),
        size=(0.13, 0.28, 0.06),
        mat_top="emit_bridge",
        mat_side="emit_bridge",
        mat_slots=pal,
        bevel_width=0.005,
        taper_top=0.90,
        taper_bow=0.85,
    )
    hk.create_beveled_armor_module(
        "Medusa_Citadel_Crest",
        center=(2.48, 0.0, 0.825),
        size=(0.48, 0.13, 0.04),
        mat_top="gold",
        mat_side="gold",
        mat_slots=pal,
        bevel_width=0.006,
        taper_top=0.80,
        taper_bow=0.80,
    )

    # Dorsal Heavy Turret Barbettes (fore & aft of pod spine)
    hk.create_turret_barbette("Medusa_Turret_FwdD", (3.24, 0.0, 0.62), 0.14, 0.08, "hull_white", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
    hk.create_turret_barbette("Medusa_Turret_AftD", (-2.96, 0.0, 0.52), 0.13, 0.075, "hull_white", "gunmetal", pal, dir_vec=(-1.0, 0.0, 0.0))
    hk.create_turret_barbette("Medusa_Turret_PortD", (1.60, 0.46, 0.44), 0.10, 0.06, "paint_accent", "gunmetal", pal, dir_vec=(0.2, 1.0, 0.0))
    hk.create_turret_barbette("Medusa_Turret_StbdD", (1.60, -0.46, 0.44), 0.10, 0.06, "paint_accent", "gunmetal", pal, dir_vec=(0.2, -1.0, 0.0))

    # Sleek Swept Aft Grav-Stabilizer & Sensor Fins (4-way symmetric)
    hk.create_swept_fin("Medusa_AftFin_Lat", -4.55, -3.55, 0.78, 0.0, 0.42, 0.0, 0.07, "paint_primary", pal, mirror_y=True, mirror_z=False)
    hk.create_swept_fin("Medusa_AftFin_Vert", -4.45, -3.65, 0.0, 0.58, 0.0, 0.28, 0.06, "hull_white", pal, mirror_y=False, mirror_z=True)
    hk.create_swept_fin("Medusa_BowSensorFin", 3.55, 4.25, 0.92, 0.0, 0.24, 0.0, 0.05, "paint_accent", pal, mirror_y=True, mirror_z=False)

    # Scale cues: recessed warm-amber deck windows + port/stbd/dorsal nav lights
    hk.create_deck_window_strips("Medusa_DeckWin", x_min=-2.10, x_max=2.05, y_half=0.73, z_levels=[0.20, -0.20], mat_slots=pal, segs=6, strip_h=0.025)
    hk.create_nav_running_lights("Medusa_Nav", x_wing=3.95, y_wing=1.10, z_wing=0.28, x_dorsal=2.48, z_dorsal=0.87, mat_slots=pal, size=0.056)

    out_path = os.path.join(OUT_DIR, "podnought.glb")
    return hk.finalize_and_export_glb(out_path, ship_name="RMN_Medusa_SDP")


def build_fearless_ca():
    """Builds the RMN Fearless-class Heavy Cruiser (CA) — sleek, predatory, clean sweeping RMN livery."""
    hk.reset_scene()
    pal = hk.build_rmn_palette()

    # Sleeker 12-sided sculpted octagonal-dodecagonal spindle (-5.0 stern to +5.25 sharp cruiser prow)
    n = 12
    stations = [
        # Aft engine throat (-5.00 .. -4.68)
        {"x": -5.00, "profile": hk.chamfered_ring_profile(n, 0.24, 0.20, 0.14), "band_mat": "gunmetal", "cap_mat": "emit_thruster"},
        {"x": -4.68, "profile": hk.chamfered_ring_profile(n, 0.46, 0.36, 0.16), "band_mat": "paint_secondary"},
        # Aft hammerhead — bold emerald cowling (-4.68 .. -3.35)
        {"x": -4.25, "profile": hk.chamfered_ring_profile(n, 0.67, 0.48, 0.18, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -3.72, "profile": hk.chamfered_ring_profile(n, 0.71, 0.50, 0.18, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": -3.32, "profile": hk.chamfered_ring_profile(n, 0.60, 0.44, 0.16, 0.03), "band_mat": "hull_white"},
        # Aft neck collar — gold stripe + crisp titanium white (-3.32 .. -2.35)
        {"x": -3.10, "profile": hk.chamfered_ring_profile(n, 0.52, 0.39, 0.15, 0.03), "band_mat": "gold"},
        {"x": -3.02, "profile": hk.chamfered_ring_profile(n, 0.49, 0.37, 0.14, 0.03), "band_mat": "hull_white"},
        {"x": -2.35, "profile": hk.chamfered_ring_profile(n, 0.41, 0.32, 0.14, 0.03), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        # Long razor-sleek cruiser midship spindle (-2.35 .. +2.35) — ZERO checkerboard!
        {"x": -1.35, "profile": hk.chamfered_ring_profile(n, 0.44, 0.35, 0.16, 0.04), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        {"x": -0.35, "profile": hk.chamfered_ring_profile(n, 0.46, 0.36, 0.16, 0.04), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        {"x": 0.65,  "profile": hk.chamfered_ring_profile(n, 0.46, 0.36, 0.16, 0.04), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        {"x": 1.65,  "profile": hk.chamfered_ring_profile(n, 0.45, 0.35, 0.16, 0.04), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        # Fore neck collar — titanium white into crisp gold pinstripe (+1.65 .. +3.10)
        {"x": 2.45,  "profile": hk.chamfered_ring_profile(n, 0.46, 0.36, 0.14, 0.03), "band_mat": "hull_white", "flank_mat": "paint_secondary"},
        {"x": 3.00,  "profile": hk.chamfered_ring_profile(n, 0.63, 0.46, 0.17, 0.04), "band_mat": "gold"},
        {"x": 3.09,  "profile": hk.chamfered_ring_profile(n, 0.67, 0.48, 0.18, 0.04), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        # Predatory raked bow hammerhead — bold emerald cowling + white chisel tip (+3.08 .. +5.25)
        {"x": 3.65,  "profile": hk.chamfered_ring_profile(n, 0.81, 0.54, 0.20, 0.05), "band_mat": "paint_primary", "chine_mat": "paint_secondary"},
        {"x": 4.25,  "profile": hk.chamfered_ring_profile(n, 0.76, 0.50, 0.20, 0.05), "band_mat": "paint_primary", "dorsal_mat": "paint_accent"},
        {"x": 4.78,  "profile": hk.chamfered_ring_profile(n, 0.50, 0.33, 0.16, 0.03), "band_mat": "hull_white"},
        {"x": 5.25,  "profile": hk.chamfered_ring_profile(n, 0.18, 0.13, 0.10), "band_mat": "gunmetal", "cap_mat": "gunmetal"},
    ]
    hk.create_lofted_mesh("Fearless_MainHull", stations, pal, cap_ends=True, smooth_angle_deg=30.0)

    # Recessed dual impeller rings fore & aft
    hk.create_recessed_impeller_ring("Fearless_Impeller_Fwd1", 3.45, 0.13, 0.78, 0.53, pal, n_sides=12)
    hk.create_recessed_impeller_ring("Fearless_Impeller_Fwd2", 3.92, 0.13, 0.80, 0.54, pal, n_sides=12)
    hk.create_recessed_impeller_ring("Fearless_Impeller_Aft1", -3.80, 0.13, 0.71, 0.51, pal, n_sides=12)
    hk.create_recessed_impeller_ring("Fearless_Impeller_Aft2", -4.22, 0.13, 0.67, 0.49, pal, n_sides=12)

    # Subtle recessed gunmetal hull-section seams
    for sx in (-1.35, 0.65):
        hk.create_recessed_impeller_ring(
            f"Fearless_HullSeam_{sx:+.1f}", sx, 0.035, 0.46, 0.36, pal,
            ring_mat="gunmetal", cowling_mat="hull_pearl", n_sides=12
        )

    # Sculpted Dorsal & Ventral Emerald Armored Spine Strakes (sleek continuous cruiser keel)
    for zs in (1.0, -1.0):
        tag = "Dorsal" if zs > 0 else "Ventral"
        hk.create_beveled_armor_module(
            f"Fearless_SpineStrake_{tag}",
            center=(-0.25, 0.0, zs * 0.365),
            size=(4.65, 0.28, 0.10),
            mat_top="paint_primary",
            mat_side="paint_secondary",
            mat_slots=pal,
            bevel_width=0.022,
            taper_top=0.68,
            taper_bow=0.82,
        )
        hk.create_beveled_armor_module(
            f"Fearless_SpineTrim_{tag}",
            center=(-0.25, 0.0, zs * 0.415),
            size=(3.95, 0.08, 0.028),
            mat_top="hull_white",
            mat_side="gold",
            mat_slots=pal,
            bevel_width=0.006,
            taper_top=0.85,
            taper_bow=0.90,
        )

    # Recessed Port & Starboard Broadside Missile & Laser Galleries
    for ys in (-1.0, 1.0):
        hk.create_beveled_armor_module(
            f"Fearless_BroadsideBelt_{int(ys)}",
            center=(0.05, ys * 0.46, 0.0),
            size=(3.85, 0.13, 0.19),
            mat_top="paint_primary",
            mat_side="paint_secondary",
            mat_slots=pal,
            bevel_width=0.018,
            taper_top=0.76,
            taper_bow=0.88,
        )
        hk.create_beveled_armor_module(
            f"Fearless_WeaponTrench_{int(ys)}",
            center=(0.05, ys * 0.515, 0.0),
            size=(3.45, 0.05, 0.085),
            mat_top="gunmetal",
            mat_side="gunmetal",
            mat_slots=pal,
            bevel_width=0.006,
            taper_top=0.90,
            taper_bow=0.95,
        )
        for wi in range(4):
            wx = -1.15 + wi * 0.80
            hk.create_beveled_armor_module(
                f"Fearless_Casemate_{int(ys)}_{wi}",
                center=(wx, ys * 0.52, 0.0),
                size=(0.20, 0.07, 0.10),
                mat_top="hull_white",
                mat_side="paint_accent",
                mat_slots=pal,
                bevel_width=0.010,
                taper_top=0.80,
                taper_bow=0.85,
            )

    # Sleek Stepped Cruiser Command Bridge (Dorsal Fore-Midship)
    hk.create_beveled_armor_module(
        "Fearless_Bridge_Base",
        center=(2.05, 0.0, 0.43),
        size=(1.02, 0.38, 0.16),
        mat_top="hull_white",
        mat_side="paint_primary",
        mat_slots=pal,
        bevel_width=0.020,
        taper_top=0.74,
        taper_bow=0.72,
    )
    hk.create_beveled_armor_module(
        "Fearless_Bridge_Tower",
        center=(2.14, 0.0, 0.55),
        size=(0.58, 0.25, 0.12),
        mat_top="paint_primary",
        mat_side="paint_secondary",
        mat_slots=pal,
        bevel_width=0.015,
        taper_top=0.72,
        taper_bow=0.70,
    )
    hk.create_beveled_armor_module(
        "Fearless_Bridge_Viewport",
        center=(2.39, 0.0, 0.56),
        size=(0.11, 0.18, 0.045),
        mat_top="emit_bridge",
        mat_side="emit_bridge",
        mat_slots=pal,
        bevel_width=0.004,
        taper_top=0.90,
        taper_bow=0.85,
    )

    # Forward & Aft Chase Turrets
    hk.create_turret_barbette("Fearless_Turret_Fwd", (3.16, 0.0, 0.46), 0.11, 0.065, "hull_white", "gunmetal", pal, dir_vec=(1.0, 0.0, 0.0))
    hk.create_turret_barbette("Fearless_Turret_Aft", (-2.90, 0.0, 0.36), 0.10, 0.06, "hull_white", "gunmetal", pal, dir_vec=(-1.0, 0.0, 0.0))

    # Swept Cruiser Stabilizer & Sensor Fins
    hk.create_swept_fin("Fearless_AftFin_Lat", -4.50, -3.55, 0.58, 0.0, 0.36, 0.0, 0.055, "paint_primary", pal, mirror_y=True, mirror_z=False)
    hk.create_swept_fin("Fearless_AftFin_Vert", -4.40, -3.65, 0.0, 0.44, 0.0, 0.24, 0.045, "hull_white", pal, mirror_y=False, mirror_z=True)
    hk.create_swept_fin("Fearless_BowFin", 3.50, 4.30, 0.70, 0.0, 0.20, 0.0, 0.045, "paint_accent", pal, mirror_y=True, mirror_z=False)

    # Scale cues: recessed warm-amber deck windows + port/stbd/dorsal nav lights
    hk.create_deck_window_strips("Fearless_DeckWin", x_min=-1.85, x_max=1.80, y_half=0.52, z_levels=[0.16], mat_slots=pal, segs=5, strip_h=0.022)
    hk.create_nav_running_lights("Fearless_Nav", x_wing=3.92, y_wing=0.86, z_wing=0.22, x_dorsal=2.14, z_dorsal=0.63, mat_slots=pal, size=0.048)

    out_path = os.path.join(OUT_DIR, "cruiser.glb")
    return hk.finalize_and_export_glb(out_path, ship_name="RMN_Fearless_CA")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    m_stats = build_medusa_sdp()
    f_stats = build_fearless_ca()
    print("=== Phase 0 Pilot Export Complete ===")
    print(f"Medusa SD(P): {m_stats}")
    print(f"Fearless CA:  {f_stats}")


if __name__ == "__main__":
    main()
