#!/usr/bin/env python3
"""Automated art processing pipeline for Project Knight (Ori-style overhaul).

Run via:
  uv run --with pillow --with numpy python3 tools/process_art.py

Performs:
  1. Seamless horizontal mirror-blending for far parallax vistas.
  2. Seamless tile edge-blending + Sobel normal map generation (_n.png).
  3. Border-seeded flood-fill chroma-key alpha matting + RGB despill for
     magenta (#FF00FF) and lime-green (#00FF00) isolated painterly sprites.
  4. Automatic horizontal sheet slicing for multi-prop/flora sheets.
  5. Soft twilight Gaussian bokeh foreground silhouette generation.
"""

from collections import deque
import os
import sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(ROOT, "assets", "art", "raw")
OUT_DIR = os.path.join(ROOT, "assets", "art")


def ensure_out() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)


def make_seamless_vista(src_name: str, dst_name: str, target_size=(2560, 1080)) -> None:
    path = os.path.join(RAW_DIR, src_name)
    img = Image.open(path).convert("RGB")
    w, h = img.size
    # Create a gentle mirrored wide strip so left and right edges match seamlessly
    half_w = target_size[0] // 2
    scaled = img.resize((half_w, target_size[1]), Image.Resampling.LANCZOS)
    flipped = scaled.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    strip = Image.new("RGB", (target_size[0], target_size[1]))
    strip.paste(scaled, (0, 0))
    strip.paste(flipped, (half_w, 0))

    # Cross-fade seam around center and outer wrap slightly for zero harsh mirror crease
    arr = np.asarray(strip, dtype=np.float32)
    orig_full = np.asarray(img.resize(target_size, Image.Resampling.LANCZOS), dtype=np.float32)
    bw = 180
    # Smoothly blend middle seam with mirrored overlap
    mid = half_w
    for dx in range(-bw, bw):
        t = (dx + bw) / (2 * bw)
        w_blend = 0.5 - 0.5 * np.cos(np.pi * t)
        # Mild feather around seam line
        c = (mid + dx) % target_size[0]
        arr[:, c, :] = arr[:, c, :] * (0.35 + 0.65 * abs(2.0 * w_blend - 1.0)) + orig_full[:, c, :] * (0.65 * (1.0 - abs(2.0 * w_blend - 1.0)))

    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
    out.save(os.path.join(OUT_DIR, dst_name), optimize=True)
    print(f"  [VISTA] {dst_name}: {out.size[0]}x{out.size[1]}")


def make_seamless_tile_and_normal(src_name: str, dst_name: str, size=512, normal_strength=2.6) -> None:
    path = os.path.join(RAW_DIR, src_name)
    img = Image.open(path).convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    arr = np.asarray(img, dtype=np.float32)

    # Periodic cosine blend with half-shifted copy to eliminate any edge seam
    shifted = np.roll(np.roll(arr, size // 2, axis=0), size // 2, axis=1)
    y = np.linspace(0, 1, size, endpoint=False)[:, None]
    x = np.linspace(0, 1, size, endpoint=False)[None, :]
    wx = np.sin(np.pi * x) ** 1.4
    wy = np.sin(np.pi * y) ** 1.4
    mask = (wx * wy)[:, :, None]
    blended = arr * mask + shifted * (1.0 - mask)

    out_path = os.path.join(OUT_DIR, dst_name)
    Image.fromarray(np.clip(blended, 0, 255).astype(np.uint8), "RGB").save(out_path, optimize=True)

    # Sobel normal map (tangent-space OpenGL +Y up for Godot 4 CanvasTexture)
    lum = 0.299 * blended[:, :, 0] + 0.587 * blended[:, :, 1] + 0.114 * blended[:, :, 2]
    lum /= 255.0
    dx = (
        np.roll(lum, -1, axis=1) * 2.0 + np.roll(np.roll(lum, -1, axis=1), -1, axis=0) + np.roll(np.roll(lum, -1, axis=1), 1, axis=0)
        - np.roll(lum, 1, axis=1) * 2.0 - np.roll(np.roll(lum, 1, axis=1), -1, axis=0) - np.roll(np.roll(lum, 1, axis=1), 1, axis=0)
    ) * 0.25
    dy = (
        np.roll(lum, -1, axis=0) * 2.0 + np.roll(np.roll(lum, -1, axis=0), -1, axis=1) + np.roll(np.roll(lum, -1, axis=0), 1, axis=1)
        - np.roll(lum, 1, axis=0) * 2.0 - np.roll(np.roll(lum, 1, axis=0), -1, axis=1) - np.roll(np.roll(lum, 1, axis=0), 1, axis=1)
    ) * 0.25

    nx = -dx * normal_strength
    ny = -dy * normal_strength
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nmap = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=2)
    n_name = dst_name.replace(".png", "_n.png")
    Image.fromarray(np.clip(nmap * 255.0, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT_DIR, n_name), optimize=True)
    print(f"  [TILE+NORM] {dst_name} + {n_name}: {size}x{size}")


def generate_alpha_normal(rgba_img: Image.Image, dst_name: str, strength: float = 2.4, out_dir: str | None = None) -> None:
    arr = np.asarray(rgba_img, dtype=np.float32)
    lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
    alpha = arr[:, :, 3] / 255.0
    hmap = lum * 0.72 + alpha * 0.28
    # Pad edges safely
    p = np.pad(hmap, 1, mode="edge")
    dx = (
        (p[0:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:])
        - (p[0:-2, 0:-2] + 2.0 * p[1:-1, 0:-2] + p[2:, 0:-2])
    ) * 0.25
    dy = (
        (p[2:, 0:-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:])
        - (p[0:-2, 0:-2] + 2.0 * p[0:-2, 1:-1] + p[0:-2, 2:])
    ) * 0.25
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nmap = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=2)
    # Keep flat neutral normal outside sprite alpha
    nmap = np.where((alpha > 0.02)[:, :, None], nmap, np.array([0.5, 0.5, 1.0], dtype=np.float32))
    target_dir = OUT_DIR if out_dir is None else out_dir
    Image.fromarray(np.clip(nmap * 255.0, 0, 255).astype(np.uint8), "RGB").save(os.path.join(target_dir, dst_name), optimize=True)


