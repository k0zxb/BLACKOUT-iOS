"""Renders the 20 bundled wallpapers. All procedural, deterministic.

python tools/make_wallpapers.py [--sheet contact.png] [wp_id ...]
"""
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.special import expit

W, H = 1320, 2868
OUT = Path(__file__).resolve().parent.parent / "Blackout/Resources/Wallpapers"
OLED = ["wp_void", "wp_horizon", "wp_filament", "wp_signal", "wp_edge"]
TAU = 2 * np.pi

Y, X = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
V = Y / H


# Helpers. Every scene returns display values 0...1; light is summed in linear and passed through srgb().

def srgb(lin):
    """sRGB curve with a soft toe, so glows reach exact black without a visible cut-off."""
    lin = np.clip(lin, 0, None)
    lin = lin * lin / (lin + 0.0012)
    return np.where(lin < 0.0031308, 12.92 * lin, 1.055 * lin ** (1 / 2.4) - 0.055)

def shoulder(lin):
    """Photographic highlight roll-off."""
    return 1 - np.exp(-np.clip(lin, 0, None))

def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def bell(x, c, w):
    return np.exp(-((x - c) / w) ** 2)

def cover(d):
    """Antialiased coverage of a shape from its signed distance in px (negative inside)."""
    return np.clip(0.5 - d, 0, 1)

def noise(seed, u, v):
    """Smooth noise, about -1...1, one feature per unit."""
    grid = np.random.default_rng(seed).uniform(-1, 1, (64, 64)).astype(np.float32)
    return map_coordinates(grid, [np.asarray(v), np.asarray(u)], order=3, mode="grid-wrap", output=np.float32) * 1.3

def fbm(seed, u, v, octaves=5, gain=0.5):
    return sum(gain ** i * noise(seed + i, u * 2 ** i + 7.3 * i, v * 2 ** i + 3.1 * i) for i in range(octaves))

def angle_gap(a, b):
    return np.abs((a - b + np.pi) % TAU - np.pi)

def splat(x, y, weight, sigma=0.0):
    """Deposits points at 2x with bilinear weights, then box-downsamples: clean hairlines at any angle."""
    w2, h2 = 2 * W, 2 * H
    x, y = np.asarray(x) * 2 - 0.5, np.asarray(y) * 2 - 0.5
    weight = np.broadcast_to(weight, x.shape)
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    img = np.zeros(w2 * h2)
    for dx, dy, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        px, py = xi + dx, yi + dy
        ok = (px >= 0) & (px < w2) & (py >= 0) & (py < h2)
        img += np.bincount(py[ok] * w2 + px[ok], (weight * k)[ok], w2 * h2)
    img = img.reshape(H, 2, W, 2).sum((1, 3)).astype(np.float32)
    return gaussian_filter(img, sigma) if sigma else img

def curve(x, y, weight, width):
    """Hairline along a densely sampled path; peak value is about `weight` whatever the sampling."""
    ds = np.hypot(np.gradient(x), np.gradient(y))
    return splat(x, y, weight * ds, width) * width * 2.5


# OLED

def void():
    return np.zeros((H, W), np.float32)

def horizon():
    r = 2700
    d = np.hypot(X - W * 0.5, Y - (H * 0.565 + r)) - r
    along = (X - W * 0.64) / W
    sun = 1 / (1 + (along / 0.24) ** 2) ** 1.5
    core = 1 / (1 + (along / 0.055) ** 2) ** 1.5
    out = np.clip(d, 0, None)
    air = np.exp(-out / 2.6) * (1.6 * sun + 3 * core) + np.exp(-out / 13) * (0.16 * sun + 0.6 * core)
    air += 0.045 * sun * np.exp(-out / 60) + 0.30 / (1 + (np.hypot(along * W, out * 1.5) / 34) ** 2) ** 1.2
    ground = np.exp(np.clip(d, None, 0) / 34) * 0.045 * sun
    c = cover(-d)
    return srgb(shoulder(air * c + ground * (1 - c)))


