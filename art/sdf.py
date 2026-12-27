"""Formen aus Distanzfeldern: weiche Körper ohne Nahtstellen, erzeugt mit numpy.

Ablauf: Feldfunktion f(P) -> Abstand (negativ = innen) -> `mesh()` tastet nur nahe der
Oberfläche ab und baut ein Netz nach dem Verfahren der "Surface Nets".
Achsen wie in Godot: X rechts, Y oben, -Z vorn. Längen in Metern.
"""
import numpy as np
from scipy import ndimage as ni


def V(*a): return np.asarray(a, np.float32)
def length(p): return np.sqrt((p * p).sum(-1))
def clamp(x, a=0.0, b=1.0): return np.clip(x, a, b)
def step(a, b, x): t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- Grundformen
def ball(P, c, r): return length(P - V(*c)) - r


def ell(P, c, r, M=None):
    """Ellipsoid; M dreht die Punkte in dessen Rahmen."""
    q = P - V(*c)
    if M is not None: q = q @ M
    r = V(*r); k0 = length(q / r); k1 = length(q / (r * r))
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def cone(P, a, b, ra, rb):
    """Kapsel mit unterschiedlichen Endradien (genau genug für Glieder)."""
    a, b = V(*a), V(*b); ab = b - a; t = clamp(((P - a) @ ab) / (ab @ ab))
    return length(P - a - t[..., None] * ab) - (ra + (rb - ra) * t)


def tube(P, pts, rad):
    """Schlauch entlang eines Linienzugs mit weichen Übergängen."""
    d = None
    for i in range(len(pts) - 1):
        e = cone(P, pts[i], pts[i + 1], rad[i], rad[i + 1]); d = e if d is None else np.minimum(d, e)
    return d


def box(P, c, h, r, M=None):
    q = P - V(*c)
    if M is not None: q = q @ M
    q = np.abs(q) - V(*h) + r
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r


def su(a, b, k):
    """Weiche Vereinigung mit Radius k."""
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * h * k / 6


def ss(a, b, k): return -su(-a, b, k)     # a ohne b
def mirror(P): return np.concatenate([np.abs(P[..., :1]), P[..., 1:]], -1)


def rot(axis, deg):
    """Drehmatrix; `P @ rot(...)` dreht die Punkte entgegen, also den Körper mit."""
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    m = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis]
    return np.array(m, np.float32)


_rng = np.random.default_rng(5); _N = _rng.random((64, 64, 64), np.float32)
def noise(P, f):
    """Kachelbares weiches Rauschen, Mittel 0, Bereich etwa -1..1."""
    q = (P * f).reshape(-1, 3).T; return (ni.map_coordinates(_N, q, order=1, mode="grid-wrap") * 2 - 1).reshape(P.shape[:-1])
def fbm(P, f, o=4): return sum(noise(P + i * 7.3, f * 2 ** i) * .5 ** i for i in range(o)) / 1.9


# ---------------------------------------------------------------- Netz
def axis(lo, hi, h, fine=()):
    """Gitterachse mit Grundweite h; fine = [(von, bis, weite), ...] verdichtet Bereiche."""
    x = [lo]
    while x[-1] < hi:
        s = h
        for a, b, g in fine:
            d = max(a - x[-1], x[-1] - b, 0); s = min(s, g + d * .25)
        x.append(x[-1] + s)
    return np.array(x, np.float32)


