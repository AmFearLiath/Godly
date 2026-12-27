"""Der Schriftzug OH MY GODS! als rissige Steinbuchstaben mit Goldrahmen und zwei Flügeln.

Flächen: s0 Buchstaben, s1 Rahmen und Kristall, s2 Federflügel (links), s3 Hautflügel (rechts).
Farbe s0: R Verdeckung, G Goldkante, B Riss, A Zufall je Buchstabe. Eigene Buchstabenformen, keine fremde Schrift.
"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from sdf import *
OUT = os.path.join(os.path.dirname(__file__), "out")


def bx(x, y, cx, cy, w, h): a = np.abs(x - cx) - w; b = np.abs(y - cy) - h; return np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) + np.minimum(np.maximum(a, b), 0)
def bar(x, y, a, b, w0, w1):
    dx, dy = b[0] - a[0], b[1] - a[1]; L = np.hypot(dx, dy); u = ((x - a[0]) * dx + (y - a[1]) * dy) / L; v = np.abs((x - a[0]) * dy - (y - a[1]) * dx) / L; t = clamp(u / L); return np.maximum(v - (w0 + (w1 - w0) * t), np.maximum(-y - 0 * y + min(a[1], b[1]), y - max(a[1], b[1])))
def ring(x, y, cx, cy, rx, ry, thick, thin): px, py = (x - cx) / rx, (y - cy) / ry; r = np.sqrt(px * px + py * py) + 1e-6; c = np.abs(px / r); return np.abs((r - 1) * (rx * c + ry * (1 - c))) - (thin + (thick - thin) * c * c)
def foot(x, y, cx, w, top): return bx(x, y, cx, .955 if top else .045, w, .045)


def glyph(ch, x, y):
    u = np.minimum
    if ch == "O": return ring(x, y, 0, .5, .40, .43, .135, .075)
    if ch == "H":
        d = u(bx(x, y, -.30, .5, .105, .5), bx(x, y, .30, .5, .105, .5)); d = u(d, bx(x, y, 0, .5, .3, .055))
        for s in (-.30, .30):
            for t in (0, 1): d = u(d, foot(x, y, s, .175, t))
        return d
    if ch == "M":
        d = u(bx(x, y, -.42, .5, .075, .5), bx(x, y, .42, .5, .105, .5)); d = u(d, u(bar(x, y, (-.42, 1), (-.02, .10), .11, .10), bar(x, y, (.42, 1), (-.02, .10), .06, .05)))
        for s in (-.42, .42): d = u(d, foot(x, y, s, .165, 0))
        return u(d, u(foot(x, y, -.48, .14, 1), foot(x, y, .48, .14, 1)))
    if ch == "Y": d = u(bar(x, y, (-.36, 1), (0, .42), .115, .10), bar(x, y, (.36, 1), (0, .42), .06, .06)); d = u(d, bx(x, y, 0, .24, .105, .25)); return u(u(d, foot(x, y, 0, .20, 0)), u(foot(x, y, -.37, .17, 1), foot(x, y, .37, .15, 1)))
    if ch == "G": d = ring(x, y, 0, .5, .40, .43, .135, .075); d = np.maximum(d, -bx(x, y, .42, .62, .26, .135)); d = u(d, bx(x, y, .36, .27, .10, .22)); return u(d, u(bx(x, y, .31, .475, .19, .045), bx(x, y, .415, .80, .045, .13)))
    if ch == "D": d = np.maximum(ring(x, y, -.14, .5, .50, .435, .14, .065), -x - .22); d = u(d, bx(x, y, -.30, .5, .105, .5)); return u(d, u(bx(x, y, -.30, .045, .175, .045), bx(x, y, -.30, .955, .175, .045)))
    if ch == "S":
        t = np.linspace(0, 1, 22); P = np.array([(.30, .79), (.22, .90), (.04, .945), (-.16, .91), (-.275, .79), (-.25, .655), (-.10, .56), (.08, .485), (.255, .39), (.30, .245), (.20, .10), (.0, .045), (-.20, .085), (-.31, .22)]); W = np.array([.055, .065, .072, .09, .115, .13, .14, .14, .13, .115, .09, .072, .065, .055]); d = None
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]; ab = b - a; q = clamp(((x - a[0]) * ab[0] + (y - a[1]) * ab[1]) / (ab @ ab)); e = np.sqrt((x - a[0] - q * ab[0]) ** 2 + (y - a[1] - q * ab[1]) ** 2) - (W[i] + (W[i + 1] - W[i]) * q); d = e if d is None else u(d, e)
        return u(d, u(bx(x, y, .335, .80, .045, .14), bx(x, y, -.345, .20, .045, .14)))
    if ch == "!": w = .06 + .085 * clamp((y - .33) / .67); return u(np.maximum(np.abs(x) - w, np.maximum(y - 1.02, .33 - y)), np.sqrt(x * x + (y - .13) ** 2) - .135)


# Zeichen, Mitte x, Fuß y, Höhe, Drehung in Grad, Vorsprung
SET = [("O", -1.84, 1.60, .98, 6, .02), ("H", -.76, 1.68, .98, 2, .06), ("M", .74, 1.68, .98, -2, .03), ("Y", 1.90, 1.60, .98, -6, .05), ("G", -2.42, -.14, 1.62, 4, .10), ("O", -.92, -.22, 1.60, 0, .16), ("D", .60, -.22, 1.60, -1, .12), ("S", 1.98, -.16, 1.62, -4, .10), ("!", 3.02, -.02, 1.72, -9, .06)]


ROCKS = [(-3.55, -.55, .15, .20), (-3.75, .10, .1, .15), (-3.2, -.95, .0, .13), (3.62, -.55, .05, .24), (3.35, -.95, .1, .14), (4.0, -.1, .1, .11), (-1.55, -.62, -.25, .15), (-1.2, -.70, -.2, .09), (1.55, -.60, -.25, .14), (1.9, -.72, -.2, .10), (2.4, -.55, -.2, .11), (-2.2, -.66, -.2, .10)]


def letters(P, only=None):
    d = np.full(P.shape[:-1], 9., np.float32); rough = fbm(P, .75, 4) * .032 + noise(P, 4.2) * .006
    for i, (c, cx, cy, h, a, z) in enumerate(SET):
        if only is not None and i != only: continue
        r = np.radians(a); X, Y = P[..., 0] - cx, P[..., 1] - cy; x, y = (X * np.cos(r) + Y * np.sin(r)) / h, (-X * np.sin(r) + Y * np.cos(r)) / h; g = glyph(c, x, y) * h - .030; dep = .27 * h ** .5; e = np.abs(P[..., 2] + z) - dep; b = .085; q = np.sqrt(np.maximum(g + b, 0) ** 2 + np.maximum(e + b, 0) ** 2) + np.minimum(np.maximum(g + b, e + b), 0) - b; d = np.minimum(d, q)
    if only is None or only == len(SET):
        for i, (cx, cy, cz, r) in enumerate(ROCKS): q = (P - V(cx, cy, cz)) @ rot("z", 40 * i) @ rot("x", 63 * i); d = np.minimum(d, np.maximum(np.max(np.abs(q) * V(1, 1.25, 1.1), -1), np.abs(q).sum(-1) * .66) - r * .8)
    return d + rough


def curve(pts, n=4):
    from scipy.interpolate import CubicSpline
    p = np.array(pts, float); t = np.arange(len(p)); u = np.linspace(0, len(p) - 1, (len(p) - 1) * n + 1); return [V(*q) for q in CubicSpline(t, p)(u)]


def swell(r, n=4): return tuple(np.interp(np.linspace(0, len(r) - 1, (len(r) - 1) * n + 1), np.arange(len(r)), r))


def frame(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; a = np.arctan2((y - .95) / 2.05, x / 3.72); r = np.sqrt((x / 3.72) ** 2 + ((y - .95) / 2.05) ** 2); e = (r - 1) * (3.72 * np.abs(np.cos(a)) + 2.05 * np.abs(np.sin(a))); gap = (np.abs(a - np.pi / 2) - .70) * -2.4; w = 1 - .45 * step(.5, .0, -gap); tw = .05 * np.sin(a * 26); d = np.sqrt((e + tw) ** 2 + (z - .16 + .05 * np.cos(a * 26)) ** 2) - .080 * w; d = np.minimum(d, np.sqrt((e - tw) ** 2 + (z - .16 - .05 * np.cos(a * 26)) ** 2) - .080 * w); d = np.minimum(d, np.sqrt((e - .22) ** 2 + (z - .18) ** 2) - .045 - .035 * np.abs(np.sin(a * 13))); d = np.maximum(d, gap)
    Q = mirror(P); d = np.minimum(d, tube(Q, curve([V(2.42, 2.52, .16), V(2.02, 2.80, .14), V(1.78, 3.02, .10), V(1.84, 3.28, .10), V(2.10, 3.24, .10), V(2.10, 3.06, .08)]), swell((.10, .095, .085, .07, .055, .03)))); d = np.minimum(d, tube(Q, curve([V(2.5, 2.55, .14), V(2.62, 2.95, .10), V(2.46, 3.36, .06)]), swell((.10, .075, .015))))
    pts = [V(.0, -1.10, .02), V(.55, -1.24, .02), V(1.2, -1.16, .02), V(1.62, -.92, .04), V(1.58, -.70, .04), V(1.38, -.72, .02), V(1.42, -.88, .0)]; d = np.minimum(d, tube(Q, curve(pts), swell((.12, .11, .09, .075, .06, .05, .035)))); d = np.minimum(d, tube(Q, curve([V(.3, -1.18, .0), V(.62, -1.46, .0), V(1.02, -1.48, .02), V(1.16, -1.32, .02), V(1.02, -1.26, .0)]), swell((.075, .065, .055, .045, .03))))
    # Medaillon: links Sonne mit Strahlen, rechts Teufel mit Hörnern
    c = P - V(0, -.80, -.34); disc = (np.sqrt((c[..., 0] / .34) ** 2 + (c[..., 1] / .36) ** 2 + (c[..., 2] / .16) ** 2) - 1) * .16; ang = np.arctan2(c[..., 1], -c[..., 0]); rr = np.hypot(c[..., 0], c[..., 1]); ray = np.maximum(np.abs(c[..., 2]) - .035, (rr - .36 - .16 * np.abs(np.cos(ang * 5.5)) ** 3) * .5); disc = np.minimum(disc, np.where(c[..., 0] < 0, ray, 9)); horn = tube(P, [V(.12, -.52, -.36), V(.27, -.42, -.38), V(.34, -.24, -.36)], (.075, .055, .012)); horn = np.minimum(horn, tube(P, [V(.30, -.72, -.34), V(.46, -.62, -.36), V(.52, -.46, -.34)], (.06, .042, .010))); disc = np.minimum(disc, horn)
    ax = np.abs(c[..., 0]) - .135; dent = np.sqrt((ax / 1.5) ** 2 + (c[..., 1] - .07 + ax * np.where(c[..., 0] > 0, .5, 0)) ** 2 + ((c[..., 2] + .15) * .7) ** 2) - .042; mouth = np.sqrt((np.hypot(c[..., 0], c[..., 1] - .06) - .20) ** 2 + ((c[..., 2] + .14) * .6) ** 2) - .018; mouth = np.where(c[..., 1] < -.05, mouth, 9); disc = np.maximum(disc, -np.minimum(dent, mouth)); disc = np.minimum(disc, tube(P, [V(0, -.70, -.48), V(0, -.82, -.53)], (.025, .045))); d = np.minimum(d, disc)
    s = np.abs(Q[..., 0]) / .20 + np.abs(y + 1.42) / .36 + np.abs(z + .10) / .15; return np.minimum(d, (s - 1) * .12)


def piece(job):
    f, lo, hi, h = job; f = globals()[f]; ax = [axis(lo[i], hi[i], h) for i in range(3)]; v, q = mesh(f, ax); n = normals(f, v, .006); v = project(f, v, n, 2); return v, normals(f, v, .008), q


def main():
    from concurrent.futures import ProcessPoolExecutor
    import berater
    t0 = time.time(); g = .026
    with ProcessPoolExecutor(6) as ex: L = ex.submit(piece, ("letters", (-4.05, -1.25, -.62), (4.2, 2.85, .44), g)); F = ex.submit(piece, ("frame", (-4.15, -1.88, -.58), (4.15, 3.46, .42), .026)); (v, n, q), fr = L.result(), F.result()
    ident = np.argmin(np.stack([letters(v, i) for i in range(len(SET) + 1)]), 0); edge = step(.30, .55, 1 - np.abs(n[:, 2])) * step(-.05, -.16, v[:, 2]); D = dict(vertex=v, normal=n, index=tris(q).reshape(-1, 1), color=np.stack([occlusion(letters, v, n, .16), edge, 0 * edge, ident / 10.0], 1), custom0=np.concatenate([v, 0 * v[:, :1]], 1))
    v, n, q = fr; gem = step(.02, -.02, (np.abs(v[:, 0]) / .20 + np.abs(v[:, 1] + 1.42) / .36 + np.abs(v[:, 2] + .10) / .15 - 1) - .06); D.update(s1_vertex=v, s1_normal=n, s1_index=tris(q).reshape(-1, 1), s1_color=np.stack([occlusion(frame, v, n, .12), gem, step(-.02, .02, v[:, 0]) * step(-.30, -.36, v[:, 2]) * step(.62, .50, np.hypot(v[:, 0], v[:, 1] + .80)), 0 * gem], 1))
    for s, nm, side, at, k in ((2, "engel", -1, V(-3.15, 1.35, .22), 2.0), (3, "kobold", 1, V(3.05, 1.55, .22), 2.3)):
        v, n, c, q, w, r = berater.wings(nm); keep = r if side > 0 else ~r; o = berater.K[nm]["WING"] * V(side, 1, 1); m = keep[q].all(1); q = q[m]; mp = np.cumsum(keep) - 1; v = (v[keep] - o) @ rot("z", 14 * -side) * k + at; D.update({f"s{s}_vertex": v, f"s{s}_normal": n[keep] @ rot("z", 14 * -side), f"s{s}_index": tris(mp[q]).reshape(-1, 1), f"s{s}_color": c[keep]})
    for a in list(D):  # Vorderseite zeigt nach -Z: spiegeln und Umlaufsinn drehen, custom0 behält die Leserichtung
        if a.endswith(("vertex", "normal")): D[a] = D[a] * V(-1, 1, 1)
        elif a.endswith("index"): D[a] = D[a].reshape(-1, 3)[:, ::-1].reshape(-1, 1)
    D = {a: (c.astype(np.float32) if c.dtype.kind in "fb" else c) for a, c in D.items()}; save(f"{OUT}/logo.omgm", **D); open(f"{OUT}/logo.names", "w").write(""); print("Logo:", {k: len(a) for k, a in D.items() if k.endswith("vertex")}, f"{time.time() - t0:.0f} s")


if __name__ == "__main__": main()