def filament():
    t = np.linspace(0, 1, 900_000)
    turns = 25
    env = np.sin(np.pi * np.clip((t - 0.12) / 0.76, 0, 1)) ** 2.2
    a = TAU * turns * t
    x = W * 0.5 + 300 * env * np.cos(a)
    y = H * (0.335 + 0.42 * t) + 66 * env * np.sin(a)
    front = 0.5 + 0.5 * np.sin(a) * env ** 0.35        # no near and far side where it hangs straight
    ends = step(0, 0.16, t) * step(1, 0.84, t)
    w = ends * (0.05 + 0.95 * front ** 2.2)
    return srgb(shoulder(curve(x, y, w * 1.4, 0.75) + curve(x, y, w ** 2 * 0.05, 5)))

def signal():
    cy, pitch = H * 0.56, 22
    k = np.round((X - W / 2) / pitch)
    major = k % 5 == 0
    half = np.where(k % 10 == 0, 46, np.where(major, 30, 17))
    d = np.maximum(np.abs(X - W / 2 - k * pitch) - 0.9, np.abs(Y - cy) - half)
    grey = cover(d) * np.where(major, 0.46, 0.27) * (1 - step(0.18, 0.47, np.abs(X / W - 0.5)))
    dot = cover(np.hypot(X - (W / 2 + 6 * pitch), Y - (cy - 92)) - 13)[..., None]
    return grey[..., None] * (1 - dot) + dot * np.array([255, 59, 48], np.float32) / 255

def edge():
    x0, y0, r = W * 0.2, H * 0.455, 470
    # Superelliptic corner, so the light swells in and out of the straight runs.
    qx, qy = np.clip(x0 + r - X, 0, None) / r, np.clip(y0 + r - Y, 0, None) / r
    n = 2.5
    f = (qx ** n + qy ** n + 1e-9) ** (1 / n)
    gy, gx = np.gradient(f * r)
    d = np.where((X > x0 + r) & (Y > y0 + r), 999, (1 - f) * r / np.maximum(np.hypot(gx, gy), 0.3))
    s = np.where(qx > qy, 1, -1) * (1 - np.minimum(qx, qy) / np.maximum(np.maximum(qx, qy), 1e-6))
    run = s + np.clip(Y - y0 - r, 0, None) / r - np.clip(X - x0 - r, 0, None) / r
    key = np.exp(-(np.abs(run + 0.12) / 0.62) ** 1.7)
    kick = 0.30 * bell(run, 1.75, 0.55)
    ins = cover(-d)
    lin = 1.7 * bell(d, 2.2, 1.7) * (key + kick)
    lin += ins * 0.16 * (key + 0.5 * kick) * np.exp(-np.clip(d, 0, None) / 13)
    lin += 0.34 * bell(d, 30, 1.2) * np.roll(key, 60, 0)
    lin += ins * (d > 30) * 0.030 * key * np.exp(-np.clip(d - 30, 0, None) / 60)
    return srgb(shoulder(lin))


# Minimal

def monolith():
    f, dist, cam = 3200, 40, 2.2                        # a 4 x 9 slab, seen from 40 units away
    yh = H * 0.605
    light = np.array([0, 3.4, 13.0])
    rx, ry = (X - W / 2) / f, (yh - Y) / f
    # Haze lit by a point source: in-scatter along a ray goes as 1 / closest distance.
    lx, ly, lz = light[0], light[1] - cam, light[2] + dist
    n2 = rx ** 2 + ry ** 2 + 1
    t = (rx * lx + ry * ly + lz) / n2
    b = np.sqrt((rx * t - lx) ** 2 + (ry * t - ly) ** 2 + (t - lz) ** 2)
    haze = 0.33 / (b + 0.9) * np.exp(-b / 5.2)
    z = cam / np.maximum(-ry, 1e-4)                      # floor hit
    px, pz = rx * z, z - dist
    lit = np.zeros_like(X)
    rng = np.random.default_rng(3)
    lamps = 48
    for sx, sy in rng.uniform(-1, 1, (lamps, 2)) * [1.3, 1.0]:
        k = np.clip((0 - pz) / (light[2] - pz), 0, 1)
        hit = np.abs(px + (sx - px) * k)
        open_ = np.where(pz < 0, step(1.99, 2.01, hit), 1)
        lift = 6.5 + sy                                   # higher than the glow, to spread the pool on the floor
        lit += open_ * lift / ((px - sx) ** 2 + lift ** 2 + (pz - light[2]) ** 2) ** 1.5
    floor = 17 * lit / lamps * (1 + 0.10 * noise(5, px * 1.4, pz * 0.35))
    far = np.exp(-np.clip(pz, 0, None) / 60)
    ground = Y > yh
    lin = np.where(ground, floor * far + haze * 0.55 * (1 - step(0, 0.09, V - yh / H)), haze)
    lin = gaussian_filter(lin, 1.0)
    top, base, hw = yh - (9 - cam) * f / dist, yh + cam * f / dist + 3, 2 * f / dist
    slab = cover(np.maximum(np.abs(X - W / 2) - hw, np.maximum(top - Y, Y - base)))
    return srgb(shoulder(lin * 1.5) * (1 - slab) * (1 - step(0.80, 0.97, V)))

