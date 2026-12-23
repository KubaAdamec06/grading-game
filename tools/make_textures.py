"""Builds the small pixel textures in assets/textures/ (greyscale detail, multiplied by each
surface's own colour, so a surface keeps its colour and just gains planks, grain or tiles).
Every texture tiles seamlessly. Run: python3 tools/make_textures.py  (needs numpy and Pillow)."""
import os, numpy as np
from PIL import Image

rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")


def periodic_noise(w, h, waves=6, scale=1.0):
    """Smooth noise that wraps around both edges (a sum of whole-period waves)."""
    y, x = np.mgrid[0:h, 0:w]
    n = np.zeros((h, w))
    for _ in range(waves):
        fx, fy = rng.integers(1, 4), rng.integers(0, 3)
        n += np.sin(2 * np.pi * (fx * x / w + fy * y / h) + rng.uniform(0, 6.28)) / (fx + fy)
    n -= n.min(); n /= max(n.max(), 1e-6)
    return n * scale


def save(name, v):
    v = np.clip(v, 0, 1)
    img = (np.stack([v, v, v], -1) * 255).astype(np.uint8)
    Image.fromarray(img).save(os.path.join(OUT, name + ".png"))


def wood(w=32, h=32):
    y, x = np.mgrid[0:h, 0:w]
    rows = periodic_noise(1, h, 5)[:, 0:1]  # Grain runs along x.
    v = 0.86 + 0.12 * rows + 0.04 * periodic_noise(w, h, 4)
    for _ in range(4):  # Darker grain lines, slightly wavy.
        r = rng.integers(0, h)
        wave = np.round(1.2 * np.sin(2 * np.pi * x[0] / w * rng.integers(1, 3) + rng.uniform(0, 6))).astype(int)
        for cx in range(w):
            v[(r + wave[cx]) % h, cx] -= 0.1
    return v


def planks(w=64, h=64, boards=4):
    v = np.zeros((h, w))
    bh = h // boards
    for b in range(boards):
        tone = rng.uniform(0.82, 1.0)
        block = wood(w, bh) * tone / 0.93
        joint = rng.integers(0, w)  # Where this board's end joint is: staggered.
        block[:, joint] *= 0.62
        block[0, :] *= 0.6  # The seam between boards.
        v[b * bh:(b + 1) * bh] = block
    return v


def tiles(w=32, h=32, n=2):
    y, x = np.mgrid[0:h, 0:w]
    s = w // n
    checker = ((x // s + y // s) % 2) * 0.07
    v = 0.9 + checker + 0.03 * periodic_noise(w, h, 3) + rng.uniform(-0.02, 0.02, (h, w))
    v[(x % s == 0) | (y % s == 0)] = 0.7
    return v


def plaster(w=32, h=32):
    v = 0.96 + 0.03 * periodic_noise(w, h, 5) + rng.uniform(-0.008, 0.008, (h, w))
    specks = rng.random((h, w)) < 0.02
    v[specks] -= 0.03
    return v


def board(w=64, h=32):
    y, x = np.mgrid[0:h, 0:w]
    v = 0.82 + 0.05 * periodic_noise(w, h, 4)
    for _ in range(5):  # Old wiped-off chalk.
        cx, cy, rx, ry = rng.integers(0, w), rng.integers(0, h), rng.integers(6, 14), rng.integers(2, 5)
        dx = np.minimum(abs(x - cx), w - abs(x - cx)); dy = np.minimum(abs(y - cy), h - abs(y - cy))
        d = (dx / rx) ** 2 + (dy / ry) ** 2
        v += np.where(d < 1, 0.1 * (1 - d), 0)
    return v


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save("wood", wood()); save("planks", planks()); save("tiles", tiles())
    save("plaster", plaster()); save("board", board())
    print("done")
