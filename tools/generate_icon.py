"""Generate Project Knight's Plan A App Icon (Luminous Blade x Crescent Emblem).

Outputs:
  - assets/art/app_icon.png   (1024x1024 full-bleed, safe central 68% zone)
  - assets/art/app_icon.ico   (16/32/48/64/128/256 multi-size Windows icon)
  - assets/art/app_icon.icns  (macOS icon via iconutil when available)
"""
from __future__ import annotations

import math
import os
import shutil
import subprocess
import tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "art")
SIZE = 2048  # 2x supersampling -> Lanczos downsample to 1024x1024


def radial_gradient(size: int, center: tuple[float, float], radius: float,
                    c_inner: tuple[float, float, float], c_outer: tuple[float, float, float],
                    power: float = 1.6) -> np.ndarray:
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dx = (xx - center[0]) / radius
    dy = (yy - center[1]) / radius
    dist = np.clip(np.sqrt(dx * dx + dy * dy), 0.0, 1.0) ** power
    out = np.empty((size, size, 3), dtype=np.float32)
    for ch in range(3):
        out[:, :, ch] = c_inner[ch] * (1.0 - dist) + c_outer[ch] * dist
    return out


def add_glow_circle(canvas: Image.Image, cx: float, cy: float, r: float,
                    color: tuple[int, int, int, int], blur: float) -> None:
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    if blur > 0:
        layer = layer.filter(ImageFilter.GaussianBlur(blur))
    canvas.alpha_composite(layer)


def rotate_pts(pts: list[tuple[float, float]], cx: float, cy: float, angle_rad: float) -> list[tuple[float, float]]:
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    res = []
    for x, y in pts:
        res.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return res