def aperture():
    cx, cy, n, hole, rim = W / 2, H * 0.545, 9, 150, 540
    x, y = X - cx, Y - cy
    r, blade_r = np.hypot(x, y), 760
    lin = np.zeros_like(X)
    dists = []
    for i in range(n):
        a = TAU * i / n + 0.2
        dists.append(np.hypot(x + (blade_r - hole) * np.cos(a), y + (blade_r - hole) * np.sin(a)) - blade_r)
    dists.append(dists[0])
    for i in range(n):
        d, over = dists[i], dists[i + 1]                  # the next blade lies on top
        a = TAU * i / n + 0.2
        facing = 0.5 + 0.5 * np.cos(a - np.deg2rad(235))
        mask = cover(-d) * cover(over)
        body = 0.012 + 0.085 * facing ** 2 * np.exp(-np.clip(d, 0, None) / 150)
        bevel = (0.10 + 0.95 * facing ** 1.5) * bell(d, 2.0, 1.6)
        shade = 1 - 0.85 * np.exp(-np.clip(-over, 0, None) / 38)
        lin += mask * (body * shade + bevel * (0.35 + 0.65 * shade))
    brushed = 1 + 0.10 * noise(9, r / 3.0, x / r * 2)
    lin *= brushed * cover(r - rim) * (1 - 0.75 * step(rim * 0.55, rim, r))
    sweep = 0.5 + 0.5 * np.cos(np.arctan2(y, x) - np.deg2rad(235))
    lin += (0.03 + 0.5 * sweep ** 4) * bell(r, rim + 14, 1.4)
    return srgb(shoulder(lin))

def halfmoon():
    cx, cy, r = W / 2, H * 0.55, 400
    x, y = (X - cx) / r, (Y - cy) / r
    rr = x * x + y * y
    z = np.sqrt(np.clip(1 - rr, 0, 1))
    a = np.deg2rad(-28)
    lam = np.clip(x * np.cos(a) + y * np.sin(a) + 0.02 * z, 0, 1)
    tone = lam ** 1.25 * 0.80
    grain = gaussian_filter(np.random.default_rng(8).normal(0, 1, (H, W)).astype(np.float32), 0.75) * 2.6
    tone = tone + grain * 0.115 * np.sqrt(tone) * (1 - 0.55 * tone)
    return np.clip(tone, 0, 1) * cover((np.sqrt(rr) - 1) * r)

def threshold():
    cx, y0, half = W * 0.5, H * 0.615, 25
    top = H * 0.375
    slit = cover(np.maximum(np.abs(X - cx) - half, np.maximum(top - Y, Y - y0)))
    t = np.clip(Y - y0, 0, None)
    left, right = cx - half - 0.62 * t, cx + half + 0.02 * t
    pen = 1.0 + 0.050 * t
    beam = expit((X - left) / pen) * expit((right - X) / pen)
    fall = 1 / (1 + t / 210) ** 1.9 * (1 - step(0.66, 0.92, V))
    boards = 1 + 0.10 * noise(4, X / 300, t / (4 + t * 0.05))
    dx = np.clip(np.abs(X - cx) - half, 0, None)
    dy = np.clip(np.maximum(top - Y, Y - y0), 0, None)
    near = np.hypot(dx, dy)
    wall = (0.045 * np.exp(-near / 26) + 0.013 * np.exp(-near / 130)) * (Y <= y0)
    floor = (0.62 * beam * fall * boards + 0.020 * np.exp(-np.hypot(dx * 0.6, t) / 120)) * (Y > y0)
    door = slit * (0.75 + 0.7 * step(top, y0, Y))
    return srgb(shoulder(wall + floor + door))


