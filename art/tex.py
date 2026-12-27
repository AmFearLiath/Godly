"""Erzeugt alle kachelbaren Texturen selbst (keine Fremddaten).
<name>_a.png: Farbe + Hoehe im Alpha,  <name>_n.png: Normale XY, Rauheit (B), Verdeckung (A)
Aufruf: python art/tex.py [name ...]"""
import sys, os, numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy import ndimage as ni
from scipy.spatial import cKDTree
from PIL import Image
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "tex"); N = 1024
Y, X = np.mgrid[0:N, 0:N] / N
rgb = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
n01 = lambda a: (a - a.min()) / (np.ptp(a) + 1e-9)

def val(fx, fy, seed, dx=0, dy=0):
    g = np.random.default_rng(seed).random((fy, fx)); return ni.map_coordinates(g, [((Y + dy) % 1) * fy, ((X + dx) % 1) * fx], order=3, mode="grid-wrap")
def fbm(fx, fy=None, o=5, seed=0, g=.5, dx=0, dy=0):
    fy = fy or fx; r = 0; a = 1; s = 0
    for i in range(o):
        if max(fx, fy) << i > N // 2: break
        r = r + a * val(fx << i, fy << i, seed * 97 + i, dx, dy); s += a; a *= g
    return r / s
def ridged(f, o=5, seed=0, dx=0, dy=0):
    r = 0; a = 1; s = 0
    for i in range(o): r = r + a * (1 - np.abs(2 * val(f << i, f << i, seed * 31 + i, dx, dy) - 1)); s += a; a *= .5
    return r / s
def wor(n, seed=0, dx=0, dy=0, asp=1.0, grid=False):
    r = np.random.default_rng(seed); p = r.random((n, 2))
    q = np.stack([((X + dx) % 1).ravel(), ((Y + dy) % 1).ravel()], 1); t = cKDTree(p * [1, asp], boxsize=[1, asp]); d, i = t.query(np.minimum(q * [1, asp], [1 - 1e-9, asp - 1e-9]), k=2, workers=1)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N)
def stamps(n, seed, size, asp, cols, h0=0., ang=None, base=None, hbase=None, shape="leaf", hs=.35):
    """Viele kleine Formen uebereinander, kachelbar"""
    r = np.random.default_rng(seed); C = base.copy(); H = hbase.copy()
    for k in range(n):
        s = r.uniform(*size) * N; w = int(s) + 2; cy, cx = r.integers(0, N, 2); a = r.uniform(0, 2 * np.pi) if ang is None else r.normal(*ang)
        yy, xx = np.mgrid[-w:w + 1, -w:w + 1]; u = (xx * np.cos(a) + yy * np.sin(a)) / s; v = (-xx * np.sin(a) + yy * np.cos(a)) / (s * asp)
        if shape == "leaf": e = 1 - np.abs(v) / np.maximum(1e-3, (1 - u * u) * (1 - .35 * u)); m = (np.abs(u) < 1) & (e > 0); hh = np.sqrt(np.clip(e, 0, 1)) * .8 + .2 - .35 * np.exp(-(v * 9) ** 2)
        elif shape == "straw": e = 1 - np.abs(v); m = (np.abs(u) < 1) & (e > 0); hh = np.sqrt(np.clip(e, 0, 1))
        else: e = 1 - np.hypot(u, v); m = e > 0; hh = np.sqrt(np.clip(1 - np.hypot(u, v) ** 2, 0, 1))
        iy, ix = (yy + cy) % N, (xx + cx) % N; c = cols[r.integers(len(cols))] * r.uniform(.78, 1.18); lift = h0 + (1 - h0) * k / n
        C[iy[m], ix[m]] = np.clip(c * (.72 + .36 * hh[m][:, None]), 0, 1); H[iy[m], ix[m]] = lift * (1 - hs) + hh[m] * hs
    return C, H
def mix(a, b, t): return a * (1 - t[..., None]) + b * t[..., None]
def pal(t, *stops):
    t = np.clip(t, 0, 1) * (len(stops) - 1); i = np.minimum(t.astype(int), len(stops) - 2); S = np.array([rgb(s) if isinstance(s, str) else s for s in stops]); f = (t - i)[..., None]; return S[i] * (1 - f) + S[i + 1] * f
