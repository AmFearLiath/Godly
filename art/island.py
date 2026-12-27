"""Die erste Insel: Höhe mit Erosion, Fluss mit Wasserfall, Bodenarten, Pflanzen und Orte.

Aufruf: python art/island.py [bild]   -> game/worlds/genesis/{map.json,*.bin}
Koordinaten: x nach Osten, z nach Süden, Ursprung Inselmitte, Meer bei 0.
"""
import json, os, sys, time, zlib
import numpy as np
import scipy.ndimage as ni

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "game", "worlds", "genesis"); N, CELL = 1025, 1.5; HALF = (N - 1) * CELL / 2
ax = np.linspace(-HALF, HALF, N, dtype=np.float32); X, Z = np.meshgrid(ax, ax); t0 = time.time()


def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def value(freq, seed, x=None, z=None):
    """Glattes Rauschen -1..1 mit Wellenlänge 1/freq."""
    r = np.random.default_rng(seed); g = r.uniform(-1, 1, (256, 256)).astype(np.float32); x, z = (X if x is None else x) * freq + 80.3, (Z if z is None else z) * freq + 41.7
    return ni.map_coordinates(g, [z % 256, x % 256], order=3, mode="grid-wrap").astype(np.float32)


def fbm(freq, octaves, seed, gain=.5, x=None, z=None): return sum(value(freq * 2 ** i, seed + i, x, z) * gain ** i for i in range(octaves))
def ridge(freq, octaves, seed, x=None, z=None): return sum((1 - 2 * np.abs(value(freq * 2 ** i, seed + i, x, z))) * .5 ** i for i in range(octaves))


def hill(cx, cz, rx, rz, turn=0, p=2):
    a = np.radians(turn); u, v = (X - cx) * np.cos(a) + (Z - cz) * np.sin(a), -(X - cx) * np.sin(a) + (Z - cz) * np.cos(a); return np.exp(-(((u / rx) ** 2 + (v / rz) ** 2) ** (p / 2)))


def erode(h, drops=300000, steps=52, seed=5):
    """Wassertropfen tragen Boden ab und lagern ihn in Senken wieder ab."""
    r = np.random.default_rng(seed)
    for _ in range(6):
        n = drops // 6; p = r.random((n, 2)) * (N - 4) + 2; v = np.zeros_like(p); load = np.zeros(n); w = np.ones(n); q = ni.gaussian_filter(h, .7); gz, gx = np.gradient(q, CELL); dh = np.zeros(N * N)
        for _ in range(steps):
            i = p.astype(int); k = i[:, 0] * N + i[:, 1]; g = np.stack([gz.ravel()[k], gx.ravel()[k]], 1); v = v * .72 - g * .9; l = np.linalg.norm(v, axis=1) + 1e-6; s = np.minimum(l, 1.4); p2 = np.clip(p + v / l[:, None] * np.maximum(s, .35)[:, None], 2, N - 3); j = p2.astype(int); drop = q.ravel()[k] - q.ravel()[j[:, 0] * N + j[:, 1]]
            cap = np.maximum(drop, .01) * l * w * 2.6; ch = np.where(load > cap, (load - cap) * .22, -np.minimum((cap - load) * .16, np.maximum(drop, 0) * .5)); ch *= (q.ravel()[k] > -1); load -= ch; np.add.at(dh, k, ch); w *= .976; p = p2
        h = h + ni.gaussian_filter(dh.reshape(N, N), .8).astype(np.float32) * .55
    return h


def spline(points, spacing=2.0):
    P = np.array(points, float); P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); out = []
    for i in range(1, len(P) - 2):
        t = np.linspace(0, 1, 60, endpoint=False)[:, None]; a, b, c, d = P[i - 1:i + 3]; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    Q = np.vstack([*out, P[-2:-1]]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q[:, :2], axis=0), axis=1))]); m = np.arange(0, s[-1], spacing); return np.stack([np.interp(m, s, Q[:, k]) for k in range(Q.shape[1])], 1)


def near(path, limit):
    """Abstand zum Linienzug und nächster Index, nur im Umkreis berechnet."""
    mark = np.full((N, N), -1, int); gi = np.clip(np.round((path[:, 1] + HALF) / CELL).astype(int), 0, N - 1), np.clip(np.round((path[:, 0] + HALF) / CELL).astype(int), 0, N - 1); mark[gi] = np.arange(len(path)); d, (iz, ix) = ni.distance_transform_edt(mark < 0, return_indices=True); k = mark[iz, ix]; best, bi = np.full((N, N), 1e9, np.float32), k.copy()
    for o in range(-3, 4): c = np.clip(k + o, 0, len(path) - 1); e = np.hypot(X - path[c, 0], Z - path[c, 1]); m = e < best; best = np.where(m, e, best); bi = np.where(m, c, bi)
    return best, bi