# Geometric

def matrix():
    p = 20.0
    gx, gy = (np.floor(X / p) + 0.5) * p, (np.floor(Y / p) + 0.5) * p
    u, v = gx / W - 0.5, (gy - H * 0.55) / W
    # Slow swells rolling down the panel: a long rise, then a quick fall at each front.
    phase = 2.15 * v + 0.75 * u + 0.34 * np.sin(TAU * 0.80 * u + 2.2 * v + 0.9) + 0.22 * noise(200, u * 1.7 + 9, v * 1.7 + 9) + 0.52
    t = phase % 1
    tone = t ** 3.0 * (1 - step(0.90, 1.0, t))
    tone *= 0.22 + 0.78 * step(-0.55, 0.65, noise(207, u * 1.9 + 3, np.floor(phase) * 1.7 + 0.4))
    tone *= np.exp(-(np.abs(v) / 0.46) ** 3)
    idle = 0.10 * step(0.28, 0.45, gy / H) * (1 - step(0.68, 0.86, gy / H))
    d = np.hypot(X - gx, Y - gy) - (2.6 + 4.6 * tone ** 0.7)
    return cover(d) * np.clip(idle + 0.90 * tone ** 0.75, 0, 0.93)



def concentric():
    x, y = X - W / 2, Y - H * 0.55
    r, th = np.hypot(x, y), np.arctan2(y, x)
    p, first, last = 11.0, 9, 52
    k = np.round(r / p)
    jitter = np.random.default_rng(12).uniform(0.55, 1, 400)[k.astype(int)]
    gap = np.isin(k, (22, 23, 40))
    line = cover(np.abs(r - k * p) - 0.95) * (k >= first) * (k <= last) * ~gap
    twist = 0.10 * np.sin(r / 150)
    fan = sum(g * np.exp(-(angle_gap(th, np.deg2rad(a) + twist) / w) ** 1.5)
              for a, g, w in ((-52, 1.0, 0.36), (128, 0.72, 0.36), (22, 0.16, 0.3), (202, 0.12, 0.3)))
    lin = line * jitter * (0.010 + 0.85 * fan)
    lin += (0.02 + 0.9 * fan) * (bell(r, p * (first - 1.5), 1.3) + bell(r, p * (last + 1.6), 1.3))
    lin += 0.02 * fan * (r > p * first) * (r < p * last)
    return srgb(lin)

def lattice():
    # A hyperboloid tower: every member is a straight line, the waist comes from the twist alone.
    n, twist, tilt = 36, np.deg2rad(128), np.deg2rad(17)
    t = np.linspace(-1, 1, 6000)
    paths = []
    for i in range(n):
        for sign in (1, -1):
            a, b = TAU * i / n, TAU * i / n + sign * twist
            k = (t + 1) / 2
            paths.append((np.cos(a) * (1 - k) + np.cos(b) * k, t, np.sin(a) * (1 - k) + np.sin(b) * k, 1.0))
    e = np.linspace(0, TAU, 12000)
    for h in (-1, -0.965, 0.965, 1):
        k = (h + 1) / 2
        r = np.sqrt((1 - k) ** 2 + k ** 2 + 2 * k * (1 - k) * np.cos(twist))
        paths.append((r * np.cos(e), np.full_like(e, h), r * np.sin(e), 1.5))
    xs, ys, ws = [], [], []
    for px, py, pz, gain in paths:
        px, py = px * 0.92, py * 1.12
        py, pz = py * np.cos(tilt) - pz * np.sin(tilt), py * np.sin(tilt) + pz * np.cos(tilt)
        z = 5 + pz
        x, y = W / 2 + 2350 * px / z, H * 0.555 + 2350 * py / z
        depth = np.clip((1.1 - pz) / 2.2, 0, 1)
        lamp = 0.35 + 0.65 * step(1.0, -0.9, px + 0.3 * py)
        xs.append(x); ys.append(y)
        ws.append((0.015 + 0.55 * depth ** 2.6) * lamp * gain * np.hypot(np.gradient(x), np.gradient(y)))
    img = splat(np.concatenate(xs), np.concatenate(ys), np.concatenate(ws), 0.62) * 1.6
    return srgb(shoulder(img))