def save(name, C, H, rough, st=6., ao=None):
    H = n01(H); g = lambda ax: (np.roll(H, -1, ax) - np.roll(H, 1, ax)) * N / 1024 * st; nx, ny = -g(1), g(0); l = np.sqrt(nx * nx + ny * ny + 1)
    if ao is None:
        ao = 1.0
        for s, k in ((4, .5), (14, .8)): ao = ao - np.clip(ni.gaussian_filter(H, s, mode="wrap") - H, 0, 1) * k * 2
    ao = np.clip(ao, .25, 1); rough = np.broadcast_to(rough, H.shape); p = lambda *c: Image.fromarray((np.clip(np.stack(c, -1), 0, 1) * 255 + .5).astype(np.uint8), "RGBA")
    p(C[..., 0], C[..., 1], C[..., 2], np.clip(H, .004, 1)).save(f"{OUT}/{name}_a.png"); p(nx / l * .5 + .5, ny / l * .5 + .5, rough, ao).save(f"{OUT}/{name}_n.png"); print(name, flush=True)

M = {}
def tex(f): M[f.__name__] = f; return f

@tex
def grass():
    b = fbm(6, o=6, seed=3); C = pal(b, "#3f5a22", "#5c7a2c", "#7c9438"); H = fbm(24, o=5, seed=5) * .4
    C, H = stamps(9000, 1, (.006, .017), .10, [rgb(c) for c in ("#6b8a2f", "#4e7027", "#86a040", "#5b7c2b", "#a0ac50")], .1, None, C, H, "straw"); C, H = stamps(500, 2, (.006, .011), .6, [rgb(c) for c in ("#5f8a3a", "#4d7a34")], .7, None, C, H); save("grass", C, H, .92 - .12 * b, 5)
@tex
def forest():
    b = fbm(5, o=6, seed=13); C = pal(b, "#3a2a1b", "#54402a", "#6b5334"); H = fbm(16, o=6, seed=15) * .5
    C, H = stamps(700, 3, (.02, .06), .05, [rgb("#4a3522"), rgb("#6e5236")], .1, None, C, H, "straw"); C, H = stamps(2300, 4, (.010, .024), .52, [rgb(c) for c in ("#a86a2a", "#c08a35", "#8a4f24", "#6e4a28", "#b8a048", "#7a6a30")], .3, None, C, H); save("forest", C, H, .88, 6)
@tex
def rock():
    w = (fbm(4, seed=21) - .5) * .10; f1, f2, i = wor(34, 1, w, w * .7, 1); c1 = sm(.0, .035, f2 - f1); g1, g2, j = wor(190, 2, w * .6, -w * .4); c2 = sm(0, .014, g2 - g1); r = np.random.default_rng(4).random(400)
    tilt = r[i] * .5 + r[j + 40] * .18; base = ridged(5, 6, 7, w, w) * .35 + fbm(30, o=5, seed=9) * .16; H = (tilt + base) * (.35 + .65 * c1) * (.8 + .2 * c2)
    t = n01(tilt * .7 + fbm(9, seed=11) * .7); C = pal(t, "#5d5a58", "#7d7871", "#9a938a", "#b3aa9c"); C *= (.62 + .38 * c1 * (.7 + .3 * c2))[..., None]; l = sm(.60, .72, fbm(7, o=6, seed=17)) * sm(.35, .6, H); C = mix(C, rgb("#8d8f5a") * (.8 + .4 * fbm(40, o=3, seed=3))[..., None], l * .55); save("rock", C, H, .80 + .1 * t, 9)
@tex
def cliff():
    w = (fbm(3, seed=61) - .5) * .16; s = Y * 9 + (fbm(4, 3, seed=62) - .5) * 1.8; k = np.floor(s); f = s - k; r = np.random.default_rng(6).random(64); lay = r[(k % 9).astype(int)]; ed = sm(0, .16, f) * sm(1, .84, f)
    f1, f2, i = wor(60, 3, w, w * .3, .55); c = 1 - (1 - sm(0, .03, f2 - f1)) * sm(.45, .62, fbm(5, seed=64)); H = lay * .4 + np.random.default_rng(8).random(99)[i] * .3 + ridged(6, 6, 9) * .35; H = H * (.45 + .55 * ed) * (.6 + .4 * c)
    C = pal(n01(lay * .6 + fbm(12, 4, seed=66) * .8), "#6a605a", "#8a7d72", "#a89a88", "#c0b29c") * (.6 + .4 * ed * c)[..., None]; save("cliff", C, H, .84, 9)