def process_heroine_pose(src_path: str, dst_dir: str, stem: str, target_height: int = 420, max_width: int = 620) -> None:
    """Cut out painted heroine pose from flat #FF00FF with extra silver-hair despill & height-consistent scaling."""
    os.makedirs(dst_dir, exist_ok=True)
    cut = chroma_flood_cutout(Image.open(src_path), key_mode="magenta", tol_hard=92.0, tol_soft=152.0)

    # Extra gentle edge magenta despill on semi-opaque pixels so silver hair has zero pink halo
    arr = np.asarray(cut, dtype=np.float32)
    rgb = arr[:, :, :3].copy()
    alpha = arr[:, :, 3]
    chroma = (rgb[:, :, 0] + rgb[:, :, 2]) * 0.5 - rgb[:, :, 1]
    semi_zone = (alpha > 0.0) & (alpha < 252.0) & (chroma > 18.0)
    if np.any(semi_zone):
        excess = np.maximum(0.0, chroma - 10.0)
        rgb[:, :, 0] = np.where(semi_zone, np.maximum(rgb[:, :, 1], rgb[:, :, 0] - excess * 0.95), rgb[:, :, 0])
        rgb[:, :, 2] = np.where(semi_zone, np.maximum(rgb[:, :, 1], rgb[:, :, 2] - excess * 0.95), rgb[:, :, 2])
    cleaned = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8), "RGBA")

    # Crop tightly to opaque bounds and resize by height (capped by max_width)
    c_arr = np.asarray(cleaned)
    ys, xs = np.where(c_arr[:, :, 3] > 18)
    if len(xs) > 0:
        pad = 8
        x0, x1 = max(0, int(xs.min()) - pad), min(c_arr.shape[1], int(xs.max()) + pad + 1)
        y0, y1 = max(0, int(ys.min()) - pad), min(c_arr.shape[0], int(ys.max()) + pad + 1)
        cleaned = cleaned.crop((x0, y0, x1, y1))
    cw, ch = cleaned.size
    scale = min(1.0, float(target_height) / max(1.0, float(ch)), float(max_width) / max(1.0, float(cw)))
    if scale < 1.0:
        cleaned = cleaned.resize((max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))), Image.Resampling.LANCZOS)

    out_png = os.path.join(dst_dir, f"{stem}.png")
    cleaned.save(out_png, optimize=True)
    generate_alpha_normal(cleaned, f"{stem}_n.png", strength=2.2, out_dir=dst_dir)
    print_stat(f"heroine/{stem}.png", cleaned)


