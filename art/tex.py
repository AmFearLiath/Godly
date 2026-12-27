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
def broken(n, seed, warp, depth=1.0, asp=1.0):
    """Bruchflächen: jede Zelle ist eine eigene, schräg stehende Ebene; an den Grenzen entstehen Stufen statt gezeichneter Linien"""
    dx, dy = warp; f1, f2, i = wor(n, seed, dx, dy, asp); r = np.random.default_rng(seed + 900); p = np.random.default_rng(seed).random((n, 2)); g = r.normal(0, 1, (n, 2)); u = ((X + dx - p[i, 0] + .5) % 1 - .5); v = ((Y + dy - p[i, 1] + .5) % 1 - .5) * asp
    return r.random(n)[i] * .55 + (g[i, 0] * u + g[i, 1] * v) * depth * np.sqrt(n) * .42, r.random(n)[i], f2 - f1
def wear(C, H, light, amount=1.0, sizes=(3, 9, 26)):
    """Abrieb: vorstehende Kanten hell und glatt, Mulden dunkel und erdig"""
    cv = sum((H - ni.gaussian_filter(H, s, mode="wrap")) * k for s, k in zip(sizes, (3.2, 2.0, 1.3))); up, dn = sm(.03, .34, cv), sm(-.03, -.40, cv); return mix(C, np.broadcast_to(rgb(light), C.shape), up * .55 * amount) * (1 - .58 * dn * amount)[..., None], up, dn
def warped(f, seed, k): return (fbm(f, o=6, seed=seed, g=.58) - .5) * k, (fbm(f, o=6, seed=seed + 1, g=.58) - .5) * k
def lichen(C, seed, cover=.64):
    """Flechten: helle und ockerfarbene Krusten in zerfransten Flecken"""
    a = sm(cover, cover + .05, fbm(9, o=7, seed=seed, g=.62)); b = sm(cover + .04, cover + .08, fbm(13, o=6, seed=seed + 5, g=.62)); t = .75 + .5 * fbm(90, o=2, seed=seed + 2); return mix(mix(C, rgb("#a3a18e") * t[..., None], a * .40), rgb("#8f8458") * t[..., None], b * .34)
@tex
def rock():
    big, ta, _ = broken(9, 21, warped(5, 22, .20), .9); mid, tb, _ = broken(46, 31, warped(8, 32, .11), .8); fine, tc, _ = broken(260, 41, warped(18, 42, .045), .7)
    rough = ridged(7, 7, 51) * .5 + fbm(40, o=5, seed=52, g=.62) * .5; H = n01(big) * .62 + n01(mid) * .30 + n01(fine) * .11 + rough * .24; H = ni.gaussian_filter(H, .8, mode="wrap")
    # wenige echte Spalten: Höhenlinien eines Rauschens, nur stellenweise offen und verschieden breit
    q = np.abs(fbm(3, o=5, seed=61, g=.46) - .5); op = sm(.52, .72, fbm(4, seed=63)); sp = np.exp(-(q / (.0022 + .0035 * op)) ** 2) * op; H = H - sp * .15
    t = n01(ta * .30 + tb * .20 + fbm(6, o=6, seed=64) * .75); C = pal(t, "#5b5852", "#77716a", "#8d867c", "#a39a8c"); C *= (.90 + .20 * tc)[..., None] * (.86 + .28 * fbm(120, o=2, seed=65))[..., None]
    C, up, dn = wear(C, n01(H), "#bdb4a4"); C = mix(C, rgb("#4d4030"), dn * sm(.4, .7, fbm(8, seed=66)) * .45); C = lichen(C, 67); save("rock", C, H, .84 - .10 * up + .08 * dn, 9)