@tex
def dirt():
    b = fbm(5, o=6, seed=31); f1, f2, i = wor(900, 3); r = np.random.default_rng(5).random(900); peb = sm(.0, .012, (.010 + .009 * r[i]) - f1) * (r[i] > .55); H = fbm(12, o=6, seed=33) * .5 + peb * .35
    C = mix(pal(b, "#6d5238", "#8b6b49", "#a88860"), pal(r[i], "#7a7066", "#a59a8a", "#c0b098"), peb * .85); save("dirt", C, H, .9 - peb * .15, 6)
@tex
def sand():
    w = (fbm(4, seed=41) - .5) * .25; rip = .5 + .5 * np.sin((Y * 16 + (fbm(3, seed=42) - .5) * 3) * 2 * np.pi); H = rip * .4 + fbm(5, o=4, seed=43) * .5 + fbm(200, o=1, seed=44) * .12; C = pal(n01(H * .6 + fbm(6, seed=45) * .5), "#c9ab78", "#dcc290", "#eed9ac"); save("sand", C, H, .86, 4)
@tex
def snow():
    H = fbm(4, o=5, seed=51, g=.42) * .8 + fbm(90, o=2, seed=52) * .06; C = pal(H, "#c9d8ea", "#e6eef7", "#ffffff"); save("snow", C, H, .55 + .2 * fbm(100, o=2, seed=53), 3.5)
@tex
def moss():
    f1, f2, i = wor(420, 9, (fbm(9, seed=1) - .5) * .05); H = sm(.05, 0, f1) * .6 + fbm(60, o=4, seed=55) * .4; C = pal(n01(H * .7 + fbm(6, seed=56) * .6), "#2f4a1c", "#4c6e26", "#7a9638", "#a3b24e"); save("moss", C, H, .95, 6)
def grain(seed, knots=5):
    """Maserung laeuft entlang X"""
    r = np.random.default_rng(seed); d = (fbm(3, 5, o=4, seed=seed) - .5) * .10; kn = np.zeros((N, N))
    for _ in range(knots): cx, cy, s = r.random(), r.random(), r.uniform(.012, .028); u = (X - cx + .5) % 1 - .5; v = (Y - cy + .5) % 1 - .5; q = np.exp(-((u / (s * 3)) ** 2 + (v / s) ** 2)); d += q * v * 1.6; kn = np.maximum(kn, np.exp(-((u / (s * .9)) ** 2 + (v / (s * .55)) ** 2)))
    return val(3, 40, seed + 1, 0, d) * .5 + val(6, 120, seed + 2, 0, d) * .3 + val(12, 300, seed + 3, 0, d) * .2, kn
@tex
def wood():
    g, kn = grain(71); H = n01(g) * .7 + fbm(30, 6, seed=3) * .2 - kn * .4; cr = sm(.80, .90, val(4, 70, 77)) ; H -= cr * .35; t = n01(g + (fbm(4, seed=8) - .5) * .5); C = pal(t, "#8a6a4a", "#b8936a", "#dcbc92") * (1 - .45 * kn - .4 * cr)[..., None]; save("wood", C, H, .72 + .15 * (1 - t), 4.5)
@tex
def bark():
    w = (fbm(6, seed=81) - .5) * .12; f1, f2, i = wor(150, 11, w, 0, .30); c = sm(0, .05, f2 - f1); H = c * .7 + ridged(8, 5, 12, w) * .3; C = pal(n01(H + fbm(6, seed=83) * .5), "#4a3a2c", "#786250", "#a08a70", "#b9a58a"); m = sm(.62, .75, fbm(5, seed=84)); C = mix(C, rgb("#7d8c45") * (.6 + .6 * H)[..., None], m * .5); save("bark", C, H, .9, 10)
@tex
def stone():
    H = fbm(7, o=7, seed=91, g=.58); p = sm(.68, .8, fbm(40, o=3, seed=92)); ch = val(5, 60, 93, 0, (fbm(4, seed=94) - .5) * .2); H = H * .6 + ch * .15 - p * .2; C = pal(n01(fbm(5, seed=95) * .7 + H * .6), "#a39c92", "#c2bab0", "#dcd6cc", "#efe9df") * (1 - p * .2)[..., None]; save("stone", C, H, .82 + p * .1, 6)
@tex
def plaster():
    w = (fbm(5, seed=101) - .5) * .3; H = fbm(4, 9, o=5, seed=102, dx=0) * .6 + val(14, 30, 103, 0, w) * .3 + fbm(120, o=2, seed=5) * .1; C = pal(n01(H * .5 + fbm(3, seed=104) * .8), "#d9cdb6", "#ece3d0", "#faf5e8"); save("plaster", C, H, .9, 3.5)