# ---------------------------------------------------------------- Grundform
wx, wz = X + fbm(.0046, 5, 11) * 82, Z + fbm(.0046, 5, 21) * 82; ang = np.arctan2(wz, wx); r = np.hypot(wx / 1.06, wz)
coast = 590 + 58 * np.sin(ang * 2 + .7) + 38 * np.sin(ang * 3 - 1.1) + 24 * np.sin(ang * 5 + 2.2); d = coast - r - 150 * hill(170, 560, 90, 130) - 110 * hill(-560, 130, 110, 90) - 90 * hill(520, -330, 90, 100)
land = step(-60, 120, d); cl = step(-.1, .7, value(.0062, 25) + .35 * value(.015, 26)); isl = sum(hill(x, z, a, a * .8, a) * b for x, z, a, b in ((-655, -190, 34, 46), (-640, -130, 18, 41), (470, 430, 40, 47), (520, 385, 20, 42), (250, -590, 26, 45), (-120, 590, 30, 40), (-60, 612, 14, 37)))
h = -34 + 34 * step(-190, 0, d) + isl * step(40, -60, d) + (3.5 + 13 * cl) * step(0, 96 - 74 * cl, d) + 7 * (1 - cl) * step(60, 330, d)
h += fbm(.006, 5, 31, .46) * 6.5 * land * (.45 + .55 * step(40, 200, np.hypot(X + 20, Z - 220))) + fbm(.0021, 2, 41) * 4 * land
# Hochgebirge im Norden, Vulkan im Osten, Hügelland im Westen
mw, mz = X + fbm(.007, 3, 51) * 34, Z + fbm(.007, 3, 61) * 34; rg = ridge(.0052, 5, 71, mw, mz)
north = hill(-70, -330, 270, 150, 8, 2.4); peak = hill(-150, -355, 95, 80) + .72 * hill(60, -385, 85, 70) + .55 * hill(-290, -290, 90, 70); h += north * (62 + 34 * rg) + peak * (96 + 42 * rg)
volc = np.hypot(X - 385, Z + 40) + fbm(.012, 3, 81) * 12; cone = np.clip(1 - volc / 215, 0, 1); h += 128 * cone ** 1.55 * (1 + .10 * ridge(.02, 3, 91)); h = np.where(volc < 40, np.minimum(h, 74 + (volc / 40) ** 2 * 34), h)
h += hill(-400, 40, 150, 120, 20) * (26 + 11 * rg) + hill(-160, 95, 60, 52) * 20 + hill(300, 270, 130, 90, -25) * (18 + 8 * rg) + hill(-300, 340, 110, 80) * 13
print("Form", f"{time.time() - t0:.0f} s", flush=True); h = erode(h.astype(np.float32)); print("Erosion", f"{time.time() - t0:.0f} s", flush=True)