def halftone():
    p, a = 20.0, np.deg2rad(45)
    c, s = np.cos(a), np.sin(a)
    u, v = X * c + Y * s, -X * s + Y * c
    gu, gv = (np.floor(u / p) + 0.5) * p, (np.floor(v / p) + 0.5) * p
    x, y = (gu * c - gv * s) / W, (gu * s + gv * c) / H
    # A dune: bright along one side of a winding crest, shadow on the other.
    crest = 0.47 + 0.27 * np.sin(TAU * (y - 0.535) * 1.45)
    lit = x - crest
    tone = step(-0.035, 0.045, lit) * np.exp(-np.clip(lit, 0, None) / 0.24)
    tone += 0.10 * bell(lit, -0.46, 0.20)
    tone *= step(0.29, 0.52, y) * (1 - step(0.60, 0.87, y))
    rad = p * 0.475 * np.sqrt(np.clip(tone, 0, 1))
    return cover(np.hypot(u - gu, v - gv) - rad) * step(0.7, 1.8, rad) * 0.74



# Texture

def brushed(seed, u, v):
    """Fine scratches running along u."""
    rng = np.random.default_rng(seed)
    out = 0
    for i, (length, fine, amp) in enumerate(((900, 1.3, 0.5), (420, 2.6, 0.35), (1500, 7, 0.35), (2600, 40, 0.3))):
        ou, ov = rng.uniform(0, 64, 2)
        # Shear by row block breaks up the 64-cell repeat of noise().
        out = out + amp * noise(seed + i, u / length + ou + 0.37 * np.floor(v / fine / 64), v / fine + ov)
    return out

def graphite():
    a = np.deg2rad(-32)
    seam = (X - W / 2) * np.sin(-a) + (Y - H * 0.56) * np.cos(a)
    def plate(seed, ang, centre, width, gain):
        c, s = np.cos(ang), np.sin(ang)
        u, v = X * c + Y * s, -X * s + Y * c
        n = brushed(seed, u, v)
        sheen = bell(X * 0.35 / W + Y / H + 0.02 * n, centre, width)
        return (0.0035 + gain * sheen) * np.clip(1 + 0.62 * n, 0.1, None)
    upper = plate(20, a, 0.66, 0.150, 0.060)
    lower = plate(40, a + np.pi / 2, 0.86, 0.170, 0.036)
    k = cover(seam)
    lin = upper * k + lower * (1 - k) * (1 - 0.8 * np.exp(-np.clip(seam, 0, None) / 24))
    glint = np.exp(-((X - W * 0.56) / (W * 0.36)) ** 2)
    lin += 0.62 * bell(seam, -2.5, 1.7) * (0.05 + glint) + 0.05 * glint * np.exp(-np.clip(-seam, 0, None) / 10) * k
    return srgb(lin * (0.12 + 0.88 * step(0.06, 0.42, V)) * (1 - 0.8 * step(0.78, 1.0, V)))