@tex
def marble():
    d = (fbm(4, o=5, seed=111) - .5) * .5; v = np.abs(val(3, 5, 112, d, d * .8) - .5) * 2; v2 = np.abs(val(7, 6, 113, d * .7, d) - .5) * 2; a = np.exp(-(v / .05) ** 2) * sm(.3, .6, fbm(4, seed=5)); b = np.exp(-(v2 / .05) ** 2) * .5 * sm(.4, .6, fbm(5, seed=6))
    C = mix(mix(pal(fbm(3, seed=114), "#e3e2e4", "#f7f5f1", "#ffffff"), rgb("#8e93a3"), a * .75), rgb("#c3a25c"), b * .8); save("marble", C, fbm(20, o=4, seed=7) * .2 - a * .3, .28 + .25 * a, 1.2)
@tex
def thatch():
    C = pal(fbm(6, seed=121), "#6d5128", "#8d6c36"); C, H = stamps(9000, 5, (.03, .075), .035, [rgb(c) for c in ("#c9a55a", "#b08a44", "#dcc07a", "#94713a", "#a98b52")], 0, (np.pi / 2, .10), C, np.zeros((N, N)), "straw", .5); save("thatch", C, H, .92, 5)
@tex
def cloth():
    n = 110; a = np.sin(X * n * 2 * np.pi); b = np.sin(Y * n * 2 * np.pi); ck = np.sign(np.sin(X * n * np.pi) * np.sin(Y * n * np.pi)); H = np.where(ck > 0, np.abs(a) * .6 + .4, np.abs(b) * .6 + .2) + (fbm(40, o=4, seed=131) - .5) * .8; C = pal(n01(fbm(8, seed=132) + H * .3), "#b8b4ae", "#dad6d0", "#f4f1ec"); save("cloth", C, H, .93, 1.6)
@tex
def leather():
    f1, f2, i = wor(2600, 12); H = sm(0, .008, f2 - f1) * .5 + fbm(10, o=5, seed=141) * .6; w = sm(.66, .76, fbm(5, o=6, seed=142)); C = pal(n01(fbm(6, seed=143) + H * .3), "#a89c90", "#cdc2b4", "#e8ded0") * (1 + w * .15)[..., None]; save("leather", C, H, .62 + .2 * w, 3)
@tex
def metal():
    f1, f2, i = wor(260, 13); H = sm(0, .045, f1) * .5 + fbm(8, o=6, seed=151) * .3; sc = sm(.86, .95, val(8, 220, 152)); C = pal(n01(fbm(6, o=6, seed=153)), "#b4b4b6", "#dcdcdc", "#f6f4f0") * (1 - .15 * sc)[..., None]; save("metal", C, H - sc * .15, .30 + .28 * n01(fbm(7, o=6, seed=154)) + .15 * sc, 2.2)
@tex
def crystal():
    f1, f2, i = wor(26, 14); r = np.random.default_rng(3).random(40); H = r[i] * .7 + sm(0, .03, f2 - f1) * .3; C = pal(n01(r[i] + fbm(5, seed=161) * .6), "#8fb7d8", "#c5e2f4", "#ffffff"); save("crystal", C, H, .12 + .15 * r[i], 3)
@tex
def skin():
    H = fbm(90, o=3, seed=171) * .5 + fbm(20, o=3, seed=172) * .3; C = pal(fbm(7, o=4, seed=173), "#f2e6e2", "#fff8f5", "#ffffff"); save("skin", C, H, .52 + .12 * fbm(12, seed=174), .7)
@tex
def hair():
    d = (fbm(3, 4, o=3, seed=181) - .5) * .06; g = val(2, 90, 182, 0, d) * .5 + val(3, 260, 183, 0, d) * .5; C = pal(n01(g), "#8d8d8d", "#cfcfcf", "#ffffff"); save("hair", C, g, .42 + .2 * g, 3.5)
@tex
def fur():
    C = pal(fbm(6, seed=191), "#8a8a8a", "#b4b4b4"); C, H = stamps(9000, 6, (.012, .034), .07, [np.ones(3) * c for c in (.62, .75, .88, .98)], 0, (np.pi / 2, .35), C, np.zeros((N, N)), "straw", .5); save("fur", C, H, .95, 4)

if __name__ == "__main__":
    names = sys.argv[1:] or list(M); os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(8) as ex: [f.result() for f in [ex.submit(M[n]) for n in names]]