# ---------------------------------------------------------------- Fluss: x, z, Wasserstand, halbe Breite
FALL = (-18, -168)
river = spline([(-78, -262, 86.5, 13), (-52, -222, 86.3, 9), (-26, -186, 86, 6), (-19, -170, 85.6, 5.4), (-17, -163.5, 48.2, 6.4), (-12, -148, 47.6, 12), (4, -118, 46.4, 7.5), (52, -70, 38, 5), (92, -20, 29, 5.5), (98, 42, 22, 5.6), (74, 100, 16.5, 6), (56, 160, 12, 6.5), (72, 222, 8.6, 7), (112, 288, 5.6, 8), (132, 352, 3, 9.5), (150, 420, .9, 12), (163, 490, .1, 17), (170, 540, .0, 24)])
river[:, 2] = np.minimum.accumulate(river[:, 2]); river[-14:, 2] = np.minimum(river[-14:, 2], .02)
# Steilstufe, über die der Fluss fällt
line = -166 + fbm(.03, 3, 101) * 7 + (np.abs(X - FALL[0]) / 90) ** 2 * 26; cut = np.exp(-((X - FALL[0]) / 78) ** 4) * step(-290, -240, Z) * step(-96, -132, Z); rough = fbm(.06, 3, 111)
face = 88 + rough * 1.6 - (40 + rough * 2) * step(-3.5, 4.5, Z - line); h = h * (1 - cut) + np.where(Z < line, np.maximum(face, np.minimum(h, 104)), np.minimum(np.maximum(h, 47), 53 + rough)) * cut * (Z < line + 6) + (Z >= line + 6) * cut * np.clip(h, 47.5, 52 + rough * 2)
dist, idx = near(river, 0); lev, wid = river[idx, 2].astype(np.float32), river[idx, 3].astype(np.float32); s = dist / wid; bank = lev + .55 + np.clip(dist - wid, 0, 40) * .10; far = 34 + 10 * value(.02, 121)
k = step(far, 0, dist - wid) * step(-30, 20, d); h2 = h * (1 - k) + np.clip(h, bank, bank + np.clip(dist - wid, 0, 99) * .75) * k; steep = ni.maximum_filter1d((np.abs(np.gradient(river[:, 2])) > 2.5).astype(np.float32), 3)[idx]; bed = lev - np.clip(1 - s ** 2, 0, 1) * np.clip(wid * .22, 1.2, 3.4) - .15 - steep * 5; blend = step(1.28, .92, s) * step(-60, 0, d); h = np.where(s < 1.28, h2 * (1 - blend) + np.minimum(bed, h2) * blend, h2).astype(np.float32)
lake = np.hypot((X + 92) / 40, (Z + 268) / 26) + value(.03, 131) * .16; h = np.where(lake < 1.35, h * step(1, 1.35, lake) + (86.5 - 6 * np.clip(1 - lake ** 2, 0, 1) + .8 * step(.9, 1.2, lake)) * (1 - step(1, 1.35, lake)), h).astype(np.float32)

# ---------------------------------------------------------------- Orte und Wege
PLACES = {"village": (-46, 176, 74), "temple": (-160, 96, 24), "quarry": (-150, -40, 26), "harbour": (18, 402, 30), "fields": (-34, 292, 48), "clearing": (-300, 330, 40), "ruin": (300, 262, 26), "nest": (-262, 128, 26), "crater": (385, -40, 40)}
for nm, (cx, cz, rad) in PLACES.items():
    if nm == "crater": continue
    e = np.hypot(X - cx, Z - cz); core = e < rad; y = float(np.median(h[core & (dist > 16)])) if (core & (dist > 16)).any() else float(np.median(h[core])); y = max(y, 2.2); k = step(rad * 1.75, rad * .62, e) * step(1.1, 2.4, s) * (.86 if nm in ("village", "fields", "clearing") else .96); soft = ni.gaussian_filter(h, 9); h = h * (1 - k) + (y + (soft - y) * .24) * k; print(nm, round(y, 1))
road = np.zeros((N, N), np.float32); wasser = s < 1.1; paths = []
for pts in ([(-46, 176), (-20, 230), (-26, 292), (0, 350), (18, 402)], [(-46, 176), (-96, 150), (-128, 116), (-160, 96)], [(-60, 150), (-88, 70), (-118, 10), (-150, -40)], [(-46, 176), (-110, 214), (-190, 268), (-300, 330)], [(-46, 176), (-150, 170), (-262, 128)], [(-20, 190), (20, 200), (66, 204), (110, 214), (200, 232), (300, 262)]):
    p = spline([(*q,) for q in pts], 2.0); p[1:-1] += np.stack([value(.03, 141, p[1:-1, 0], p[1:-1, 1]), value(.03, 142, p[1:-1, 0], p[1:-1, 1])], 1) * 5; paths.append(p); e, pi = near(p, 0); prof = ni.gaussian_filter1d(ni.map_coordinates(h, [(p[:, 1] + HALF) / CELL, (p[:, 0] + HALF) / CELL], order=1), 7); k = step(5.2, 1.6, e) * (1 - wasser); h = h * (1 - k * .8) + prof[pi] * k * .8; road = np.maximum(road, step(3.2, 1.1, e + value(.12, 143) * .8) * (1 - wasser))
n_edge = fbm(.012, 3, 191) * 14; edge = np.maximum(np.abs(X), np.abs(Z)) + n_edge; h = np.where(d < -190, np.minimum(h, -30), h); h = h * (1 - step(690, 735, edge)) - 32 * step(690, 735, edge); h = h.astype(np.float32)