def silk():
    # Cloth gathered at a point off the lower left corner; pleats fan out from it.
    x, y = X / W, (Y - H * 0.55) / W
    gx, gy = x + 0.55, 1.25 - y
    rad, ang = np.hypot(gx, gy), np.arctan2(gy, gx)
    w1, w2, w3 = noise(61, rad * 1.1 + 3, ang * 1.6 + 5), noise(62, rad * 1.7 + 9, ang * 3.0 + 2), noise(66, rad * 1.3 + 1, ang * 4.5 + 8)
    def pleat(phase, crease):
        """Rounded folds that meet in a crease; a small `crease` makes it knife-sharp."""
        return np.sqrt(np.sin(np.pi * phase) ** 2 + crease ** 2)
    base = ang * 4.6 + 0.60 * w1 + 0.30 * np.sin(rad * 2.6)
    big = pleat(base, 0.05 + 0.20 * step(-0.2, 0.7, w2))
    small = pleat(base * 2.35 + 0.45 * w2 + 0.3, 0.07 + 0.2 * step(0, 0.8, w1))
    tiny = pleat(base * 5.3 + 0.8 * w3, 0.16)
    h = 0.120 * big + (0.050 * small * step(-0.55, 0.45, w3) + 0.013 * tiny * step(-0.1, 0.8, w2)) * step(0.45, 1.25, rad)
    hy, hx = np.gradient(gaussian_filter(h, 2.0), 1 / W)
    slope = -(hx * 0.80 + hy * 0.60)                      # towards a low light at the upper left
    lin = 0.24 * np.exp(-((slope - 0.60) / 0.30) ** 2) + 0.34 * np.exp(-((slope - 0.66) / 0.12) ** 2)
    sy, sx = np.gradient(slope)
    lin /= 1 + (np.hypot(sx, sy) / 0.022) ** 2            # tight creases are too narrow to catch the light
    lin += 0.065 * np.exp(-((slope - 0.55) / 0.75) ** 2)
    lin += 0.030 * np.exp(-((slope + 1.0) / 0.22) ** 2)   # bounce on the shadow side
    lin = (lin + 0.004) * (0.25 + 0.75 * step(0.05, 0.75, big))
    lin *= 0.35 + 0.65 * step(-0.9, 0.7, noise(68, rad * 2.2, ang * 2.0 + 4))
    lin *= 1 + 0.07 * noise(70, ang * 420, rad * 9)       # weave
    return srgb(shoulder(lin) * step(0.20, 0.50, V) * (1 - 0.93 * step(0.72, 0.94, V)))



def strata():
    n = 10
    base = 0.375 + 0.60 * (np.arange(n) / n) ** 1.12
    col = X[0] / W
    edges = [H * (base[i] + 0.030 * noise(80, col * 1.5 + 0.23 * i, np.full(W, 0.31 * i)) + 0.010 * noise(81, col * 4 + i, np.full(W, 1.7 * i))) for i in range(n)]
    lin = np.zeros_like(X)
    for i, e in enumerate(edges):
        slope = np.cos(np.arctan(np.gradient(e)))
        s = (Y - e) * slope
        lamp = 0.18 + 0.82 * bell(col, 0.70 - 0.05 * i, 0.42)
        k = 1 - step(0.70, 0.95, base[i]) * 0.85
        face = lamp * k * (0.050 * np.exp(-np.clip(s, 0, None) / 95) + 0.0030)
        lip = lamp ** 1.6 * k * 0.55 * bell(s, 1.8, 1.5)
        drop = 1 - 0.92 * np.exp(-np.clip(-s, 0, None) / 34) * (s < 0)   # shadow this sheet throws on the one behind
        c = cover(-s)
        lin = lin * drop * (1 - c) + c * (face + lip)
    lin *= 1 + 0.16 * fbm(85, X / 5, Y / 5, 3)
    return srgb(lin)

def topography():
    u, v = X / W, Y / W
    wx, wy = noise(90, u * 1.3, v * 1.3), noise(91, u * 1.3 + 4, v * 1.3)
    h = fbm(94, u * 1.25 + 0.16 * wx + 2, v * 1.25 + 0.16 * wy + 1, 4, 0.36)
    h += 1.15 * np.exp(-(((u - 0.56) / 0.40) ** 2 + ((v - 1.20) / 0.34) ** 2))
    n = 21
    gy, gx = np.gradient(h * n)
    g = np.hypot(gx, gy)
    level = np.round(h * n)
    d = np.abs(h * n - level) / np.maximum(g, 0.004)
    # Tanaka's illuminated contours: weight and tone follow the slope's angle to the light.
    lit = 0.5 + 0.5 * (gx * 0.55 + gy * 0.83) / np.maximum(g, 1e-6)
    index = level % 5 == 0
    line = cover(d - (0.50 + 1.15 * lit ** 2 + 0.35 * index))
    tone = (0.23 + 0.66 * lit ** 2.2) * np.where(index, 1.0, 0.72)
    env = 0.10 + 0.90 * step(0.20, 0.48, V) * (1 - step(0.66, 0.92, V))
    return line * tone * env


# Space