@tex
def cliff():
    # Bänke verschiedener Dicke mit versetzten Blöcken: Vorsprünge, Rücksprünge und ausgebrochene Ecken
    dx, dy = warped(4, 71, .16); r = np.random.default_rng(6); cut = np.sort(np.r_[0, np.cumsum(r.uniform(.5, 1.6, 8))]); cut = cut / cut[-1]; s = (Y + dy * .75 + .5 * (fbm(3, 2, seed=73) - .5) * .30) % 1; k = np.clip(np.searchsorted(cut, s, "right") - 1, 0, 7); th = cut[k + 1] - cut[k]; f = (s - cut[k]) / th
    out = r.random(8)[k]; nb = r.integers(3, 7, 8)[k]; bx = (X + dx * .8 + r.random(8)[k]) % 1 * nb; b = np.floor(bx); bf = bx - b; h = np.random.default_rng(7).random(97); rb = h[(k * 13 + b.astype(int) * 7) % 97]; rc = h[(k * 29 + b.astype(int) * 11 + 5) % 97]
    lip = np.sqrt(np.clip(1 - ((f - .42) / .60) ** 2, 0, 1)); side = np.sqrt(np.clip(1 - ((bf - .5) / .56) ** 2, 0, 1)); fine, tc, _ = broken(210, 81, warped(12, 82, .06), .7, .6); mid, tb, _ = broken(34, 83, warped(7, 84, .13), .9, .6)
    H = out * .30 + rb * .30 + lip * .20 + side * .14 * sm(.2, .5, rc) + n01(mid) * .26 + n01(fine) * .10 + ridged(8, 6, 85) * .14 + fbm(60, o=4, seed=86, g=.6) * .08; H = ni.gaussian_filter(H, .9, mode="wrap")
    t = n01(out * .28 + rb * .30 + fbm(7, 4, o=6, seed=87) * .9); C = pal(t, "#645c54", "#81776b", "#9a8e7e", "#b3a68f") * (.88 + .24 * tc)[..., None] * (.88 + .24 * fbm(110, o=2, seed=88))[..., None]; C, up, dn = wear(C, n01(H), "#cdc0a8", 1.0, (3, 10, 30))
    # Wasserläufer und Eisenrost ziehen senkrecht herab
    run = sm(.56, .78, val(26, 3, 89, (fbm(5, seed=90) - .5) * .04) * .7 + fbm(60, 4, o=2, seed=91) * .3); C = mix(C, C * rgb("#8c8580"), run * .55); C = mix(C, rgb("#8a6440") * (.8 + .4 * t)[..., None], sm(.60, .74, fbm(5, 3, o=6, seed=92)) * .35); C = mix(C, rgb("#4a3f30"), dn * .30); C = lichen(C, 93, .66); save("cliff", C, H, .86 - .08 * up + .06 * dn, 9)
def stones(n, seed, size, cols, C, H, round_=.5, lift=.5, tall=.55):
    """Lose Steine übereinander: Vielecke mit gewölbter Oberfläche und eigener Neigung"""
    r = np.random.default_rng(seed); sz = np.sort(r.uniform(*size, n) ** 1.0)[::-1] * N
    for j in range(n):
        s = sz[j]; w = int(s * 1.25) + 2; cy, cx = r.integers(0, N, 2); yy, xx = np.mgrid[-w:w + 1, -w:w + 1] / s; m = r.integers(5, 9); an = np.sort(r.uniform(0, 2 * np.pi, m)); rad = r.uniform(.62, 1.0, m); a = r.uniform(0, np.pi); k = r.uniform(.6, 1); u, v = xx * np.cos(a) + yy * np.sin(a), (-xx * np.sin(a) + yy * np.cos(a)) / k
        d = np.max([u * np.cos(t) + v * np.sin(t) - q for t, q in zip(an, rad)], 0); d = d * (1 - round_) + (np.hypot(u, v) - .82) * round_; ins = d < 0; e = np.clip(-d, 0, 1); g = r.normal(0, .22, 2); hh = np.clip(np.minimum(e * (4.5 - 2 * round_), 1) ** .6 * .75 + e * .35 + (g[0] * u + g[1] * v), 0, 1.2)
        iy, ix = (yy * s + cy).round().astype(int) % N, (xx * s + cx).round().astype(int) % N; b = H[iy[ins], ix[ins]].mean() if ins.any() else 0; new = b * lift + hh * tall * (.35 + .65 * s / sz[0]) + .10; old = H[iy, ix]; ok = ins & (new > old * .92)
        c = cols[r.integers(len(cols))] * r.uniform(.80, 1.16); C[iy[ok], ix[ok]] = np.clip(c * (.60 + .50 * np.clip(hh, 0, 1))[ok][:, None], 0, 1); H[iy[ok], ix[ok]] = new[ok]
        sh = (d >= 0) & (d < .22); C[iy[sh], ix[sh]] *= (.62 + 1.7 * d[sh])[:, None]
    return C, H
@tex
def scree():
    """Hangschutt: kantige Brocken in vielen Größen, dazwischen Grus und Erde"""
    b = fbm(7, o=6, seed=201); C = pal(b, "#4b4136", "#64584a", "#7b6d5a"); H = fbm(30, o=5, seed=202) * .16; cols = [rgb(c) for c in ("#8c8478", "#756e65", "#a09685", "#686159", "#91836f")]
    C, H = stones(2600, 1, (.004, .012), cols, C, H, .15, .8, .16); C, H = stones(520, 2, (.012, .030), cols, C, H, .12, .6, .42); C, H = stones(70, 3, (.034, .072), cols, C, H, .10, .4, .8); C *= (.88 + .24 * fbm(130, o=2, seed=203))[..., None]; C, up, dn = wear(C, n01(H), "#c4baa8", .7, (2, 6, 18)); save("scree", C, H, .88 - .06 * up, 8)
