"""Die göttliche Hand: rechte Hand mit Unterarm, Handfläche nach unten, Finger nach -Z.

Ergebnis: art/out/hand.omgm mit Netz, Knochen und Gewichten. Einheiten: Handlänge ~ 1.9.
Farbkanäle: R Verdeckung, G Nagel, B Rötung (Knöchel, Fingerspitzen), A Tätowierungsfläche.
"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from sdf import *

OUT = os.path.join(os.path.dirname(__file__), "out")
# Finger: Grundgelenk, Richtung in Grad (Spreizung), Glieder, Radien. Reihenfolge: Zeige-, Mittel-, Ring-, Kleinfinger.
FING = [(V(-.36, .03, -.42), -5, (.47, .29, .235), (.150, .128, .114, .092)), (V(-.115, .06, -.47), -1, (.52, .335, .25), (.155, .133, .117, .095)),
        (V(.13, .035, -.43), 4, (.48, .31, .245), (.147, .125, .111, .090)), (V(.355, -.02, -.33), 10, (.375, .225, .21), (.128, .108, .097, .080))]
SAG = (3, 9, 6)     # leichte Beugung in Ruhe, wirkt entspannt


def chain(base, yaw, seg):
    p = [base]; pit = 0
    for L, s in zip(seg, SAG):
        pit += s; y, x = np.radians(yaw), np.radians(pit); p.append(p[-1] + V(np.sin(y) * np.cos(x), -np.sin(x), -np.cos(y) * np.cos(x)) * L)
    return p
CH = [chain(b, y, s) for b, y, s, r in FING]
TH = [V(-.30, -.10, .30), V(-.56, -.17, .02), V(-.76, -.185, -.24), V(-.885, -.195, -.475)]; TR = (.215, .178, .150, .112)   # Daumen


def nail(tip, prev, r, up):
    """Rahmen des Nagels: Mitte, Drehung (Spalten = quer, hoch, längs)."""
    d = tip - prev; d = d / np.linalg.norm(d); u = up - d * (up @ d); u = u / np.linalg.norm(u); s = np.cross(d, u); return tip - d * r * .02 + u * r * .80, np.stack([s, u, d], 1).astype(np.float32), r
NAILS = [nail(c[3], c[2], f[3][3], V(0, 1, 0)) for c, f in zip(CH, FING)] + [nail(TH[3], TH[2], TR[3], V(-.45, .89, 0))]


def nail_field(P):
    d = np.full(P.shape[:-1], 9., np.float32)
    for c, M, r in NAILS: q = (P - c) @ M; bend = q[..., 0] ** 2 / r * .62; d = np.minimum(d, box(np.stack([q[..., 0], q[..., 1] + bend, q[..., 2]], -1), (0, 0, r * .16), (r * .68, r * .13, r * .76), r * .11))
    return d


def flesh(P):
    # Handteller: mehrere flache Körper, dazu Ballen und Mittelhandknochen.
    d = ell(P, (.0, -.03, .10), (.50, .175, .60)); d = su(d, ell(P, (-.03, .0, -.28), (.47, .150, .28)), .16); d = su(d, ell(P, (.02, -.05, .52), (.31, .165, .34)), .20)
    d = su(d, ell(P, (.30, -.10, .28), (.20, .165, .44)), .12); d = su(d, ell(P, (-.31, -.13, .22), (.20, .17, .36), rot("y", 32)), .12)
    d = su(d, cone(P, (.02, -.03, .66), (.03, .0, 1.25), .265, .29), .24); d = su(d, cone(P, (.03, .0, 1.25), (.04, .03, 2.6), .29, .43), .3); d = np.minimum(d, 9)
    d = su(d, ell(P, (.235, .13, .80), (.10, .09, .12)), .12)                                                    # Griffelfortsatz der Elle
    for (b, y, s, r), c in zip(FING, CH):
        w = V(.02, .015, .58) * V(1, 1, 1) + V(b[0] * .30, 0, 0); d = su(d, cone(P, w, b + V(0, .035, .04), .05, .085), .13)                 # Strecksehnen auf dem Handrücken
        f = tube(P, c, r)
        for i in (1, 2): f = su(f, ell(P, c[i] + V(0, .012, 0), (r[i] * 1.07, r[i] * 1.04, r[i] * 1.0)), .05)                             # Mittel- und Endgelenke
        f = su(f, ell(P, c[3] + (c[3] - c[2]) * .08 - V(0, r[3] * .22, 0), (r[3] * 1.0, r[3] * .88, r[3] * 1.12)), .05); f = su(f, ell(P, (c[1] + c[0]) / 2 - V(0, .035, 0), (r[0] * .95, r[0] * .95, s[0] * .40)), .06)
        d = su(d, su(f, ell(P, b + V(0, .055, .02), (.105, .098, .115)), .07), .085)                                                         # Knöchel
    t = tube(P, TH, TR); t = su(t, ell(P, TH[2] + V(-.01, .02, 0), (.165, .152, .15), rot("y", 28)), .05); t = su(t, ell(P, TH[3] - V(.01, .035, 0), (.128, .105, .15), rot("y", 28)), .05)
    d = su(d, t, .16); d = su(d, cone(P, (-.42, -.09, .02), (-.34, -.05, -.20), .085, .07), .16)                                                # Schwimmhaut
    return d


def full(P):
    d = flesh(P); n = nail_field(P); near = d < .06
    # Gelenkfalten, Handlinien und feine Unebenheit der Haut
    if near.any():
        q = P[near]; w = np.zeros(len(q), np.float32)
        for (b, y, s, r), c in zip(FING, CH):
            for i, amp in ((1, .0062), (2, .0045)):
                D = c[i + 1] - c[i - 1]; D = D / np.linalg.norm(D); a = (q - c[i]) @ D; e = length(q - c[i]) / r[i]; w += amp * np.cos(a / r[i] * 10.5 + noise(q, 7) * .9) * np.exp(-(a / (r[i] * .40)) ** 2) * step(1.7, 1.0, e)
                w += .009 * np.exp(-((a + r[i] * .02) / (r[i] * .15)) ** 2) * step(1.7, 1.0, e) * step(.0, -.05, q[:, 1] - c[i][1])                   # Beugefalte unten
        D = TH[3] - TH[1]; D = D / np.linalg.norm(D); a = (q - TH[2]) @ D; w += .006 * np.cos(a / .155 * 10) * np.exp(-(a / .065) ** 2) * step(1.8, 1, length(q - TH[2]) / .155)
        under = step(-.06, -.12, q[:, 1]); l1 = np.abs(q[:, 2] + .13 + .35 * (q[:, 0] - .1) ** 2 - .10 * q[:, 0]); l2 = np.abs(q[:, 2] - .02 + .45 * (q[:, 0] + .05) ** 2); l3 = np.abs(length(q[:, [0, 2]] - V(-.36, .30)) - .30)
        w += .013 * under * (np.exp(-(l1 / .013) ** 2) + np.exp(-(l2 / .013) ** 2) + np.exp(-(l3 / .014) ** 2)) * step(.42, .3, np.abs(q[:, 0])); w += fbm(q, 7, 3) * .006 + noise(q, 38) * .0016
        d = d.copy(); d[near] += w
    bed = ss(d, n - .010, .012); return np.minimum(bed, n)


def main():
    t0 = time.time(); h = .0175
    ax = (axis(-1.12, .66, h), axis(-.52, .52, h), axis(-1.72, 1.9, h, [(-1.72, .62, h)]))
    v, q = mesh(full, ax); n = normals(full, v, .004); v = project(full, v, n, 2); n = normals(full, v, .005)
    keep = v[:, 2] < 1.86; m = keep[q].all(1); q = q[m]; used = np.zeros(len(v), bool); used[q] = True; mp = np.cumsum(used) - 1; v, n, q = v[used], n[used], mp[q]
    nl = step(.004, -.004, nail_field(v) - .001) ; red = np.zeros(len(v)); red2 = [(c[i], r[i] * 1.5) for (b, y, s, r), c in zip(FING, CH) for i in (0, 1, 2, 3)] + [(TH[2], .22), (TH[3], .2)]
    for c, r in red2: red += np.exp(-(length(v - c) / r) ** 2)
    tat = step(-.02, .06, v[:, 1]) * step(.5, .72, n[:, 1]) ; col = np.stack([occlusion(full, v, n, .20) * .55 + occlusion(full, v, n, .05) * .45, nl, clamp(red), tat], 1)
    # Knochen: 0 Unterarm, 1 Hand, dann je Finger drei Glieder, zuletzt der Daumen
    J = [("arm", -1, V(.04, .03, 2.4)), ("hand", 0, V(.02, -.02, .68))]; B = [((.04, .03, 2.6), (.03, 0, .86), .36, None), ((.02, -.02, .62), (0, -.02, -.10), .36, None)]
    for i, (nm, c, r) in enumerate([(nm, c, f[3]) for nm, c, f in zip(("zeige", "mittel", "ring", "klein"), CH, FING)] + [("daumen", TH, TR)]):
        root = c[0]
        # Finger dürfen nur in ihrer eigenen Umgebung ziehen, sonst kleben Nachbarn aneinander.
        own = np.full(len(v), 1e9)
        for k in range(3): own = np.minimum(own, cone(v, c[k], c[k + 1], r[k], r[k + 1]))
        oth = np.full(len(v), 1e9)
        for j, (c2, r2) in enumerate([(a, f[3]) for a, f in zip(CH, FING)] + [(TH, TR)]):
            if j != i: oth = np.minimum(oth, np.minimum(np.minimum(cone(v, c2[0], c2[1], r2[0], r2[1]), cone(v, c2[1], c2[2], r2[1], r2[2])), cone(v, c2[2], c2[3], r2[2], r2[3])))
        mask = step(.05, -.03, own - oth)
        for k in range(3): J.append((f"{nm}{k + 1}", 1 if k == 0 else len(J) - 1, c[k])); a = c[k] + (c[k + 1] - c[k]) * (.22 if k == 0 else .1); B.append((a, c[k + 1] - (c[k + 1] - c[k]) * (.08 if k < 2 else 0), r[k] * 1.05, mask))
    bi, bw = skin(v, B, 5.5)
    os.makedirs(OUT, exist_ok=True)
    save(f"{OUT}/hand.omgm", vertex=v, normal=n, color=col.astype(np.float32), custom0=np.concatenate([v, np.ones((len(v), 1), np.float32)], 1), index=tris(q).reshape(-1, 1), bones=bi, weights=bw, joint_pos=np.array([j[2] for j in J], np.float32), joint_parent=np.array([[j[1]] for j in J]))
    open(f"{OUT}/hand.names", "w", newline="\n").write("\n".join(j[0] for j in J)); print(f"Hand: {len(v)} Punkte, {len(q) * 2} Dreiecke, {time.time() - t0:.0f} s")

if __name__ == "__main__": main()
