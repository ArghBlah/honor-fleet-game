"""Generate one shared 1024x1024 seamless naval armor-panel trim set for all 3D warships.

Outputs under assets/ship_models/shared/:
  - naval_trim_albedo.png  (neutral 0.84..1.00 micro-variation + recessed panel seams)
  - naval_trim_normal.png  (OpenGL tangent-space normal map from beveled panel height field)
  - naval_trim_orm.png     (R=AO, G=Roughness variation, B=Metallic modulation)

Run via:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_ships/generate_naval_trim.py
"""

import os
import bpy
import numpy as np

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "ship_models", "shared")
SIZE = 1024


def _tileable_fbm(res, base_freq, octaves=4, seed=42):
    """Generates a strictly seamlessly tileable [0,1] value-noise fBM array."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((res, res), dtype=np.float32)
    amp = 0.5
    amp_sum = 0.0
    for oi in range(octaves):
        freq = base_freq * (2 ** oi)
        grid = rng.random((freq, freq), dtype=np.float32)
        y = (np.arange(res, dtype=np.float32) / res) * freq
        x = (np.arange(res, dtype=np.float32) / res) * freq
        yi = np.floor(y).astype(np.int32) % freq
        xi = np.floor(x).astype(np.int32) % freq
        yi1 = (yi + 1) % freq
        xi1 = (xi + 1) % freq
        fy = (y - np.floor(y)).astype(np.float32)
        fx = (x - np.floor(x)).astype(np.float32)
        uy = fy * fy * (3.0 - 2.0 * fy)
        ux = fx * fx * (3.0 - 2.0 * fx)

        g00 = grid[yi[:, None], xi[None, :]]
        g10 = grid[yi[:, None], xi1[None, :]]
        g01 = grid[yi1[:, None], xi[None, :]]
        g11 = grid[yi1[:, None], xi1[None, :]]
        nx0 = g00 * (1.0 - ux[None, :]) + g10 * ux[None, :]
        nx1 = g01 * (1.0 - ux[None, :]) + g11 * ux[None, :]
        acc += amp * (nx0 * (1.0 - uy[:, None]) + nx1 * uy[:, None])
        amp_sum += amp
        amp *= 0.5
    return acc / max(1e-6, amp_sum)


def _save_png(filepath, rgb01, is_srgb=False):
    h, w, _ = rgb01.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    # Blender image pixels are bottom-to-top
    rgba[:, :, :3] = np.clip(rgb01[::-1, :, :], 0.0, 1.0)
    img = bpy.data.images.new(os.path.basename(filepath), width=w, height=h, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "sRGB" if is_srgb else "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print(f"[naval_trim] Wrote {filepath} ({w}x{h})")


def _build_panel_maps(res):
    rng = np.random.default_rng(1905)
    height = np.ones((res, res), dtype=np.float32) * 0.72
    panel_tone = np.ones((res, res), dtype=np.float32) * 0.96
    panel_rough = np.ones((res, res), dtype=np.float32) * 0.42
    panel_metal = np.ones((res, res), dtype=np.float32) * 0.95
    groove_mask = np.zeros((res, res), dtype=np.float32)

    def _carve_rect_seam(x0, y0, x1, y1, width_px, depth, is_groove=True):
        # Strictly wrapped seamless rectangle border
        ys = np.arange(y0, y1) % res
        xs = np.arange(x0, x1) % res
        hw = max(1, width_px // 2)
        for o in range(-hw, hw + 1):
            w_fall = 1.0 - abs(o) / max(1.0, hw + 1.0)
            drop = depth * w_fall
            height[(y0 + o) % res, xs] -= drop
            height[(y1 + o) % res, xs] -= drop
            height[ys, (x0 + o) % res] -= drop
            height[ys, (x1 + o) % res] -= drop
            if is_groove:
                groove_mask[(y0 + o) % res, xs] = np.maximum(groove_mask[(y0 + o) % res, xs], w_fall)
                groove_mask[(y1 + o) % res, xs] = np.maximum(groove_mask[(y1 + o) % res, xs], w_fall)
                groove_mask[ys, (x0 + o) % res] = np.maximum(groove_mask[ys, (x0 + o) % res], w_fall)
                groove_mask[ys, (x1 + o) % res] = np.maximum(groove_mask[ys, (x1 + o) % res], w_fall)

    def _fill_wrapped(x0, y0, x1, y1, tone_val, rough_val, metal_val, h_off):
        ys = np.arange(y0, y1) % res
        xs = np.arange(x0, x1) % res
        iy, ix = np.ix_(ys, xs)
        panel_tone[iy, ix] = tone_val
        panel_rough[iy, ix] = rough_val
        panel_metal[iy, ix] = metal_val
        height[iy, ix] += h_off

    # Layer 1: Primary staggered hull armor plating rows (strictly tileable on 1024px)
    row_h = 128
    n_rows = res // row_h
    for r in range(n_rows):
        y0 = r * row_h
        y1 = y0 + row_h
        cols = 4 if r % 2 == 0 else 8
        col_w = res // cols
        shift = (col_w // 2) if (r % 2 == 1) else 0
        for c in range(cols):
            x0 = (c * col_w + shift) % res
            x1 = x0 + col_w
            t_var = float(rng.uniform(0.91, 1.00))
            r_var = float(rng.uniform(0.32, 0.54))
            m_var = float(rng.uniform(0.89, 1.00))
            h_var = float(rng.uniform(-0.04, 0.05))
            _fill_wrapped(x0, y0, x1, y1, t_var, r_var, m_var, h_var)
            _carve_rect_seam(x0, y0, x1, y1, width_px=5, depth=0.30, is_groove=True)

            # Sub-divide roughly half of larger plates with subtle secondary weld seams
            if col_w >= 128 and rng.random() < 0.72:
                if rng.random() < 0.55:
                    sx = x0 + col_w // 2
                    _carve_rect_seam(sx, y0, sx + 1, y1, width_px=3, depth=0.14, is_groove=True)
                else:
                    sy = y0 + row_h // 2
                    _carve_rect_seam(x0, sy, x1, sy + 1, width_px=3, depth=0.14, is_groove=True)

            # Occasional raised armor inspection hatch or access door
            if rng.random() < 0.34:
                hw_h = int(rng.integers(24, min(68, col_w - 28)))
                hh_h = int(rng.integers(20, 56))
                hx = x0 + int(rng.integers(12, max(13, col_w - hw_h - 12)))
                hy = y0 + int(rng.integers(12, max(13, row_h - hh_h - 12)))
                _fill_wrapped(hx, hy, hx + hw_h, hy + hh_h,
                              float(rng.uniform(0.88, 0.99)),
                              float(rng.uniform(0.36, 0.58)),
                              float(rng.uniform(0.86, 0.99)),
                              float(rng.uniform(0.05, 0.09)))
                _carve_rect_seam(hx, hy, hx + hw_h, hy + hh_h, width_px=3, depth=0.22, is_groove=True)

            # Subtle corner fastener dimples on larger plates
            if col_w >= 128:
                pad = 14
                for fx in (x0 + pad, x0 + col_w - pad):
                    for fy in (y0 + pad, y0 + row_h - pad):
                        for dy in range(-2, 3):
                            for dx in range(-2, 3):
                                if dx * dx + dy * dy <= 4:
                                    py = (fy + dy) % res
                                    px = (fx + dx) % res
                                    height[py, px] -= 0.14
                                    groove_mask[py, px] = max(groove_mask[py, px], 0.55)

    # Layer 2: Subtle directional brushed-titanium grain & micro armor patina
    grain_x = _tileable_fbm(res, base_freq=8, octaves=4, seed=101)
    grain_fine = _tileable_fbm(res, base_freq=32, octaves=3, seed=202)
    # Anisotropic horizontal streak for rolled ship-hull steel
    streak_row = _tileable_fbm(res, base_freq=64, octaves=2, seed=303)
    streak = np.roll(streak_row, 1, axis=1) * 0.25 + streak_row * 0.50 + np.roll(streak_row, -1, axis=1) * 0.25
    streak = np.roll(streak, 3, axis=1) * 0.25 + streak * 0.50 + np.roll(streak, -3, axis=1) * 0.25

    height = height + (grain_x - 0.5) * 0.04 + (grain_fine - 0.5) * 0.025 + (streak - 0.5) * 0.02
    height = np.clip(height, 0.0, 1.0)

    # Light 3x3 box-blur on height for crisp chamfered bevel normals instead of 1px stair-steps
    h_soft = (
        height * 0.28
        + (np.roll(height, 1, axis=0) + np.roll(height, -1, axis=0) + np.roll(height, 1, axis=1) + np.roll(height, -1, axis=1)) * 0.12
        + (
            np.roll(np.roll(height, 1, axis=0), 1, axis=1)
            + np.roll(np.roll(height, 1, axis=0), -1, axis=1)
            + np.roll(np.roll(height, -1, axis=0), 1, axis=1)
            + np.roll(np.roll(height, -1, axis=0), -1, axis=1)
        ) * 0.06
    )

    # 1. Albedo micro-variation (neutral high-value so multiplying against faction livery keeps 55/45 colors vivid)
    alb_luma = panel_tone * (1.0 - groove_mask * 0.21)
    alb_luma += (grain_x - 0.5) * 0.045 + (streak - 0.5) * 0.030
    alb_luma = np.clip(alb_luma, 0.72, 1.00)
    # Slight cool-steel tint in deep seams, clean neutral on flat armor
    albedo = np.stack([
        alb_luma * (1.0 - groove_mask * 0.03),
        alb_luma * (1.0 - groove_mask * 0.015),
        alb_luma,
    ], axis=-1)

    # 2. OpenGL tangent-space normal map (X right, Y up, Z out)
    # Remember our array has row 0 = top, flipped on save, so -dH/dy points up
    dx = (np.roll(h_soft, -1, axis=1) - np.roll(h_soft, 1, axis=1)) * 0.5
    dy = (np.roll(h_soft, 1, axis=0) - np.roll(h_soft, -1, axis=0)) * 0.5
    strength = 4.6
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(nx)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = np.stack([
        0.5 + 0.5 * (nx / nlen),
        0.5 + 0.5 * (ny / nlen),
        0.5 + 0.5 * (nz / nlen),
    ], axis=-1)

    # 3. ORM map: R = AO, G = Roughness, B = Metallic
    ao = np.clip(1.0 - groove_mask * 0.42 - (1.0 - grain_fine) * 0.05, 0.56, 1.00)
    rough = np.clip(panel_rough + (grain_x - 0.5) * 0.14 + groove_mask * 0.18 + (streak - 0.5) * 0.08, 0.28, 0.68)
    metal = np.clip(panel_metal - groove_mask * 0.14 + (grain_fine - 0.5) * 0.06, 0.78, 1.00)
    orm = np.stack([ao, rough, metal], axis=-1)

    return albedo, normal, orm


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    albedo, normal, orm = _build_panel_maps(SIZE)
    _save_png(os.path.join(OUT_DIR, "naval_trim_albedo.png"), albedo, is_srgb=True)
    _save_png(os.path.join(OUT_DIR, "naval_trim_normal.png"), normal, is_srgb=False)
    _save_png(os.path.join(OUT_DIR, "naval_trim_orm.png"), orm, is_srgb=False)
    print(f"[naval_trim] Done. Albedo mean={albedo.mean():.3f} min={albedo.min():.3f}")


if __name__ == "__main__":
    main()