@tex
def gravel():
    """Bachkies: rund geschliffen, bunt gemischt"""
    b = fbm(6, o=5, seed=211); C = pal(b, "#5c5243", "#75684f", "#8c7c60"); H = fbm(40, o=4, seed=212) * .14; cols = [rgb(c) for c in ("#8b8a86", "#a7a196", "#6d6c6b", "#9b8468", "#7a6b5a", "#b7b1a4", "#5d6266")]
    C, H = stones(3200, 4, (.005, .012), cols, C, H, .75, .8, .16); C, H = stones(620, 5, (.012, .026), cols, C, H, .85, .6, .40); C, H = stones(46, 6, (.030, .052), cols, C, H, .85, .4, .7); C *= (.92 + .16 * fbm(150, o=2, seed=213))[..., None]; save("gravel", C, H, .62, 7)
@tex
def dirt():
    # festgetretener Weg: Erde, Spuren, vereinzelte eingetretene Steine in Erdfarbe
    b = fbm(5, o=7, seed=31, g=.58); H = fbm(12, o=6, seed=33, g=.58) * .55 + fbm(70, o=3, seed=34) * .12; C = pal(b * .7 + fbm(50, o=4, seed=35) * .3, "#5f4833", "#7d6146", "#9a7c59"); cr = sm(.62, .70, ridged(9, 5, 36)) * sm(.5, .7, fbm(4, seed=37)); H = H - cr * .05
    cols = [rgb(c) for c in ("#80705d", "#6f6457", "#937f66", "#74695e")]; C, H = stones(1500, 7, (.002, .006), cols, C, H, .5, 1, .07); C, H = stones(70, 8, (.007, .017), cols, C, H, .55, 1, .16); C, up, dn = wear(C, n01(H), "#b39a78", .5, (4, 12, 30)); save("dirt", C, H, .93 - .06 * up, 5)
@tex
def sand():
    w = (fbm(4, seed=41) - .5) * .25; rip = .5 + .5 * np.sin((Y * 16 + (fbm(3, seed=42) - .5) * 3) * 2 * np.pi); H = rip * .4 + fbm(5, o=4, seed=43) * .5 + fbm(200, o=1, seed=44) * .12; C = pal(n01(H * .6 + fbm(6, seed=45) * .5), "#c9ab78", "#dcc290", "#eed9ac"); save("sand", C, H, .86, 4)
@tex
def snow():
    H = fbm(4, o=5, seed=51, g=.42) * .8 + fbm(90, o=2, seed=52) * .06; C = pal(H, "#c9d8ea", "#e6eef7", "#ffffff"); save("snow", C, H, .55 + .2 * fbm(100, o=2, seed=53), 3.5)
@tex
def moss():
    # Polster aus vielen kleinen Kuppen, oben hell, dazwischen fast schwarz
    dx, dy = warped(14, 221, .03); H = 0
    for n, sd, k in ((70, 9, .55), (420, 10, .30), (2600, 11, .15)): f1, _, i = wor(n, sd, dx, dy); H = H + k * np.sqrt(np.clip(1 - (f1 * np.sqrt(n) * 1.05) ** 2, 0, 1)) * (.7 + .3 * np.random.default_rng(sd).random(n)[i])
    H = H + fbm(150, o=2, seed=55) * .16; t = n01(H * .8 + fbm(6, o=5, seed=56) * .5); C = pal(t, "#1f3013", "#3d5a1f", "#5f7e2c", "#8a9c42"); br = sm(.62, .74, fbm(7, o=6, seed=57)); C = mix(C, pal(t, "#3a2f18", "#6b5a2b", "#9a8a48"), br * .55); save("moss", C, H, .97, 6)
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

LAYERS = ["grass", "forest", "dirt", "sand", "rock", "cliff", "snow", "moss", "scree", "gravel"]          # Reihenfolge wie in terrain.gdshader

def pack(names):
    """PNG nach WebP wandeln und die Bodenebenen (2 Spalten) in ground_a/ground_n einsetzen; übrige Ebenen bleiben, wie sie sind"""
    for k in "an":
        path = f"{OUT}/ground_{k}.webp"; old = np.array(Image.open(path).convert("RGBA")); new = np.zeros((len(LAYERS) // 2 * N, 2 * N, 4), np.uint8); new[:min(len(old), len(new))] = old[:len(new)]
        for n in names:
            im = Image.open(f"{OUT}/{n}_{k}.png")
            if n in LAYERS: i = LAYERS.index(n); new[i // 2 * N:(i // 2 + 1) * N, i % 2 * N:(i % 2 + 1) * N] = np.array(im)
            if n not in LAYERS or n == "dirt" or os.path.exists(f"{OUT}/{n}_{k}.webp"): im.save(f"{OUT}/{n}_{k}.webp", lossless=True, exact=True, method=4)
            im.close(); os.remove(f"{OUT}/{n}_{k}.png")
        if set(names) & set(LAYERS): Image.fromarray(new, "RGBA").save(path, lossless=True, exact=True, method=4)

if __name__ == "__main__":
    names = sys.argv[1:] or list(M); os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(8) as ex: [f.result() for f in [ex.submit(M[n]) for n in names]]
    pack(names)