# ---------------------------------------------------------------- Bodenarten
gz, gx = np.gradient(h, CELL); slope = 1 - 1 / np.sqrt(1 + gx ** 2 + gz ** 2); moist = np.exp(-np.clip(dist - wid, 0, 400) / 55); n1, n2 = fbm(.008, 4, 151), fbm(.02, 3, 161); clear = np.zeros((N, N), np.float32)
for nm, (cx, cz, rad) in PLACES.items(): clear = np.maximum(clear, step(rad * 1.32, rad * .86, np.hypot(X - cx, Z - cz) + n2 * 8))
clear = np.maximum(clear, step(9, 5, near(paths[0], 0)[0]) * 0 + road); lee = step(-.18, .32, n1 + .42 * hill(-330, 150, 190, 230) + .30 * hill(-250, -180, 160, 90) + .34 * hill(230, 90, 120, 160) + .26 * hill(230, 330, 160, 90) + .2 * moist - .30 * hill(-20, 210, 170, 160))
forest = lee * step(1.5, 4, h) * step(112, 92, h) * step(.30, .20, slope) * (1 - clear) * step(1.25, 1.8, s); sand = step(3.0, 1.2, h + n2 * .9) * step(.20, .10, slope); ash = step(200, 120, volc + n2 * 18); burnt = np.clip(ash, 0, 1)
grass = np.clip(1 - forest * .55, 0, 1) * step(1.2, 2.6, h + n2 * .4) * step(.30, .19, slope) * step(108, 86, h) * (1 - road) * step(1.1, 1.6, s) * (1 - burnt * .92); dry = np.clip(step(.1, .8, n2 * .6 + fbm(.004, 2, 171)) * .5 + burnt * .5 - moist * .4, 0, 1)
splat = np.stack([forest, road, sand, burnt], -1); cover = np.stack([grass, dry, np.zeros_like(grass), np.zeros_like(grass)], -1)

# ---------------------------------------------------------------- Pflanzen: Art, x, z, Größe, Drehung
KINDS = ["oak", "birch", "pine", "gold", "blossom", "dead", "snowpine", "palm", "bush", "berry", "fern", "herb", "flax", "reed", "mushroom", "log", "stump", "rock_s", "rock_m", "rock_l"]; rng = np.random.default_rng(9); used = {}; plants = []