def chroma_flood_cutout(img: Image.Image, key_mode: str = "magenta", tol_hard: float = 95.0, tol_soft: float = 155.0) -> Image.Image:
    """Border-seeded flood-fill chroma key + edge feather + color despill."""
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    h, w, _ = rgb.shape

    # Sample actual border median as exact background key color (handles slight compression drift)
    border = np.concatenate([rgb[0, :, :], rgb[h - 1, :, :], rgb[:, 0, :], rgb[:, w - 1, :]], axis=0)
    key_col = np.median(border, axis=0)
    if key_mode == "magenta":
        # Verify border is actually magenta-ish; else fallback
        if key_col[0] < 140 or key_col[2] < 140 or key_col[1] > 140:
            key_col = np.array([255.0, 0.0, 255.0], dtype=np.float32)
    elif key_mode == "green":
        if key_col[1] < 140 or key_col[0] > 140 or key_col[2] > 140:
            key_col = np.array([0.0, 255.0, 0.0], dtype=np.float32)

    diff = rgb - key_col[None, None, :]
    # Slight channel weighting tuned for chroma purity
    dist = np.sqrt(diff[:, :, 0] ** 2 + diff[:, :, 1] ** 2 + diff[:, :, 2] ** 2)

    # Also detect strong background hue affinity for flood fill
    if key_mode == "magenta":
        chroma_score = (rgb[:, :, 0] + rgb[:, :, 2]) * 0.5 - rgb[:, :, 1]
        is_bg_cand = (dist < tol_soft) | ((chroma_score > 115.0) & (rgb[:, :, 1] < 115.0))
    else:
        chroma_score = rgb[:, :, 1] - (rgb[:, :, 0] + rgb[:, :, 2]) * 0.5
        is_bg_cand = (dist < tol_soft) | ((chroma_score > 105.0) & (rgb[:, :, 0] < 135.0) & (rgb[:, :, 2] < 135.0))

    # Border-seeded flood fill to protect interior matching colors (like glowing spirit eyes/wings)
    bg = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if is_bg_cand[0, x]:
            bg[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x]:
            bg[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not bg[y, 0]:
            bg[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not bg[y, w - 1]:
            bg[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and is_bg_cand[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))

    alpha = np.where(bg, 0.0, 255.0).astype(np.float32)

    # Smooth edge feather + remove residual chroma holes inside portal arches etc.
    # For portal arch interior hollows, allow strong pure key color to clear cleanly
    inner_pure = (dist < tol_hard * 0.72)
    alpha = np.where(inner_pure, 0.0, alpha)

    # Soft ramp near background boundary
    alpha_img = Image.fromarray(alpha.astype(np.uint8), "L")
    alpha_soft = np.asarray(alpha_img.filter(ImageFilter.GaussianBlur(radius=0.85)), dtype=np.float32)
    alpha = np.where(alpha < 10.0, 0.0, np.clip((alpha_soft - 18.0) * 1.15, 0.0, 255.0))

    # Color despill on semi-opaque & edge pixels (kills neon magenta/green fringes!)
    out_rgb = rgb.copy()
    if key_mode == "magenta":
        spill = np.maximum(0.0, np.minimum(out_rgb[:, :, 0], out_rgb[:, :, 2]) - out_rgb[:, :, 1] * 1.08)
        edge_zone = (alpha < 252.0) | (chroma_score > 78.0)
        out_rgb[:, :, 0] = np.where(edge_zone, np.maximum(out_rgb[:, :, 1], out_rgb[:, :, 0] - spill * 0.92), out_rgb[:, :, 0])
        out_rgb[:, :, 2] = np.where(edge_zone, np.maximum(out_rgb[:, :, 1], out_rgb[:, :, 2] - spill * 0.92), out_rgb[:, :, 2])
    else:
        spill = np.maximum(0.0, out_rgb[:, :, 1] - np.maximum(out_rgb[:, :, 0], out_rgb[:, :, 2]) * 1.05)
        edge_zone = (alpha < 252.0) | (chroma_score > 65.0)
        out_rgb[:, :, 1] = np.where(edge_zone, out_rgb[:, :, 1] - spill * 0.95, out_rgb[:, :, 1])

    rgba = np.dstack([np.clip(out_rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def trim_and_resize(rgba: Image.Image, max_dim: int = 512, pad: int = 8) -> Image.Image:
    arr = np.asarray(rgba)
    ys, xs = np.where(arr[:, :, 3] > 18)
    if len(xs) == 0:
        return rgba
    x0, x1 = max(0, int(xs.min()) - pad), min(arr.shape[1], int(xs.max()) + pad + 1)
    y0, y1 = max(0, int(ys.min()) - pad), min(arr.shape[0], int(ys.max()) + pad + 1)
    cropped = rgba.crop((x0, y0, x1, y1))
    cw, ch = cropped.size
    scale = min(1.0, float(max_dim) / float(max(cw, ch)))
    if scale < 1.0:
        cropped = cropped.resize((max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))), Image.Resampling.LANCZOS)
    return cropped


def split_horizontal_sheet(rgba: Image.Image, expected_count: int, min_col_pixels: int = 4) -> list[Image.Image]:
    arr = np.asarray(rgba)
    col_sum = (arr[:, :, 3] > 28).sum(axis=0)
    active = col_sum >= min_col_pixels
    segments = []
    in_seg = False
    start = 0
    for x in range(len(active)):
        if active[x] and not in_seg:
            start = x
            in_seg = True
        elif not active[x] and in_seg:
            if x - start > 18:
                segments.append((start, x))
            in_seg = False
    if in_seg and len(active) - start > 18:
        segments.append((start, len(active)))

    # Fallback: merge tiny fragments or evenly split if touching
    if len(segments) > expected_count:
        segments.sort(key=lambda s: s[1] - s[0], reverse=True)
        segments = sorted(segments[:expected_count], key=lambda s: s[0])
    elif len(segments) < expected_count:
        w = rgba.size[0]
        step = w // expected_count
        segments = [(i * step, (i + 1) * step) for i in range(expected_count)]

    out = []
    for x0, x1 in segments:
        out.append(rgba.crop((x0, 0, x1, rgba.size[1])))
    return out


def make_fg_bokeh(src_rgba: Image.Image, dst_name: str, target_max: int = 640, blur_radius: float = 9.5) -> None:
    """Create a deep twilight blurred foreground silhouette for Ori DoF parallax."""
    resized = trim_and_resize(src_rgba, max_dim=target_max, pad=24)
    arr = np.asarray(resized, dtype=np.float32)
    alpha = arr[:, :, 3] * 0.92
    # Deep twilight silhouette tint
    sil = np.zeros_like(arr)
    sil[:, :, 0] = 6.0
    sil[:, :, 1] = 18.0
    sil[:, :, 2] = 28.0
    sil[:, :, 3] = alpha
    out = Image.fromarray(np.clip(sil, 0, 255).astype(np.uint8), "RGBA")
    out = out.filter(ImageFilter.GaussianBlur(radius=blur_radius))
    out.save(os.path.join(OUT_DIR, dst_name), optimize=True)
    print(f"  [FG BOKEH] {dst_name}: {out.size[0]}x{out.size[1]}")


def print_stat(name: str, img: Image.Image) -> None:
    arr = np.asarray(img)
    cov = float((arr[:, :, 3] > 24).mean()) * 100.0 if arr.shape[2] == 4 else 100.0
    print(f"  [OK] {name}: {img.size[0]}x{img.size[1]} | opaque={cov:.1f}%")


def main() -> None:
    ensure_out()
    print("=== Project Knight Art Processing Pipeline ===")

    # 1. Far parallax vistas
    for src, dst in [
        ("bg_glimmerwood_far.png", "bg_glimmerwood_far.png"),
        ("bg_shrine_far.png", "bg_shrine_far.png"),
        ("bg_boss_far.png", "bg_boss_far.png"),
    ]:
        if os.path.exists(os.path.join(RAW_DIR, src)):
            make_seamless_vista(src, dst)
        else:
            print(f"  [WARN] Missing raw vista: {src}")

    # 2. Seamless mossy earth ground tile + normal map
    if os.path.exists(os.path.join(RAW_DIR, "tex_mossy_earth.png")):
        make_seamless_tile_and_normal("tex_mossy_earth.png", "tex_mossy_earth.png", size=512, normal_strength=2.8)

    # 3. Moss trim horizontal strip + normal map
    moss_raw = os.path.join(RAW_DIR, "tex_moss_trim.png")
    if os.path.exists(moss_raw):
        cut = chroma_flood_cutout(Image.open(moss_raw), key_mode="magenta")
        trimmed = trim_and_resize(cut, max_dim=1024, pad=4)
        trimmed.save(os.path.join(OUT_DIR, "tex_moss_trim.png"), optimize=True)
        generate_alpha_normal(trimmed, "tex_moss_trim_n.png", strength=2.2)
        print_stat("tex_moss_trim.png", trimmed)

    # 4. Midground trees sheet -> tree_mid_1, tree_mid_2 (+ normals & FG branch bokeh)
    trees_raw = os.path.join(RAW_DIR, "prop_mid_trees.png")
    if os.path.exists(trees_raw):
        cut = chroma_flood_cutout(Image.open(trees_raw), key_mode="magenta")
        parts = split_horizontal_sheet(cut, 2)
        for i, p in enumerate(parts):
            t_img = trim_and_resize(p, max_dim=920, pad=6)
            name = f"tree_mid_{i + 1}.png"
            t_img.save(os.path.join(OUT_DIR, name), optimize=True)
            generate_alpha_normal(t_img, f"tree_mid_{i + 1}_n.png", strength=2.5)
            print_stat(name, t_img)
        make_fg_bokeh(parts[0], "fg_silhouette_branch.png", target_max=760, blur_radius=10.5)

    # 5. Flora prop sheet -> mushroom, fern, crystal, lantern (+ FG fern bokeh)
    flora_raw = os.path.join(RAW_DIR, "prop_flora_set.png")
    if os.path.exists(flora_raw):
        cut = chroma_flood_cutout(Image.open(flora_raw), key_mode="magenta")
        names = ["flora_mushroom.png", "flora_fern.png", "flora_crystal.png", "flora_lantern.png"]
        parts = split_horizontal_sheet(cut, 4)
        for name, p in zip(names, parts):
            f_img = trim_and_resize(p, max_dim=320, pad=6)
            f_img.save(os.path.join(OUT_DIR, name), optimize=True)
            print_stat(name, f_img)
        make_fg_bokeh(parts[1], "fg_silhouette_fern.png", target_max=520, blur_radius=8.0)

    # 6. Shrines & portal sheet -> portal_arch, sanctuary_altar, relic_pedestal (+ normals)
    shrines_raw = os.path.join(RAW_DIR, "prop_shrines_and_portal.png")
    if os.path.exists(shrines_raw):
        cut = chroma_flood_cutout(Image.open(shrines_raw), key_mode="magenta")
        names = ["portal_arch.png", "sanctuary_altar.png", "relic_pedestal.png"]
        parts = split_horizontal_sheet(cut, 3)
        for name, p in zip(names, parts):
            s_img = trim_and_resize(p, max_dim=460, pad=6)
            s_img.save(os.path.join(OUT_DIR, name), optimize=True)
            generate_alpha_normal(s_img, name.replace(".png", "_n.png"), strength=2.6)
            print_stat(name, s_img)

    # 7. Characters & Boss sprites
    char_specs = [
        ("char_spirit_knight.png", "magenta", 384),
        ("char_bramble_stalker.png", "magenta", 384),
        ("char_spore_wisp.png", "green", 320),
        ("char_root_warden.png", "magenta", 512),
    ]
    for fname, key_mode, max_d in char_specs:
        raw_p = os.path.join(RAW_DIR, fname)
        if os.path.exists(raw_p):
            cut = chroma_flood_cutout(Image.open(raw_p), key_mode=key_mode)
            c_img = trim_and_resize(cut, max_dim=max_d, pad=8)
            c_img.save(os.path.join(OUT_DIR, fname), optimize=True)
            print_stat(fname, c_img)
        else:
            print(f"  [WARN] Missing raw character: {fname}")

    # 8. Painted 8-pose silver-haired heroine sprites + Sobel normal maps
    heroine_dir = os.path.join(OUT_DIR, "heroine")
    heroine_stems = [
        "heroine_idle",
        "heroine_run_1",
        "heroine_run_2",
        "heroine_jump",
        "heroine_fall",
        "heroine_slash",
        "heroine_dash",
        "heroine_focus",
    ]
    for stem in heroine_stems:
        raw_jpg = os.path.join(RAW_DIR, f"{stem}.jpg")
        raw_png = os.path.join(RAW_DIR, f"{stem}.png")
        src_p = raw_jpg if os.path.exists(raw_jpg) else (raw_png if os.path.exists(raw_png) else "")
        if src_p:
            process_heroine_pose(src_p, heroine_dir, stem)
        else:
            print(f"  [WARN] Missing raw heroine pose: {stem}")

    print("=== Done ===")


if __name__ == "__main__":
    main()