def mesh(f, ax, block=16):
    """Surface Nets über ein (auch ungleichmäßiges) Gitter ax = (X, Y, Z)."""
    n = [len(a) for a in ax]; D = np.full(n, 1e3, np.float32)
    # Grobe Vorprüfung je Block, danach nur die Blöcke nahe der Oberfläche fein rechnen.
    B = [np.arange(0, m, block) for m in n]
    for i in B[0]:
        X = ax[0][i:i + block + 1]
        for j in B[1]:
            Y = ax[1][j:j + block + 1]
            cz = np.array([.5 * (ax[2][k] + ax[2][min(k + block, n[2] - 1)]) for k in B[2]], np.float32)
            c = np.stack(np.broadcast_arrays(.5 * (X[0] + X[-1]), .5 * (Y[0] + Y[-1]), cz), -1).astype(np.float32); d = f(c)
            for k, dd in zip(B[2], d):
                Z = ax[2][k:k + block + 1]; rad = .5 * np.sqrt((X[-1] - X[0]) ** 2 + (Y[-1] - Y[0]) ** 2 + (Z[-1] - Z[0]) ** 2)
                if abs(dd) > rad * 1.6 + .02: D[i:i + block, j:j + block, k:k + block] = dd; continue
                P = np.stack(np.meshgrid(X[:block], Y[:block], Z[:block], indexing="ij"), -1); D[i:i + block, j:j + block, k:k + block] = f(P)
    S = D < 0; cnt = sum(S[a:n[0] - 1 + a, b:n[1] - 1 + b, c:n[2] - 1 + c].astype(np.int8) for a in (0, 1) for b in (0, 1) for c in (0, 1))
    act = (cnt > 0) & (cnt < 8); I = np.argwhere(act); idx = np.full(act.shape, -1, np.int64); idx[act] = np.arange(len(I))
    acc = np.zeros((len(I), 3)); w = np.zeros(len(I)); o = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    pos = lambda e: np.stack([ax[q][I[:, q] + e[q]] for q in range(3)], -1); val = lambda e: D[I[:, 0] + e[0], I[:, 1] + e[1], I[:, 2] + e[2]]
    for a in o:
        for q in range(3):
            if a[q]: continue
            b = list(a); b[q] = 1; va, vb = val(a), val(b); m = (va < 0) != (vb < 0); t = np.where(m, va / np.where(m, va - vb, 1), 0)
            acc += (pos(a) * (1 - t)[:, None] + pos(b) * t[:, None]) * m[:, None]; w += m
    v = (acc / w[:, None]).astype(np.float32); F = []
    for q in range(3):
        u, r = [(1, 2), (2, 0), (0, 1)][q]; s0 = [slice(None)] * 3; s1 = [slice(None)] * 3; s0[q] = slice(0, -1); s1[q] = slice(1, None); a, b = S[tuple(s0)], S[tuple(s1)]
        E = np.argwhere(a != b); lim = np.array(act.shape); ok = (E[:, u] > 0) & (E[:, r] > 0) & (E[:, u] < lim[u]) & (E[:, r] < lim[r]); E = E[ok]; inside = a[tuple(E.T)]
        def at(du, dr): e = E.copy(); e[:, u] += du; e[:, r] += dr; return idx[tuple(e.T)]
        Q = np.stack([at(-1, -1), at(0, -1), at(0, 0), at(-1, 0)], -1); F.append(np.where(inside[:, None], Q, Q[:, ::-1]))
    return v, np.concatenate(F)


def normals(f, v, e=.002):
    g = np.stack([f(v + V(*(np.eye(3)[i] * e))) - f(v - V(*(np.eye(3)[i] * e))) for i in range(3)], -1); return g / (np.linalg.norm(g, axis=1)[:, None] + 1e-9)


def project(f, v, n, it=2):
    """Zieht die Punkte genau auf die Oberfläche."""
    for _ in range(it): v = v - n * np.clip(f(v), -.02, .02)[:, None]
    return v


def occlusion(f, v, n, reach):
    """Umgebungsverdeckung aus dem Feld selbst, 1 = frei."""
    o = 0
    for i, k in enumerate((.15, .35, .65, 1.0)): d = reach * k; o = o + np.clip(d - f(v + n * d), 0, d) / d * (.5 ** i)
    return np.clip(1 - o * .75, 0, 1)


def tris(q):
    """Vierecke zu Dreiecken in der von Godot erwarteten Drehrichtung (im Uhrzeigersinn)."""
    return np.concatenate([q[:, [0, 2, 1]], q[:, [0, 3, 2]]])


def skin(v, bones, sharp=4.0, k=4):
    """Gewichte aus dem Abstand zu Knochenstrecken. bones = [(a, b, radius, maske|None)]."""
    W = np.zeros((len(v), len(bones)), np.float32)
    for i, (a, b, r, m) in enumerate(bones):
        a, b = V(*a), V(*b); ab = b - a; t = clamp(((v - a) @ ab) / max(float(ab @ ab), 1e-9)); d = length(v - a - t[:, None] * ab) / r; w = 1 / (d + .05) ** sharp
        W[:, i] = w if m is None else w * m
    top = np.argsort(-W, 1)[:, :k]; g = np.take_along_axis(W, top, 1); g /= g.sum(1)[:, None] + 1e-12; return top.astype(np.int32), g.astype(np.float32)


def save(path, **arrays):
    """Schlichtes Binärformat für game/tools/mesh_import.gd: Name, Typ, Form, Daten."""
    import struct
    with open(path, "wb") as o:
        o.write(b"OMGM" + struct.pack("<I", len(arrays)))
        for k, a in arrays.items():
            a = np.ascontiguousarray(a); f = a.dtype.kind == "f"; a = a.astype(np.float32 if f else np.int32); nm = k.encode(); o.write(struct.pack("<II", len(nm), 1 if f else 0) + nm + struct.pack("<II", a.shape[0], a.size // max(1, a.shape[0]))); o.write(a.tobytes())
