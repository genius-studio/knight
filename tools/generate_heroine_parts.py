#!/usr/bin/env python3
"""High-craft supersampled painterly anime heroine parts + detailed enemy sprites.

Heroine aesthetic: Silver-haired luminous maiden (Ender Lilies Lily x Ori).
Features parted bangs revealing large expressive glowing sapphire-cyan eyes,
soft anime lineart, silky layered hair sheen, graceful pleated moonlit dress,
and textured painterly bark/carapace shading on Thorn Sentinel & Vine Hopper.
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERO_DIR = os.path.join(ROOT, "assets", "art", "heroine")
ART_DIR = os.path.join(ROOT, "assets", "art")


def ensure_dirs() -> None:
    os.makedirs(HERO_DIR, exist_ok=True)
    os.makedirs(ART_DIR, exist_ok=True)


def bezier_curve(ctrl_pts: list[tuple[float, float]], steps: int = 24) -> list[tuple[float, float]]:
    pts = []
    n = len(ctrl_pts) - 1
    for i in range(steps + 1):
        t = i / steps
        x, y = 0.0, 0.0
        for k, (px, py) in enumerate(ctrl_pts):
            bern = math.comb(n, k) * (t ** k) * ((1.0 - t) ** (n - k))
            x += bern * px
            y += bern * py
        pts.append((x, y))
    return pts


def painterly_fill(mask_img: Image.Image, top_col, bot_col, grain_amp: float = 0.0, outline_col=None, outline_w: int = 5, seed: int = 1, rim_col=None, rim_str: float = 0.35) -> Image.Image:
    w, h = mask_img.size
    m = np.asarray(mask_img, dtype=np.float32) / 255.0
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]
    out = np.zeros((h, w, 4), dtype=np.float32)
    t_mix = np.clip(yy * 0.8 + xx * 0.2, 0.0, 1.0)
    for c in range(3):
        out[:, :, c] = top_col[c] * (1.0 - t_mix) + bot_col[c] * t_mix

    # Optional organic painterly bark/cloth brushwork grain
    if grain_amp > 0.001:
        rng = np.random.default_rng(seed)
        low_noise = rng.normal(0.0, 1.0, (max(4, h // 18), max(4, w // 12))).astype(np.float32)
        n_img = Image.fromarray(np.clip((low_noise * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8), "L").resize((w, h), Image.Resampling.BICUBIC)
        grain = (np.asarray(n_img, dtype=np.float32) / 255.0 - 0.5) * 2.0 * grain_amp
        for c in range(3):
            out[:, :, c] = np.clip(out[:, :, c] * (1.0 + grain), 0, 255)

    # Inner soft bevel/ambient occlusion & rim light
    blurred = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(radius=max(3, w // 28))), dtype=np.float32) / 255.0
    edge = np.clip((m - blurred) * 2.2, 0.0, 1.0)
    if rim_col is not None:
        for c in range(3):
            out[:, :, c] = out[:, :, c] * (1.0 - edge * rim_str) + rim_col[c] * (edge * rim_str)

    if outline_col is not None and outline_w > 0:
        dil = np.asarray(mask_img.filter(ImageFilter.MaxFilter(outline_w * 2 + 1)), dtype=np.float32) / 255.0
        ring = np.clip(dil - m, 0.0, 1.0)
        res_a = np.clip(m + ring, 0.0, 1.0)
        for c in range(3):
            out[:, :, c] = (out[:, :, c] * m + outline_col[c] * ring) / np.maximum(res_a, 1e-4)
        out[:, :, 3] = res_a * 255.0
    else:
        out[:, :, 3] = m * 255.0
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def save_ss(img: Image.Image, path: str, final_size: tuple[int, int]) -> None:
    out = img.resize(final_size, Image.Resampling.LANCZOS)
    out.save(path, optimize=True)
    print(f"  [OK] {os.path.relpath(path, ROOT)}: {final_size[0]}x{final_size[1]}")


def generate_alpha_normal(rgba_path: str, normal_path: str, strength: float = 2.6) -> None:
    arr = np.asarray(Image.open(rgba_path).convert("RGBA"), dtype=np.float32)
    lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
    alpha = arr[:, :, 3] / 255.0
    hmap = lum * 0.72 + alpha * 0.28
    p = np.pad(hmap, 1, mode="edge")
    dx = ((p[0:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:]) - (p[0:-2, 0:-2] + 2.0 * p[1:-1, 0:-2] + p[2:, 0:-2])) * 0.25
    dy = ((p[2:, 0:-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:]) - (p[0:-2, 0:-2] + 2.0 * p[0:-2, 1:-1] + p[0:-2, 2:])) * 0.25
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(nx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nmap = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=2)
    nmap = np.where((alpha > 0.02)[:, :, None], nmap, np.array([0.5, 0.5, 1.0], dtype=np.float32))
    Image.fromarray(np.clip(nmap * 255.0, 0, 255).astype(np.uint8), "RGB").save(normal_path, optimize=True)


def make_head(blink: bool = False) -> Image.Image:
    S = 512
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Back silver hair tuck framing cheek
    bm = Image.new("L", (S, S), 0)
    bd = ImageDraw.Draw(bm)
    bd.polygon(
        bezier_curve([(160, 145), (105, 255), (125, 385), (175, 448)], 18)
        + bezier_curve([(175, 448), (225, 395), (222, 275), (235, 165)], 16),
        fill=255
    )
    canvas.alpha_composite(painterly_fill(bm, (214, 232, 248), (112, 152, 198), outline_col=(62, 86, 124), outline_w=5, rim_col=(245, 254, 255), rim_str=0.45))

    # Delicate anime 3/4 face facing RIGHT (clean jawline, bright porcelain skin)
    fm = Image.new("L", (S, S), 0)
    fd = ImageDraw.Draw(fm)
    face_pts = (
        bezier_curve([(202, 156), (318, 140), (376, 196), (372, 270)], 18)
        + bezier_curve([(372, 270), (368, 326), (336, 368), (306, 378)], 18)
        + bezier_curve([(306, 378), (252, 372), (208, 328), (192, 256)], 18)
        + [(192, 186)]
    )
    fd.polygon(face_pts, fill=255)
    face = painterly_fill(fm, (255, 248, 248), (238, 224, 234), outline_col=(92, 108, 144), outline_w=4, rim_col=(255, 255, 255), rim_str=0.35)
    # Soft warm peach-rose cheek blush
    blush = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bld = ImageDraw.Draw(blush)
    bld.ellipse((288, 304, 344, 330), fill=(255, 162, 186, 105))
    bld.ellipse((220, 308, 260, 328), fill=(255, 162, 186, 65))
    blush = blush.filter(ImageFilter.GaussianBlur(radius=9))
    face.alpha_composite(blush)
    # Tiny delicate anime nose & calm confident smile
    fline = ImageDraw.Draw(face)
    fline.line([(356, 286), (360, 294), (354, 298)], fill=(154, 134, 152, 215), width=4)
    fline.arc((316, 326, 344, 342), 15, 165, fill=(184, 118, 138, 235), width=4)
    canvas.alpha_composite(face)

    # Large radiant anime eyes — COMPLETELY CLEAR & UNOBSTRUCTED below parted bangs!
    ed = ImageDraw.Draw(canvas)
    if blink:
        ed.arc((272, 252, 344, 292), 16, 164, fill=(52, 72, 108, 255), width=9)
        ed.line([(272, 262), (258, 252)], fill=(52, 72, 108, 240), width=6)
        ed.arc((212, 254, 254, 288), 18, 162, fill=(64, 84, 118, 240), width=7)
    else:
        # Near (right) large expressive eye
        ed.ellipse((274, 224, 346, 296), fill=(252, 254, 255, 255))
        im = Image.new("L", (S, S), 0)
        ImageDraw.Draw(im).ellipse((284, 228, 342, 294), fill=255)
        iris = painterly_fill(im, (18, 56, 118), (92, 252, 250), rim_col=(188, 255, 255), rim_str=0.55)
        ipd = ImageDraw.Draw(iris)
        ipd.ellipse((300, 244, 330, 280), fill=(12, 32, 76, 255))
        ipd.arc((292, 252, 336, 290), 18, 162, fill=(210, 255, 255, 245), width=6)
        # Starlight catchlights
        ipd.ellipse((318, 232, 338, 252), fill=(255, 255, 255, 255))
        ipd.ellipse((294, 272, 308, 286), fill=(235, 255, 255, 245))
        canvas.alpha_composite(iris)
        ed.arc((270, 218, 348, 276), 184, 356, fill=(36, 54, 88, 255), width=12)
        ed.line([(344, 234), (358, 222)], fill=(36, 54, 88, 245), width=7)
        ed.arc((278, 252, 342, 298), 20, 155, fill=(78, 108, 146, 190), width=4)
        # Far (left) luminous eye
        ed.ellipse((212, 228, 254, 290), fill=(250, 253, 255, 255))
        im2 = Image.new("L", (S, S), 0)
        ImageDraw.Draw(im2).ellipse((220, 232, 252, 288), fill=255)
        iris2 = painterly_fill(im2, (20, 62, 124), (88, 246, 246), rim_col=(190, 255, 255), rim_str=0.45)
        ipd2 = ImageDraw.Draw(iris2)
        ipd2.ellipse((228, 246, 246, 276), fill=(12, 34, 78, 255))
        ipd2.ellipse((234, 234, 248, 248), fill=(255, 255, 255, 255))
        canvas.alpha_composite(iris2)
        ed.arc((208, 222, 256, 270), 186, 354, fill=(38, 56, 92, 255), width=9)

    # Silky silver-white crown & delicate PARTED bangs (high arch above eyes!)
    hm = Image.new("L", (S, S), 0)
    hd = ImageDraw.Draw(hm)
    # Upper crown dome (stays cleanly above y=214!)
    hd.ellipse((150, 68, 376, 224), fill=255)
    # Left parting wisp sweeping past left cheek
    hd.polygon(
        bezier_curve([(238, 118), (190, 165), (168, 282), (186, 412)], 16)
        + bezier_curve([(186, 412), (218, 342), (216, 244), (248, 162)], 16),
        fill=255
    )
    # Small airy center parting strands stopping ABOVE the brow line!
    hd.polygon(bezier_curve([(256, 122), (266, 168), (264, 224)], 12) + [(244, 198), (236, 152)], fill=255)
    hd.polygon(bezier_curve([(278, 116), (318, 158), (344, 212)], 12) + [(306, 198), (268, 162)], fill=255)
    # Right side sweeping lock framing right temple
    hd.polygon(
        bezier_curve([(332, 116), (376, 166), (384, 258), (366, 304)], 14)
        + [(358, 246), (348, 184), (314, 148)],
        fill=255
    )
    # Swept back airy ahoge/ponytail flare
    hd.polygon(bezier_curve([(164, 112), (82, 148), (44, 232)], 14) + [(94, 212), (154, 182)], fill=255)
    hair = painterly_fill(hm, (248, 253, 255), (176, 208, 236), outline_col=(68, 96, 134), outline_w=5, rim_col=(255, 255, 255), rim_str=0.55)
    # Luminous angel-ring highlight
    sheen = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sheen).arc((176, 102, 344, 186), 205, 325, fill=(224, 255, 255, 205), width=14)
    sheen = sheen.filter(ImageFilter.GaussianBlur(radius=3))
    hair.alpha_composite(sheen)
    hsd = ImageDraw.Draw(hair)
    hsd.line(bezier_curve([(248, 128), (222, 188), (192, 368)], 14), fill=(122, 156, 198, 175), width=4)
    hsd.line(bezier_curve([(292, 114), (326, 156), (342, 202)], 12), fill=(122, 156, 198, 165), width=4)
    canvas.alpha_composite(hair)

    # Delicate crescent-moon hairpin with glowing aqua jewel
    ed.arc((184, 108, 254, 174), 125, 315, fill=(255, 224, 128, 255), width=11)
    ed.ellipse((218, 134, 248, 164), fill=(88, 252, 248, 255))
    ed.ellipse((224, 140, 238, 152), fill=(255, 255, 255, 255))
    return canvas


def make_hair_back() -> Image.Image:
    S = 512
    m = Image.new("L", (S, S), 0)
    pts = (
        bezier_curve([(332, 54), (208, 76), (112, 176), (62, 326)], 20)
        + bezier_curve([(62, 326), (48, 404), (96, 462), (168, 472)], 18)
        + [(162, 396), (220, 464), (272, 434), (252, 356), (326, 406), (362, 286), (370, 154)]
    )
    ImageDraw.Draw(m).polygon(pts, fill=255)
    img = painterly_fill(m, (226, 242, 255), (122, 168, 214), outline_col=(60, 86, 124), outline_w=5, rim_col=(236, 254, 255), rim_str=0.45)
    sd = ImageDraw.Draw(img)
    sd.line(bezier_curve([(284, 108), (186, 206), (122, 378)], 14), fill=(112, 148, 192, 155), width=5)
    sd.line(bezier_curve([(316, 132), (242, 258), (202, 418)], 14), fill=(112, 148, 192, 145), width=5)
    return img


def make_torso_dress() -> Image.Image:
    S = 512
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Graceful curved bell-pleated moonlit dress skirt
    sm = Image.new("L", (S, S), 0)
    skirt_pts = (
        [(194, 202), (310, 202)]
        + bezier_curve([(310, 202), (350, 288), (382, 384)], 16)
        + bezier_curve([(382, 384), (332, 418), (252, 426), (124, 392)], 20)
        + bezier_curve([(124, 392), (160, 294), (194, 202)], 16)
    )
    ImageDraw.Draw(sm).polygon(skirt_pts, fill=255)
    skirt = painterly_fill(sm, (244, 252, 255), (138, 212, 232), outline_col=(58, 92, 124), outline_w=5, rim_col=(255, 255, 255), rim_str=0.45)
    skd = ImageDraw.Draw(skirt)
    # Glowing cyan curved hem trim & delicate folds
    hem = bezier_curve([(132, 382), (252, 416), (374, 376)], 20)
    skd.line(hem, fill=(88, 252, 246, 245), width=10)
    skd.line(bezier_curve([(214, 214), (196, 304), (178, 394)], 12), fill=(128, 174, 206, 165), width=4)
    skd.line(bezier_curve([(252, 214), (252, 312), (250, 412)], 12), fill=(128, 174, 206, 165), width=4)
    skd.line(bezier_curve([(290, 214), (312, 304), (332, 392)], 12), fill=(128, 174, 206, 165), width=4)
    canvas.alpha_composite(skirt)

    # Fitted twilight-teal bodice with gold trim & aqua spirit gem
    bm = Image.new("L", (S, S), 0)
    b_pts = (
        bezier_curve([(200, 88), (252, 76), (304, 88)], 12)
        + bezier_curve([(304, 88), (318, 152), (302, 214)], 12)
        + [(202, 214)]
        + bezier_curve([(202, 214), (186, 152), (200, 88)], 12)
    )
    ImageDraw.Draw(bm).polygon(b_pts, fill=255)
    bodice = painterly_fill(bm, (40, 128, 156), (20, 68, 98), outline_col=(18, 46, 72), outline_w=5, rim_col=(128, 252, 248), rim_str=0.45)
    bpd = ImageDraw.Draw(bodice)
    bpd.line([(198, 206), (306, 206)], fill=(238, 248, 255, 255), width=16)
    bpd.polygon([(252, 114), (268, 134), (252, 156), (236, 134)], fill=(96, 255, 250, 255))
    bpd.polygon([(252, 124), (260, 134), (252, 146), (244, 134)], fill=(255, 255, 255, 255))
    canvas.alpha_composite(bodice)

    # Flowing white-pearl shoulder capelet with gold filigree edge
    cm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(cm).polygon(
        bezier_curve([(160, 112), (252, 62), (344, 112)], 16)
        + bezier_curve([(344, 112), (308, 158), (252, 126), (192, 158)], 16),
        fill=255
    )
    cape = painterly_fill(cm, (250, 254, 255), (176, 222, 238), outline_col=(66, 98, 132), outline_w=5, rim_col=(255, 255, 255), rim_str=0.4)
    ImageDraw.Draw(cape).line(bezier_curve([(192, 150), (252, 120), (310, 150)], 14), fill=(255, 224, 138, 250), width=6)
    canvas.alpha_composite(cape)

    # Neck & flowing back ribbon bow
    nd = ImageDraw.Draw(canvas)
    nd.rectangle((236, 46, 270, 86), fill=(252, 242, 242, 255))
    rm = Image.new("L", (S, S), 0)
    rd = ImageDraw.Draw(rm)
    rd.polygon(bezier_curve([(196, 198), (124, 170), (92, 226)], 12) + [(172, 232)], fill=255)
    rd.polygon(bezier_curve([(194, 214), (108, 268), (126, 304)], 12) + [(188, 248)], fill=255)
    canvas.alpha_composite(painterly_fill(rm, (66, 212, 224), (28, 138, 168), outline_col=(24, 72, 102), outline_w=4))
    nd.ellipse((182, 194, 216, 228), fill=(112, 248, 248, 255), outline=(42, 92, 122, 255), width=4)
    return canvas


def make_leg() -> Image.Image:
    S = 256
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    lm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(lm).polygon([(104, 18), (148, 18), (144, 134), (114, 134)], fill=255)
    c.alpha_composite(painterly_fill(lm, (244, 248, 255), (186, 206, 228), outline_col=(72, 96, 132), outline_w=4))
    bm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bm).polygon([(108, 126), (148, 126), (154, 196), (190, 224), (182, 238), (104, 238), (106, 186)], fill=255)
    boot = painterly_fill(bm, (46, 108, 138), (18, 46, 76), outline_col=(18, 36, 58), outline_w=4, rim_col=(128, 250, 246), rim_str=0.45)
    ImageDraw.Draw(boot).line([(106, 132), (150, 132)], fill=(255, 224, 142, 250), width=7)
    c.alpha_composite(boot)
    return c


def make_arm() -> Image.Image:
    S = 256
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    am = Image.new("L", (S, S), 0)
    ImageDraw.Draw(am).polygon([(92, 34), (142, 34), (170, 168), (128, 182)], fill=255)
    arm = painterly_fill(am, (248, 253, 255), (152, 212, 230), outline_col=(66, 96, 132), outline_w=4)
    gd = ImageDraw.Draw(arm)
    gd.line([(122, 152), (168, 140)], fill=(255, 226, 144, 250), width=6)
    gd.ellipse((134, 166, 174, 204), fill=(252, 242, 242, 255), outline=(108, 122, 152, 255), width=3)
    c.alpha_composite(arm)
    return c


def make_weapon_nail() -> Image.Image:
    W, H = 512, 160
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    d.rectangle((28, 72, 118, 88), fill=(48, 92, 122, 255), outline=(18, 42, 68, 255), width=3)
    d.ellipse((12, 66, 36, 94), fill=(255, 228, 142, 255), outline=(142, 98, 36, 255), width=3)
    d.polygon([(112, 34), (134, 80), (112, 126), (96, 80)], fill=(232, 246, 255, 255), outline=(62, 108, 142, 255), width=4)
    d.ellipse((104, 68, 128, 92), fill=(96, 255, 250, 255))
    bm = Image.new("L", (W, H), 0)
    ImageDraw.Draw(bm).polygon([(126, 62), (412, 71), (496, 80), (412, 89), (126, 98)], fill=255)
    blade = painterly_fill(bm, (242, 255, 255), (108, 232, 250), outline_col=(42, 112, 148), outline_w=3, rim_col=(255, 255, 255), rim_str=0.65)
    ImageDraw.Draw(blade).line([(132, 80), (478, 80)], fill=(255, 255, 255, 250), width=6)
    c.alpha_composite(blade)
    return c


def make_weapon_daggers() -> Image.Image:
    W, H = 512, 160
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    d.rectangle((48, 72, 126, 88), fill=(62, 42, 92, 255), outline=(28, 18, 48, 255), width=3)
    d.polygon([(122, 44), (140, 80), (122, 116), (108, 80)], fill=(208, 164, 255, 255), outline=(72, 42, 118, 255), width=3)
    bm = Image.new("L", (W, H), 0)
    outer = bezier_curve([(130, 60), (260, 20), (412, 72)], 20)
    inner = bezier_curve([(412, 72), (268, 78), (130, 96)], 20)
    ImageDraw.Draw(bm).polygon(outer + inner, fill=255)
    c.alpha_composite(painterly_fill(bm, (230, 210, 255), (96, 246, 244), outline_col=(58, 42, 108), outline_w=3, rim_col=(255, 255, 255), rim_str=0.6))
    return c


def make_weapon_greatsword() -> Image.Image:
    W, H = 512, 200
    c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    d.rectangle((18, 90, 122, 110), fill=(38, 62, 98, 255), outline=(18, 28, 52, 255), width=4)
    d.ellipse((6, 84, 34, 116), fill=(255, 216, 118, 255), outline=(128, 88, 32, 255), width=3)
    d.polygon([(112, 34), (146, 100), (112, 166), (92, 100)], fill=(255, 224, 140, 255), outline=(118, 78, 28, 255), width=4)
    d.ellipse((104, 84, 136, 116), fill=(96, 248, 255, 255))
    bm = Image.new("L", (W, H), 0)
    ImageDraw.Draw(bm).polygon([(138, 66), (420, 74), (504, 100), (420, 126), (138, 134)], fill=255)
    blade = painterly_fill(bm, (218, 250, 255), (72, 188, 242), outline_col=(32, 82, 124), outline_w=4, rim_col=(255, 255, 255), rim_str=0.65)
    bld = ImageDraw.Draw(blade)
    bld.line([(146, 100), (484, 100)], fill=(255, 255, 255, 245), width=10)
    for rx in (190, 245, 300, 355):
        bld.polygon([(rx, 90), (rx + 14, 100), (rx, 110), (rx - 14, 100)], fill=(255, 232, 148, 225))
    c.alpha_composite(blade)
    return c


def make_thorn_sentinel() -> Image.Image:
    """Painterly ancient bark shield guardian with organic curved armor & glowing core."""
    S = 1024
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Curved sturdy gnarled root legs
    lm = Image.new("L", (S, S), 0)
    ld = ImageDraw.Draw(lm)
    ld.polygon(bezier_curve([(310, 620), (290, 780), (262, 926)], 14) + [(436, 926)] + bezier_curve([(418, 770), (434, 620)], 12), fill=255)
    ld.polygon(bezier_curve([(478, 620), (476, 780), (478, 926)], 14) + [(642, 926)] + bezier_curve([(618, 770), (602, 620)], 12), fill=255)
    c.alpha_composite(painterly_fill(lm, (76, 70, 58), (32, 30, 34), grain_amp=0.28, outline_col=(18, 16, 22), outline_w=8, seed=11, rim_col=(96, 168, 128), rim_str=0.32))

    # Heavy organic mossy bark knight torso & shoulder pauldrons
    bm = Image.new("L", (S, S), 0)
    bd = ImageDraw.Draw(bm)
    torso = (
        bezier_curve([(256, 360), (288, 212), (432, 168), (576, 224), (642, 392)], 20)
        + bezier_curve([(642, 392), (630, 548), (604, 686)], 14)
        + [(286, 686)]
        + bezier_curve([(286, 686), (258, 520), (256, 360)], 14)
    )
    bd.polygon(torso, fill=255)
    # Curved horned crown & shoulder spurs
    bd.polygon(bezier_curve([(384, 198), (328, 108), (272, 74)], 12) + [(346, 146), (434, 186)], fill=255)
    bd.polygon(bezier_curve([(518, 204), (582, 104), (638, 78)], 12) + [(592, 152), (558, 216)], fill=255)
    bd.polygon(bezier_curve([(272, 336), (178, 266), (156, 206)], 12) + [(232, 266), (316, 286)], fill=255)
    body = painterly_fill(bm, (94, 86, 70), (34, 42, 38), grain_amp=0.30, outline_col=(18, 18, 24), outline_w=8, seed=21, rim_col=(118, 208, 158), rim_str=0.34)
    # Draped lush forest moss across pauldrons
    mm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mm).polygon(bezier_curve([(248, 320), (342, 240), (496, 258), (588, 316)], 14) + [(548, 368), (446, 344), (356, 388), (266, 368)], fill=255)
    body.alpha_composite(painterly_fill(mm, (62, 138, 98), (30, 74, 62), grain_amp=0.22, outline_col=(20, 42, 36), outline_w=4, seed=31))
    # Carved wooden mask visor & glowing amber eyes
    bpd = ImageDraw.Draw(body)
    bpd.polygon(bezier_curve([(448, 244), (556, 246), (574, 378), (506, 412), (442, 368)], 12), fill=(116, 98, 74, 255), outline=(28, 22, 22, 255), width=6)
    bpd.ellipse((486, 304, 542, 334), fill=(255, 132, 38, 255))
    bpd.ellipse((504, 309, 532, 328), fill=(255, 242, 168, 255))
    c.alpha_composite(body)

    # Ornate curved Briar Greatshield (blocks frontal attacks!)
    sm = Image.new("L", (S, S), 0)
    sd = ImageDraw.Draw(sm)
    sh_pts = (
        bezier_curve([(586, 226), (704, 198), (822, 246)], 14)
        + bezier_curve([(822, 246), (866, 512), (826, 782), (712, 926)], 18)
        + bezier_curve([(712, 926), (594, 796), (562, 518), (586, 226)], 18)
    )
    sd.polygon(sh_pts, fill=255)
    for ty in (280, 405, 535, 670):
        sd.polygon(bezier_curve([(824, ty - 18), (888, ty - 34), (924, ty - 8)], 10) + [(832, ty + 32)], fill=255)
    shield = painterly_fill(sm, (108, 86, 62), (38, 32, 34), grain_amp=0.32, outline_col=(20, 16, 20), outline_w=8, seed=41, rim_col=(255, 152, 62), rim_str=0.40)
    spd = ImageDraw.Draw(shield)
    spd.polygon(bezier_curve([(632, 296), (706, 274), (780, 306)], 12) + [(808, 520), (776, 742), (710, 842), (636, 738), (610, 520)], outline=(255, 148, 54, 215), width=9)
    # Glowing amber rune boss on shield
    spd.ellipse((662, 482, 756, 578), fill=(182, 68, 22, 200))
    spd.ellipse((680, 500, 738, 560), fill=(255, 162, 52, 255))
    spd.ellipse((696, 516, 722, 544), fill=(255, 248, 192, 255))
    c.alpha_composite(shield)
    return c


def make_vine_hopper() -> Image.Image:
    """Painterly agile corrupted forest mantis-leaper facing RIGHT."""
    S = 1024
    c = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Tapered organic coiled hind jumping legs
    hm = Image.new("L", (S, S), 0)
    hd = ImageDraw.Draw(hm)
    hd.polygon(bezier_curve([(420, 510), (260, 310), (190, 290)], 14) + bezier_curve([(190, 290), (150, 560), (120, 800)], 14) + [(164, 816), (222, 412), (446, 568)], fill=255)
    hd.polygon(bezier_curve([(510, 540), (382, 376), (324, 368)], 14) + bezier_curve([(324, 368), (288, 610), (272, 856)], 14) + [(316, 868), (356, 482), (534, 594)], fill=255)
    c.alpha_composite(painterly_fill(hm, (76, 62, 108), (28, 58, 58), grain_amp=0.26, outline_col=(20, 14, 30), outline_w=7, seed=51, rim_col=(188, 96, 224), rim_str=0.36))

    # Sleek tapered insectoid carapace & curving horn crest
    bm = Image.new("L", (S, S), 0)
    bd = ImageDraw.Draw(bm)
    bd.polygon(
        bezier_curve([(238, 650), (368, 492), (566, 366), (732, 412)], 18)
        + bezier_curve([(732, 412), (668, 526), (484, 628), (264, 686)], 18),
        fill=255
    )
    bd.polygon(bezier_curve([(612, 386), (522, 232), (446, 178)], 14) + bezier_curve([(446, 178), (562, 258), (668, 368)], 14), fill=255)
    body = painterly_fill(bm, (94, 48, 108), (26, 76, 72), grain_amp=0.28, outline_col=(18, 14, 28), outline_w=7, seed=61, rim_col=(255, 118, 168), rim_str=0.40)
    bpd = ImageDraw.Draw(body)
    bpd.ellipse((632, 404, 704, 456), fill=(255, 122, 38, 255))
    bpd.ellipse((658, 414, 692, 444), fill=(255, 246, 182, 255))
    c.alpha_composite(body)

    # Graceful curved razor scythe forelimbs
    sm = Image.new("L", (S, S), 0)
    sd = ImageDraw.Draw(sm)
    sd.polygon(bezier_curve([(636, 476), (788, 514), (912, 742)], 14) + bezier_curve([(912, 742), (794, 636), (620, 536)], 14), fill=255)
    sd.polygon(bezier_curve([(562, 502), (694, 578), (748, 822)], 14) + bezier_curve([(748, 822), (656, 676), (540, 558)], 14), fill=255)
    c.alpha_composite(painterly_fill(sm, (218, 92, 148), (52, 24, 64), grain_amp=0.22, outline_col=(26, 12, 36), outline_w=6, seed=71, rim_col=(255, 212, 142), rim_str=0.52))
    return c


def main() -> None:
    ensure_dirs()
    print("=== Generating High-Craft Heroine Parts & Painterly Enemies ===")
    save_ss(make_head(blink=False), os.path.join(HERO_DIR, "head.png"), (160, 160))
    save_ss(make_head(blink=True), os.path.join(HERO_DIR, "head_blink.png"), (160, 160))
    save_ss(make_hair_back(), os.path.join(HERO_DIR, "hair_back.png"), (180, 180))
    save_ss(make_torso_dress(), os.path.join(HERO_DIR, "torso_dress.png"), (180, 180))
    save_ss(make_leg(), os.path.join(HERO_DIR, "leg.png"), (96, 96))
    save_ss(make_arm(), os.path.join(HERO_DIR, "arm.png"), (96, 96))
    save_ss(make_weapon_nail(), os.path.join(HERO_DIR, "weapon_nail.png"), (220, 68))
    save_ss(make_weapon_daggers(), os.path.join(HERO_DIR, "weapon_daggers.png"), (200, 64))
    save_ss(make_weapon_greatsword(), os.path.join(HERO_DIR, "weapon_greatsword.png"), (256, 100))

    sentinel_path = os.path.join(ART_DIR, "char_thorn_sentinel.png")
    save_ss(make_thorn_sentinel(), sentinel_path, (384, 384))
    generate_alpha_normal(sentinel_path, os.path.join(ART_DIR, "char_thorn_sentinel_n.png"), strength=2.8)

    hopper_path = os.path.join(ART_DIR, "char_vine_hopper.png")
    save_ss(make_vine_hopper(), hopper_path, (320, 320))
    generate_alpha_normal(hopper_path, os.path.join(ART_DIR, "char_vine_hopper_n.png"), strength=2.8)
    print("=== Done ===")


if __name__ == "__main__":
    main()
