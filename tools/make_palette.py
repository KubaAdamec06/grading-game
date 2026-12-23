"""Builds assets/palette/palette.png (the swatches) and assets/palette/palette_lut.png (a
32x32x32 nearest-colour lookup, laid out 1024x32: x = blue * 32 + red, y = green).
The palette is hand-tuned hue-shifted ramps (shadows lean cool/purple, highlights warm),
the classic pixel-art trick that makes everything look like it belongs together.
Run: python3 tools/make_palette.py  (needs numpy and Pillow)."""
import math, numpy as np
from PIL import Image

def oklch_to_srgb(L, C, h):
    a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
    l_ = L + 0.3963377774 * a + 0.2158037573 * b
    m_ = L - 0.1055613458 * a - 0.0638541728 * b
    s_ = L - 0.0894841775 * a - 1.2914855480 * b
    l, m, s = l_ ** 3, m_ ** 3, s_ ** 3
    rgb = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
           -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s]
    out = []
    for c in rgb:
        c = min(max(c, 0.0), 1.0)
        out.append(12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055)
    return tuple(round(x * 255) for x in out)

def ramp(steps, L0, L1, C0, C1, h0, h1, cmid=None):
    cols = []
    for i in range(steps):
        t = i / (steps - 1)
        C = C0 + (C1 - C0) * t
        if cmid is not None:
            C += (cmid - (C0 + C1) / 2) * math.sin(math.pi * t)
        cols.append(oklch_to_srgb(L0 + (L1 - L0) * t, C, h0 + (h1 - h0) * t))
    return cols

PALETTE = []
PALETTE += ramp(9, 0.16, 0.97, 0.03, 0.025, 290, 445, cmid=0.03)   # warm greys: walls, paper, ceiling
PALETTE += ramp(8, 0.22, 0.86, 0.05, 0.07, 20, 75, cmid=0.12)     # wood and browns
PALETTE += ramp(4, 0.62, 0.90, 0.07, 0.05, 45, 70)                # skin and light wood
PALETTE += ramp(5, 0.30, 0.78, 0.10, 0.12, 15, 35, cmid=0.19)     # reds (pens, apples)
PALETTE += ramp(4, 0.50, 0.80, 0.11, 0.12, 50, 68, cmid=0.15)    # ambers: lamp-lit wood
PALETTE += ramp(4, 0.62, 0.95, 0.12, 0.10, 70, 100, cmid=0.17)    # yellows and lamp light
PALETTE += ramp(7, 0.20, 0.88, 0.04, 0.07, 190, 125, cmid=0.11)   # greens: board, plants, lower wall
PALETTE += ramp(6, 0.22, 0.88, 0.06, 0.05, 275, 215, cmid=0.13)   # blues: sky, jumpers
PALETTE += ramp(4, 0.35, 0.82, 0.08, 0.07, 330, 350, cmid=0.13)   # pinks and purples
PALETTE += ramp(3, 0.45, 0.75, 0.035, 0.04, 160, 130)               # sage: painted walls
PALETTE += ramp(5, 0.38, 0.86, 0.02, 0.025, 230, 195)            # cool greys: corridor, shade
PALETTE += ramp(6, 0.36, 0.86, 0.045, 0.05, 55, 80)              # beige: walls in low light
PALETTE += [(14, 12, 20), (255, 252, 244)]
PALETTE = list(dict.fromkeys(PALETTE))

def to_oklab(rgb):
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    l = 0.4122214708 * c[..., 0] + 0.5363325363 * c[..., 1] + 0.0514459929 * c[..., 2]
    m = 0.2119034982 * c[..., 0] + 0.6806995451 * c[..., 1] + 0.1073969566 * c[..., 2]
    s = 0.0883024619 * c[..., 0] + 0.2817188376 * c[..., 1] + 0.6299787005 * c[..., 2]
    l, m, s = np.cbrt(l), np.cbrt(m), np.cbrt(s)
    return np.stack([0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
                     1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
                     0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s], -1)

if __name__ == "__main__":
    import os
    here = os.path.join(os.path.dirname(__file__), "..", "assets", "palette")
    os.makedirs(here, exist_ok=True)
    pal = np.array(PALETTE, dtype=np.float64)
    pal_lab = to_oklab(pal)
    pal_lab[:, 0] *= 1.4  # Lightness matters most: keeps shading steps even.
    lv = np.arange(32) * 255.0 / 31.0
    r, g, b = np.meshgrid(lv, lv, lv, indexing="ij")
    grid = to_oklab(np.stack([r, g, b], -1))
    grid[..., 0] *= 1.4
    d = ((grid[..., None, :] - pal_lab[None, None, None]) ** 2).sum(-1)
    near = pal[d.argmin(-1)].astype(np.uint8)  # [r, g, b, 3]
    lut = np.zeros((32, 1024, 3), np.uint8)
    for bi in range(32):
        lut[:, bi * 32:(bi + 1) * 32] = near[:, :, bi].transpose(1, 0, 2)  # rows g, cols r
    Image.fromarray(lut).save(os.path.join(here, "palette_lut.png"))
    sw = Image.new("RGB", (len(PALETTE) * 8, 8))
    for i, c in enumerate(PALETTE):
        sw.paste(c, (i * 8, 0, i * 8 + 8, 8))
    sw.save(os.path.join(here, "palette.png"))
    print(len(PALETTE), "colours")