def eclipse():
    R = 268
    x, y = (X - W / 2) / R, (Y - H * 0.545) / R
    r = np.maximum(np.hypot(x, y), 1e-3)
    th = np.arctan2(y, x) + np.deg2rad(24)
    out = np.clip(r - 1, 0, None)
    # Field lines leave the poles and bend towards the equator.
    fl = th + 0.42 * np.sin(2 * th) * (1 - np.exp(-out * 1.1))
    c, s = np.cos(fl), np.sin(fl)
    fine = fbm(100, c * 7 + 20 + 0.25 * out, s * 7 + 20, 5, 0.66)
    broad = noise(110, c * 1.7 + 30 + 0.3 * out, s * 1.7 + 30)
    taper = 0.30 + 0.70 * np.exp(-out / 0.5)              # helmet streamers: wide at the limb, drawn to a stalk
    rays = sum(g * np.exp(-(angle_gap(fl, a) / (w * taper)) ** 2) for a, g, w in (
        (0.10, 1.0, 0.50), (-0.34, 0.65, 0.34), (0.52, 0.42, 0.26), (3.05, 0.95, 0.52), (3.50, 0.55, 0.32), (2.62, 0.45, 0.26),
        (-1.15, 0.10, 0.16), (-1.62, 0.09, 0.12), (1.25, 0.10, 0.14), (1.80, 0.12, 0.16)))
    lin = 0.80 * r ** -11.0 * (1 + 0.15 * fine)
    lin += (0.16 * r ** -5.5 * (0.7 + 0.4 * broad) + 0.26 * rays * r ** -3.3) * np.clip(1 + 0.55 * fine, 0.08, None)
    lin *= 1 - step(1.5, 3.6, r)
    rim = 1.2 * np.exp(-out * R / 2.6) * (0.45 + 0.55 * np.clip(0.5 + 0.8 * broad, 0, 1))
    a = np.deg2rad(-52)
    bead = np.hypot(x - np.cos(a) * 1.004, y - np.sin(a) * 1.004) * R
    lin += rim + 3.0 * np.exp(-(bead / 6) ** 2) + 0.30 * np.exp(-bead / 15)
    return srgb(shoulder(lin * 1.1)) * cover((1 - r) * R)


def orbit():
    fx, fy, a0 = W * 0.5, H * 0.55, np.deg2rad(-27)
    img = np.zeros((H, W), np.float32)
    bodies = []
    e_ = np.linspace(0, TAU, 60_000)
    for a, ecc, inc, node, at, size in ((120, 0.05, 0.34, 0.00, 0.7, 5), (205, 0.12, 0.33, 0.03, 3.9, 7), (318, 0.07, 0.35, -0.03, 5.6, 8),
                                        (470, 0.10, 0.34, 0.02, 2.5, 13), (690, 0.06, 0.33, -0.02, 0.35, 10), (560, 0.62, 0.62, 0.95, 3.5, 4)):
        ox, oy = a * (np.cos(e_) - ecc), a * np.sqrt(1 - ecc ** 2) * np.sin(e_) * inc
        c, s = np.cos(a0 + node), np.sin(a0 + node)
        x, y = fx + ox * c - oy * s, fy + ox * s + oy * c
        behind = (at - e_) % TAU
        w = 0.030 + 0.62 * np.exp(-behind / 1.15)
        img += curve(x, y, w, 0.72)
        i = int(at / TAU * e_.size)
        bodies.append((x[i], y[i], size))
    for bx, by, size in bodies:                           # lit from the star at the focus
        dx, dy = X - bx, Y - by
        d = np.hypot(dx, dy)
        img *= 1 - cover(d - size - 9)
        lx, ly = (fx - bx), (fy - by)
        m = np.hypot(lx, ly)
        img += cover(d - size) * (0.05 + 0.95 * step(-0.35, 0.75, (dx * lx + dy * ly) / (m * size)))
    d = np.hypot(X - fx, Y - fy)
    img += cover(d - 17) * 1.6 + 0.16 * np.exp(-np.clip(d - 17, 0, None) / 9) + 0.022 * np.exp(-np.clip(d - 17, 0, None) / 46)
    return srgb(shoulder(img * 1.25))

