"""Dreht nach innen gewendete, geschlossene Teilkörper in GLB-Modellen um. Aufruf: python art/wenden.py [ordner ...]"""
import glob, json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def fix(path):
    raw = bytearray(open(path, "rb").read()); l = struct.unpack("<I", raw[12:16])[0]; j = json.loads(raw[20:20 + l]); base = 28 + l; turned = 0
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]]
        if v.get("byteStride"): raise SystemExit(path + ": verschachtelte Daten")
        return np.frombuffer(raw, t, a["count"] * c, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    for m in j["meshes"]:
        for p in m["primitives"]:
            P, N, I = acc(p["attributes"]["POSITION"]), acc(p["attributes"]["NORMAL"]), acc(p["indices"]).reshape(-1, 3)
            _, w = np.unique(np.round(P * 5000).astype(np.int64), axis=0, return_inverse=True); w = w.reshape(-1); T = w[I]; n = w.max() + 1
            k = connected_components(coo_matrix((np.ones(len(T) * 2), (np.r_[T[:, 0], T[:, 1]], np.r_[T[:, 1], T[:, 2]])), shape=(n, n)), directed=False)[1][T[:, 0]]
            Q = P[I].astype(np.float64); g = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]) / 2; mid = Q.mean(1); area = np.linalg.norm(g, axis=1); c = k.max() + 1
            A = np.bincount(k, area, c); C = np.stack([np.bincount(k, mid[:, i] * area, c) for i in range(3)], 1) / np.maximum(A, 1e-12)[:, None]
            V = np.bincount(k, ((mid - C[k]) * g).sum(1), c)
            many = np.bincount(k, minlength=c) >= 8                          # kleine offene Flächen, z. B. Dachuntersichten, bleiben
            bad = ((V < -0.02 * A ** 1.5) & many)[k]
            if '-v' in sys.argv and bad.any(): print(path[-22:], m['name'], [(int((k == q).sum()), round(float(V[q] / A[q] ** 1.5), 3), np.round(C[q], 2).tolist()) for q in np.unique(k[bad])][:4], 'gut:', int((V > 0).sum()))
            if bad.any():
                turned += int(bad.sum()); a = I[bad, 1].copy(); I[bad, 1] = I[bad, 2]; I[bad, 2] = a; v = np.unique(I[bad]); keep = np.setdiff1d(v, np.unique(I[~bad])); N[keep] = -N[keep]
    if turned: open(path, "wb").write(raw)
    return turned


for d in [a for a in sys.argv[1:] if a != '-v'] or ["game/assets/models/build", "game/assets/models/decor", "game/assets/models/flora"]:
    r = {f.replace("\\", "/").split("/")[-1]: fix(f) for f in sorted(glob.glob(d + "/*.glb"))}; print(d, {k: v for k, v in r.items() if v} or "nichts zu drehen")