def put(kind, prob, count, gap, s0, s1):
    p = np.clip(prob, 0, None).ravel(); w = p / p.sum(); c = rng.choice(N * N, size=min(count * 3, int((p > 0).sum())), replace=False, p=w); done = 0; g = max(gap, .6)
    for i in c:
        x, z = X.flat[i] + rng.uniform(-.7, .7), Z.flat[i] + rng.uniform(-.7, .7); kx, kz = int(x // 4), int(z // 4); q = int(g // 4) + 1
        if any((x - a) ** 2 + (z - b) ** 2 < max(g, e) ** 2 for u in range(kx - q, kx + q + 1) for v in range(kz - q, kz + q + 1) for a, b, e in used.get((u, v), ())): continue
        used.setdefault((kx, kz), []).append((x, z, gap * .6)); plants.append((KINDS.index(kind), x, z, rng.uniform(s0, s1), rng.uniform(0, 6.283))); done += 1
        if done >= count: break


dryl = step(-.1, .5, value(.006, 181)); high = step(44, 70, h + n2 * 10); low = 1 - high; open_ = grass * (1 - forest); steep = step(.12, .3, slope) * (h > 1) * (s > 1.5) * (1 - clear)
put("rock_l", steep * (h > 6) + .02 * (h > -2) * (h < 4) * (s > 2) * (1 - clear), 210, 15, .6, 1.5); put("rock_m", steep + .08 * forest + .05 * (h > -1.5) * (h < 3) * (1 - clear), 700, 6, .6, 1.4)
put("log", forest, 110, 7, .7, 1.2); put("stump", forest + clear * .03 * (h > 3), 150, 6, .7, 1.2); put("pine", forest * (high * 1.0 + low * .10) * (h < 98), 2300, 3.4, .75, 1.45); put("snowpine", step(84, 100, h) * step(.34, .2, slope) * (h < 150) * (1 - clear), 420, 4, .7, 1.2)
put("oak", forest * low * (1 - dryl * .7) + open_ * .012, 2500, 4.6, .7, 1.35); put("birch", forest * low * (.25 + dryl) * .8 + open_ * .008, 1500, 3.6, .75, 1.25); put("gold", forest * low * step(.45, .8, dry) + forest * low * .03, 260, 4.6, .7, 1.2); put("blossom", open_ * step(30, 5, np.abs(np.hypot(X + 160, Z - 96) - 34)) + open_ * .004, 60, 6, .7, 1.1)
put("dead", burnt * (volc > 60) * step(.34, .2, slope), 160, 7, .7, 1.2); put("palm", step(1.0, 1.8, h) * step(3.4, 2.4, h) * (slope < .1) * (Z > 150) * (s > 1.4), 90, 6, .8, 1.25)
put("bush", forest * .8 + open_ * .06, 2300, 2.2, .7, 1.5); put("berry", forest * step(.3, .0, forest - .7) * .5 + open_ * .03, 420, 3, .8, 1.2); put("fern", forest * (.4 + moist), 5200, .9, .7, 1.7); put("herb", open_ * (.2 + moist), 2600, .8, .7, 1.4); put("flax", open_ * moist, 700, .8, .8, 1.3)
put("reed", step(2.0, 1.3, s) * step(.82, 1.0, s) * (np.abs(river[idx, 2] - h) < 1.4) * (h > .2) * (Z > -130), 1500, .7, .8, 1.5); put("mushroom", forest * moist + forest * .1, 420, 1.5, .8, 1.6); put("rock_s", forest * .3 + steep + open_ * .1 + .3 * (s > 1.1) * (s < 1.8), 1700, 1.8, .5, 1.6)
P = np.array(plants, np.float32); P = P[np.lexsort((P[:, 0], np.floor(P[:, 1] / 48), np.floor(P[:, 2] / 48)))]; print("Pflanzen", len(P), {k: int((P[:, 0] == i).sum()) for i, k in enumerate(KINDS)})

# ---------------------------------------------------------------- Ablegen
os.makedirs(OUT, exist_ok=True); put_ = lambda nm, a: open(f"{OUT}/{nm}.bin", "wb").write(zlib.compress(a.tobytes(), 9)); b8 = lambda a: np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)
put_("height", h.astype("<f4").round(3)); put_("splat", b8(splat)); put_("cover", b8(cover)); put_("plants", P.astype("<f4"))
sample = lambda x, z: float(ni.map_coordinates(h, [[(z + HALF) / CELL], [(x + HALF) / CELL]], order=1)[0])
json.dump(dict(id="genesis", version=1, n=N, cell=CELL, kinds=KINDS, plants=len(P), places={k: [x, round(sample(x, z), 2), z, r_] for k, (x, z, r_) in PLACES.items()}, river=[[round(float(v), 2) for v in p] for p in river], lake=[-92, 86.5, -268, 44, 29], paths=[[[round(float(v), 1) for v in q] for q in p[::3]] for p in paths]), open(f"{OUT}/map.json", "w", newline="\n"), separators=(",", ":"))
print("Höhe", h.min(), h.max(), "Land", round(float((h > 0).mean()) * (N * CELL) ** 2 / 1e6, 2), "km²", f"{time.time() - t0:.0f} s", {f: os.path.getsize(f"{OUT}/{f}") // 1024 for f in os.listdir(OUT)})
if "bild" in sys.argv:
    from PIL import Image
    c = np.ones((N, N, 3)) * [.36, .52, .22]; m = lambda a, col: c.__setitem__(slice(None), c * (1 - a[..., None]) + np.array(col) * a[..., None]); m(forest, [.16, .32, .13]); m(sand, [.8, .74, .54]); m(burnt * .8, [.2, .17, .17]); m(step(.2, .32, slope), [.46, .44, .42]); m(step(112, 125, h), [.95, .96, 1]); m(road, [.55, .42, .28]); lit = np.clip(.62 + (gx * .7 + gz * .5) * .9, .25, 1.35); c *= lit[..., None]; water = (h < 0) | (s < .96) | (lake < .98); c[water] = np.array([.13, .38, .5]) * np.clip(1 + h[water, None] / 40, .4, 1)
    im = Image.fromarray((np.clip(c, 0, 1) ** .8 * 255).astype(np.uint8)); px = im.load()
    for k_, x, z, *_ in P[P[:, 0] < 8]: px[int((x + HALF) / CELL), int((z + HALF) / CELL)] = (24, 60, 22)
    os.makedirs(f"{HERE}/../proben", exist_ok=True); im.save(f"{HERE}/../proben/insel.png")