def starfield():
    a = np.deg2rad(-58)
    def band_at(x, y):
        u, v = (x - W * 0.5) / W, (y - H * 0.56) / W
        return u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
    q, p = band_at(X, Y)
    warp = 0.10 * fbm(120, q * 1.6 + 5, p * 1.6 + 5, 4)
    glow = np.exp(-((p + warp) / 0.27) ** 2) * (0.35 + 0.65 * np.exp(-(q / 0.75) ** 2))
    cloud = np.clip(0.75 + 0.55 * fbm(130, q * 3.0, p * 3.8, 6, 0.55), 0, None)
    swirl = 0.07 * fbm(145, q * 2.6, p * 2.6, 5)
    lane = fbm(160, (q + swirl) * 1.9 + 4, (p + swirl) * 3.6 + 9, 7, 0.62)
    tau = np.clip(0.35 + 0.75 * lane, 0, None) * (0.35 + 1.0 * np.exp(-((p + warp - 0.02) / 0.13) ** 2))
    mass = glow * cloud * np.exp(-2.3 * tau)
    rng = np.random.default_rng(150)
    n = 110_000
    x, y = rng.uniform(0, W, n), rng.uniform(0, H, n)
    m = mass[y.astype(int), x.astype(int)]
    keep = rng.uniform(0, 1, n) < 0.10 + 0.95 * np.clip(1.6 * m, 0, 1)
    x, y = x[keep], y[keep]
    flux = np.minimum(0.042 * rng.uniform(0, 1, x.size) ** (-1 / 1.55), 22)
    img = splat(x, y, flux * 1.9, 0.80)
    big = flux > 2.2
    img += splat(x[big], y[big], flux[big] * 2.0, 1.7) + splat(x[big], y[big], flux[big] * 1.6, 7)
    lin = 0.060 * gaussian_filter(mass, 1.2) + img
    return srgb(shoulder(lin)) * (0.55 + 0.45 * step(0.10, 0.36, V))


SCENES = {f"wp_{f.__name__}": f for f in (
    void, horizon, filament, signal, edge, monolith, aperture, halfmoon, threshold, matrix,
    concentric, lattice, halftone, graphite, silk, strata, topography, eclipse, orbit, starfield)}


def render(name):
    img = SCENES[name]().astype(np.float32) * 255
    # Slightly soft grain survives JPEG quantisation, so it still dithers dark ramps; it scales to 0 with the signal, so black stays 0.
    grain = gaussian_filter(np.random.default_rng(1).normal(0, 1, (H, W)).astype(np.float32), 0.7) * 2.4
    if img.ndim == 2:
        img = img + grain * 1.5 * np.clip(img / 10, 0, 1)
        img = np.repeat(img[..., None], 3, 2)
    Image.fromarray(np.clip(np.round(img), 0, 255).astype(np.uint8)).save(
        OUT / f"{name}.jpg", quality=93, subsampling=0, optimize=True)
    return name


def check():
    total = 0
    for name in SCENES:
        path = OUT / f"{name}.jpg"
        img = np.asarray(Image.open(path).convert("RGB"))
        black = (img.max(2) == 0).mean() * 100
        total += path.stat().st_size
        print(f"{name:15} {path.stat().st_size / 1024:7.0f} KB  {img.shape[1]}x{img.shape[0]}  black {black:6.2f}%  max {img.max()}")
        assert img.shape == (H, W, 3)
        assert name not in OLED or black >= 85
        assert name != "wp_void" or black == 100
    print(f"total {total / 1048576:.2f} MB")
    assert total < 15 * 1048576


def sheet(path, names):
    w, h, gap = 330, 717, 14
    cols = min(5, len(names))
    rows = -(-len(names) // cols)
    out = Image.new("RGB", (cols * (w + gap) + gap, rows * (h + gap) + gap), (70, 70, 70))
    for i, name in enumerate(names):
        out.paste(Image.open(OUT / f"{name}.jpg").resize((w, h), Image.LANCZOS), (gap + i % cols * (w + gap), gap + i // cols * (h + gap)))
    out.save(path)


if __name__ == "__main__":
    args = sys.argv[1:]
    sheet_path = args.pop(args.index("--sheet") + 1) if "--sheet" in args else None
    names = [a for a in args if a != "--sheet"] or list(SCENES)
    OUT.mkdir(parents=True, exist_ok=True)
    with Pool(4) as pool:
        pool.map(render, names, chunksize=1)
    if sheet_path:
        sheet(sheet_path, names)
    check()