def make_squircle_icon(
    base_rgba: Image.Image,
    canvas_size: int,
    tile_ratio: float,
    superellipse_n: float,
    shadow_offset_y: float,
    shadow_blur: float,
    shadow_alpha: float,
) -> Image.Image:
    """Place base_rgba inside an antialiased continuous superellipse tile on a transparent canvas."""
    tile_px = int(round(canvas_size * tile_ratio))
    ss = 2  # 2x supersampled mask for razor-clean edges
    m_size = tile_px * ss
    c = (m_size - 1) * 0.5
    half = m_size * 0.5 - 1.0
    yy, xx = np.mgrid[0:m_size, 0:m_size].astype(np.float32)
    nx = np.abs((xx - c) / half)
    ny = np.abs((yy - c) / half)
    dist = (nx ** superellipse_n + ny ** superellipse_n) ** (1.0 / superellipse_n)
    # Smooth ~1.5px transition at 2x resolution
    edge_w = 1.5 / max(half, 1.0)
    alpha_f = np.clip((1.0 - dist) / edge_w + 0.5, 0.0, 1.0)
    mask_hi = Image.fromarray((alpha_f * 255.0).astype(np.uint8), "L")
    mask = mask_hi.resize((tile_px, tile_px), Image.Resampling.LANCZOS)

    # Subtle glass bevel highlight ring along inner squircle contour
    rim_outer = alpha_f
    rim_inner_scale = 1.0 - (3.0 / max(half, 1.0))
    rim_inner = np.clip((rim_inner_scale - dist) / edge_w + 0.5, 0.0, 1.0)
    rim_band = np.clip(rim_outer - rim_inner, 0.0, 1.0)
    # Stronger highlight at top edge, softer at sides/bottom
    vert_weight = np.clip(1.05 - (yy / max(m_size - 1, 1)) * 0.72, 0.25, 1.0)
    rim_alpha = np.clip(rim_band * vert_weight * 55.0, 0.0, 255.0)
    rim_hi = np.zeros((m_size, m_size, 4), dtype=np.uint8)
    rim_hi[:, :, 0] = 210
    rim_hi[:, :, 1] = 245
    rim_hi[:, :, 2] = 255
    rim_hi[:, :, 3] = rim_alpha.astype(np.uint8)
    rim_layer = Image.fromarray(rim_hi, "RGBA").resize((tile_px, tile_px), Image.Resampling.LANCZOS)

    tile = base_rgba.resize((tile_px, tile_px), Image.Resampling.LANCZOS).convert("RGBA")
    tile.alpha_composite(rim_layer)
    tile.putalpha(mask)

    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    ox = (canvas_size - tile_px) // 2
    oy = (canvas_size - tile_px) // 2

    if shadow_alpha > 0.0:
        sh_mask = mask.point(lambda a: int(round(a * shadow_alpha)))
        sh_img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
        sh_fill = Image.new("RGBA", (tile_px, tile_px), (0, 0, 0, 255))
        sh_fill.putalpha(sh_mask)
        sh_img.paste(sh_fill, (ox, int(round(oy + shadow_offset_y))))
        if shadow_blur > 0.0:
            sh_img = sh_img.filter(ImageFilter.GaussianBlur(shadow_blur))
        canvas.alpha_composite(sh_img)

    canvas.alpha_composite(tile, (ox, oy))
    return canvas


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    cx = cy = SIZE * 0.5

    # 1. Full-bleed midnight-indigo -> abyssal-teal painted sky backdrop (zero baked border!)
    bg_arr = radial_gradient(SIZE, (cx * 0.96, cy * 0.88), SIZE * 0.80,
                             (20.0, 56.0, 88.0), (5.0, 12.0, 26.0), power=1.35)
    # Subtle soft nebula teal haze behind emblem
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    neb = np.exp(-(((xx - cx) / (SIZE * 0.34)) ** 2 + ((yy - cy * 0.96) / (SIZE * 0.36)) ** 2))
    bg_arr[:, :, 0] += neb * 14.0
    bg_arr[:, :, 1] += neb * 54.0
    bg_arr[:, :, 2] += neb * 72.0
    base = Image.fromarray(np.clip(bg_arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # 2. Outer subtle aura glow & celestial energy ring (central 68% safe zone)
    add_glow_circle(base, cx, cy, SIZE * 0.25, (64, 218, 240, 62), blur=SIZE * 0.09)
    add_glow_circle(base, cx + SIZE * 0.03, cy - SIZE * 0.06, SIZE * 0.14, (240, 210, 132, 42), blur=SIZE * 0.065)

    # Fine golden energy ring
    ring_glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    rg = ImageDraw.Draw(ring_glow)
    r_outer = SIZE * 0.305
    rg.ellipse((cx - r_outer, cy - r_outer, cx + r_outer, cy + r_outer),
               outline=(118, 230, 244, 155), width=18)
    ring_soft = ring_glow.filter(ImageFilter.GaussianBlur(24))
    base.alpha_composite(ring_soft)
    base.alpha_composite(ring_glow)

    # 3. Sculpted Pale-Gold & Cyan Crescent Arc wrapping left-bottom to top
    cres_glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    cres = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cres)
    rc_out = SIZE * 0.268
    cd.ellipse((cx - rc_out, cy - rc_out, cx + rc_out, cy + rc_out), fill=(246, 224, 158, 255))
    # Carve inner offset circle to form razor-clean crescent
    off_x, off_y = SIZE * 0.068, -SIZE * 0.056
    rc_in = SIZE * 0.236
    cd.ellipse((cx + off_x - rc_in, cy + off_y - rc_in, cx + off_x + rc_in, cy + off_y + rc_in), fill=(0, 0, 0, 0))
    # Subtle outer cyan rim along crescent
    cres_glow.alpha_composite(cres)
    cres_blur = cres_glow.filter(ImageFilter.GaussianBlur(30))
    # Tint blur slightly gold-cyan
    cb = np.asarray(cres_blur, dtype=np.float32)
    cb[:, :, 0] *= 0.85
    cb[:, :, 1] = np.clip(cb[:, :, 1] * 1.05, 0, 255)
    cb[:, :, 2] = np.clip(cb[:, :, 2] * 1.25, 0, 255)
    cb[:, :, 3] *= 0.72
    base.alpha_composite(Image.fromarray(cb.astype(np.uint8), "RGBA"))
    base.alpha_composite(cres)

    # 4. Crisp Diagonal Luminous Blade (bottom-left -> top-right, -44 deg)
    ang = math.radians(-44.0)
    blade_glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    blade_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blade_layer)

    # Blade body coordinates relative to (cx, cy) along +X before rotation
    blade_outline = [
        (-SIZE * 0.145, -SIZE * 0.036),
        (SIZE * 0.195, -SIZE * 0.022),
        (SIZE * 0.300, 0.0),          # needle tip
        (SIZE * 0.195, SIZE * 0.022),
        (-SIZE * 0.145, SIZE * 0.036),
    ]
    blade_shadow_half = [
        (-SIZE * 0.142, 0.0),
        (SIZE * 0.300, 0.0),
        (SIZE * 0.195, SIZE * 0.022),
        (-SIZE * 0.142, SIZE * 0.036),
    ]
    blade_light_half = [
        (-SIZE * 0.142, -SIZE * 0.036),
        (SIZE * 0.195, -SIZE * 0.022),
        (SIZE * 0.300, 0.0),
        (-SIZE * 0.142, 0.0),
    ]
    # Guard (ornate diamond wings)
    guard_pts = [
        (-SIZE * 0.155, -SIZE * 0.105),
        (-SIZE * 0.128, -SIZE * 0.038),
        (-SIZE * 0.120, 0.0),
        (-SIZE * 0.128, SIZE * 0.038),
        (-SIZE * 0.155, SIZE * 0.105),
        (-SIZE * 0.175, SIZE * 0.034),
        (-SIZE * 0.178, 0.0),
        (-SIZE * 0.175, -SIZE * 0.034),
    ]
    # Grip + Pommel
    grip_pts = [
        (-SIZE * 0.258, -SIZE * 0.017),
        (-SIZE * 0.168, -SIZE * 0.020),
        (-SIZE * 0.168, SIZE * 0.020),
        (-SIZE * 0.258, SIZE * 0.017),
    ]
    pommel_c = rotate_pts([(-SIZE * 0.278, 0.0)], cx, cy, ang)[0]

    # Soft cyan glow behind blade
    gd = ImageDraw.Draw(blade_glow)
    gd.polygon(rotate_pts(blade_outline, cx, cy, ang), fill=(94, 242, 255, 195))
    base.alpha_composite(blade_glow.filter(ImageFilter.GaussianBlur(38)))

    # Dark crisp ink rim behind whole weapon for readability at 32x32
    ink = (10, 20, 38, 255)
    bd.polygon(rotate_pts(grip_pts, cx, cy, ang), fill=(36, 44, 68, 255), outline=ink, width=8)
    bd.ellipse((pommel_c[0] - 54, pommel_c[1] - 54, pommel_c[0] + 54, pommel_c[1] + 54),
               fill=(238, 208, 134, 255), outline=ink, width=10)
    bd.ellipse((pommel_c[0] - 24, pommel_c[1] - 24, pommel_c[0] + 24, pommel_c[1] + 24),
               fill=(120, 246, 255, 255))

    bd.polygon(rotate_pts(blade_outline, cx, cy, ang), fill=(215, 242, 255, 255), outline=ink, width=12)
    bd.polygon(rotate_pts(blade_light_half, cx, cy, ang), fill=(246, 252, 255, 255))
    bd.polygon(rotate_pts(blade_shadow_half, cx, cy, ang), fill=(116, 198, 226, 255))
    # Specular core ridge line
    ridge_a = rotate_pts([(-SIZE * 0.132, 0.0)], cx, cy, ang)[0]
    ridge_b = rotate_pts([(SIZE * 0.275, 0.0)], cx, cy, ang)[0]
    bd.line([ridge_a, ridge_b], fill=(255, 255, 255, 245), width=12)

    bd.polygon(rotate_pts(guard_pts, cx, cy, ang), fill=(242, 214, 138, 255), outline=ink, width=10)
    # Central cyan gem in crossguard
    gem_c = rotate_pts([(-SIZE * 0.150, 0.0)], cx, cy, ang)[0]
    bd.ellipse((gem_c[0] - 34, gem_c[1] - 34, gem_c[0] + 34, gem_c[1] + 34),
               fill=(110, 248, 255, 255), outline=(14, 34, 58, 255), width=6)
    bd.ellipse((gem_c[0] - 14, gem_c[1] - 18, gem_c[0] + 4, gem_c[1]),
               fill=(255, 255, 255, 235))

    base.alpha_composite(blade_layer)

    # 5. Crisp 4-point star flare near blade tip & drifting firefly motes
    tip_pt = rotate_pts([(SIZE * 0.240, 0.0)], cx, cy, ang)[0]
    add_glow_circle(base, tip_pt[0], tip_pt[1], 72, (145, 252, 255, 190), blur=48)
    star = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(star)
    sx, sy = tip_pt
    for pts in [
        [(sx, sy - 92), (sx + 16, sy), (sx, sy + 92), (sx - 16, sy)],
        [(sx - 92, sy), (sx, sy - 16), (sx + 92, sy), (sx, sy + 16)],
    ]:
        sd.polygon(pts, fill=(248, 255, 255, 240))
    base.alpha_composite(star)

    motes = [
        (0.27, 0.30, 20, (124, 248, 255, 235)),
        (0.75, 0.28, 16, (255, 234, 164, 235)),
        (0.26, 0.72, 14, (132, 248, 255, 210)),
        (0.72, 0.74, 22, (118, 244, 255, 225)),
        (0.60, 0.20, 12, (150, 252, 255, 200)),
        (0.80, 0.54, 13, (255, 226, 152, 215)),
        (0.20, 0.50, 15, (255, 228, 158, 205)),
        (0.46, 0.80, 12, (138, 248, 255, 195)),
    ]
    for mx, my, mr, mcol in motes:
        add_glow_circle(base, SIZE * mx, SIZE * my, mr * 2.4, (mcol[0], mcol[1], mcol[2], 95), blur=mr * 1.4)
        add_glow_circle(base, SIZE * mx, SIZE * my, mr, mcol, blur=2.0)

    # 6. Downsample cleanly to 1024x1024 PNG (full-bleed for Godot / Linux / iOS / Android)
    icon_1024_rgba = base.resize((1024, 1024), Image.Resampling.LANCZOS)
    icon_1024 = icon_1024_rgba.convert("RGB")
    png_path = os.path.join(OUT_DIR, "app_icon.png")
    icon_1024.save(png_path, optimize=True)
    print(f"[OK] {png_path} ({os.path.getsize(png_path) / 1024:.1f} KB)")

    # 7. Multi-resolution Windows ICO (Windows 11 gentle rounded-square silhouette)
    win_icon = make_squircle_icon(
        icon_1024_rgba,
        canvas_size=1024,
        tile_ratio=0.92,
        superellipse_n=6.0,
        shadow_offset_y=4.0,
        shadow_blur=8.0,
        shadow_alpha=0.24,
    )
    ico_path = os.path.join(OUT_DIR, "app_icon.ico")
    win_icon.save(ico_path, format="ICO", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print(f"[OK] {ico_path} ({os.path.getsize(ico_path) / 1024:.1f} KB)")

    # 8. macOS ICNS via iconutil (Apple HIG 824/1024 squircle + transparent margin + soft drop shadow)
    if shutil.which("iconutil"):
        mac_icon = make_squircle_icon(
            icon_1024_rgba,
            canvas_size=1024,
            tile_ratio=824.0 / 1024.0,
            superellipse_n=5.0,
            shadow_offset_y=10.0,
            shadow_blur=14.0,
            shadow_alpha=0.36,
        )
        with tempfile.TemporaryDirectory() as tmp:
            iconset = os.path.join(tmp, "app_icon.iconset")
            os.makedirs(iconset, exist_ok=True)
            for sz in (16, 32, 128, 256, 512):
                mac_icon.resize((sz, sz), Image.Resampling.LANCZOS).save(os.path.join(iconset, f"icon_{sz}x{sz}.png"))
                mac_icon.resize((sz * 2, sz * 2), Image.Resampling.LANCZOS).save(os.path.join(iconset, f"icon_{sz}x{sz}@2x.png"))
            icns_path = os.path.join(OUT_DIR, "app_icon.icns")
            subprocess.run(["iconutil", "-c", "icns", iconset, "-o", icns_path], check=True)
            print(f"[OK] {icns_path} ({os.path.getsize(icns_path) / 1024:.1f} KB)")
    else:
        print("[SKIP] iconutil not found; skipping .icns")


if __name__ == "__main__":
    main()
