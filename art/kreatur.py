"""Die Kreatur: wolfsbärenartiges Jungtier mit Mähne, Hörnern und Leuchtzeichen.

Ein Netz mit Knochen, Mimikformen und Genformen (Blend Shapes). Größe etwa 3.4 m lang,
im Spiel über die Lebensphase skaliert. Blick nach -Z, Boden y = 0.
Flächen: s0 Fellkörper, s1 Horn und Krallen, s2 Maul innen und Nase, s3 Augen, s4 Zähne.
Farbkanäle s0: R Verdeckung, G heller Bauchton, B Fellmuster (Rückenstreif), A Zeichenfläche.
custom0: Ruhelage + Felllänge, custom1: Strichrichtung + Steifheit.
"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from sdf import *
OUT = os.path.join(os.path.dirname(__file__), "out")

# ---------------------------------------------------------------- Gelenke (rechte Seite x > 0)
HIP, CHEST, NECK, HEAD = V(0, 1.42, 1.02), V(0, 1.50, -.42), V(0, 1.86, -.98), V(0, 2.16, -1.38)
SH, EL, WR, PA = V(.44, 1.36, -.62), V(.50, .86, -.42), V(.48, .34, -.66), V(.48, .13, -.86)
HP, KN, HK, FO = V(.36, 1.30, 1.06), V(.46, .80, .82), V(.42, .42, 1.24), V(.42, .13, 1.02)
TAIL = [V(0, 1.60, 1.42), V(0, 1.72, 1.86), V(0, 1.62, 2.30), V(0, 1.36, 2.68)]
EYE = V(.222, 2.335, -1.862); ER = .112
MOUTH_Y = 2.005


def head(P):
    Q = mirror(P); d = ell(Q, (0, 2.24, -1.52), (.40, .37, .44)); d = su(d, ell(Q, (.21, 2.12, -1.50), (.25, .25, .30)), .14)            # Schädel, Wangen
    d = su(d, ell(P, (0, 2.445, -1.60), (.28, .17, .26)), .14)                                                                             # Stirn
    d = su(d, cone(P, (0, 2.16, -1.76), (0, 2.095, -2.24), .245, .165), .13); d = su(d, box(P, (0, 2.155, -2.13), (.105, .095, .20), .08), .08)     # Schnauze
    d = su(d, ell(Q, (.095, 2.055, -2.18), (.105, .095, .165)), .05)                                                                       # Lefzen
    d = su(d, cone(Q, (.120, 2.475, -1.90), (.300, 2.490, -1.77), .042, .050), .07)                                                        # Brauenwulst
    # Augenhöhle, darüber Lider als dünne Schale um den Augapfel mit mandelförmiger Öffnung
    d = ss(d, ball(Q, EYE + V(.01, 0, -.02), ER + .012), .025); lid = np.maximum(ball(Q, EYE, ER + .021), -ball(Q, EYE, ER + .002)); q = Q - EYE; tilt = q[..., 1] - q[..., 0] * .16
    gap = np.maximum(np.maximum(tilt - .072 * np.sqrt(clamp(1 - (q[..., 0] / .118) ** 2)) - .004, -tilt - .060 * np.sqrt(clamp(1 - (q[..., 0] / .118) ** 2))), q[..., 2] + .02); d = su(d, ss(lid, gap, .012), .030)
    return d


def jaw(P, drop=0.0):
    q = P
    d = cone(q, (0, 1.985, -1.62), (0, 1.955, -2.14), .185, .115); return su(d, ell(q, (0, 1.935, -2.12), (.105, .07, .12)), .06)


def ear(P):
    Q = mirror(P); M = rot("z", -24) @ rot("x", 14); q = (Q - V(.295, 2.62, -1.40)) @ M; h = q[..., 1] + .06; w = np.maximum(.150 * np.sqrt(clamp(1 - (h / .40) ** 2 * .98)) * step(-.10, .02, h), 1e-3)
    d = np.maximum(length(np.stack([q[..., 0] / w, q[..., 2] / .062], -1)) - 1, -9) * .055; d = np.maximum(d, h - .37); d = np.maximum(d, -.12 - h); cup = ell(np.stack([q[..., 0], q[..., 1], q[..., 2]], -1), (0, .07, -.075), (.098, .24, .070)); return ss(d, cup, .025)


def limb_front(Q):
    d = cone(Q, SH + V(-.04, .10, .04), EL, .33, .205); d = su(d, cone(Q, EL, WR, .190, .150), .10); d = su(d, cone(Q, WR, PA + V(0, .02, .04), .152, .165), .10); return d


def paw(Q, c, s=1.0):
    d = ell(Q, c + V(0, .005, .02), V(.205, .125, .235) * s)
    for x, z in ((-.140, -.135), (-.050, -.205), (.050, -.205), (.140, -.135)): d = su(d, ell(Q, c + V(x, -.015, z) * s, V(.070, .088, .125) * s), .045)
    return d


def limb_back(Q):
    d = ell(Q, (.31, 1.18, 1.00), (.27, .48, .44), rot("x", -18)); d = su(d, cone(Q, KN + V(-.03, .10, .02), KN, .27, .195), .16); d = su(d, cone(Q, KN, HK, .19, .115), .12); d = su(d, cone(Q, HK, FO + V(0, .04, .08), .118, .135), .09); return d


def torso(P):
    Q = mirror(P); d = ell(P, (0, 1.47, -.40), (.56, .62, .66)); d = su(d, ell(P, (0, 1.42, .32), (.50, .54, .78)), .30); d = su(d, ell(P, (0, 1.44, .98), (.46, .50, .52)), .26); d = su(d, ell(P, (0, 1.24, -.72), (.36, .42, .36)), .2)
    d = su(d, cone(P, (0, 1.68, -.62), (0, 2.12, -1.34), .50, .375), .24); d = su(d, ell(Q, (.24, 1.72, -.52), (.24, .30, .36)), .16)     # Hals, Schulterblatt
    d = su(d, tube(P, TAIL, (.13, .175, .20, .10)), .12); return d


def furry(P):
    Q = mirror(P); d = torso(P); d = su(d, limb_front(Q), .16); d = su(d, limb_back(Q), .14); d = su(d, paw(Q, PA), .07); d = su(d, paw(Q, FO, .92), .07); d = su(d, head(P), .16); j = jaw(P)
    # Maulspalte: Unterkiefer bleibt hinten verwachsen und ist vorn getrennt.
    d = su(d, j, .010 + 0 * .1); slit = box(P, (0, MOUTH_Y + .004, -2.12), (.24, .013, .40), .012); d = ss(d, slit, .016); d = su(d, ear(P), .06); return np.minimum(d + noise(P, 2.3) * .008, 9)


def furry_solid(P):
    """Kopf ohne Maulspalte, um deren Innenseite zu erkennen."""
    return su(head(P), jaw(P), .10)


def horns(P):
    Q = mirror(P); pts = [(.17, 2.58, -1.46), (.235, 2.74, -1.40), (.335, 2.88, -1.36), (.425, 3.04, -1.42), (.455, 3.20, -1.54)]; d = tube(Q, [V(*p) for p in pts], (.088, .076, .060, .040, .010)); a = Q[..., 1] * 46 + Q[..., 0] * 18; d = d + .0045 * np.sin(a) * step(3.15, 2.8, Q[..., 1])
    pts = [(.31, 2.50, -1.30), (.40, 2.57, -1.22), (.49, 2.66, -1.20)]; d = np.minimum(d, tube(Q, [V(*p) for p in pts], (.050, .036, .008)))
    for c, s in ((PA, 1.0), (FO, .92)):
        for x, z in ((-.140, -.135), (-.050, -.205), (.050, -.205), (.140, -.135)):
            o = c + V(x, -.02, z) * s; d = np.minimum(d, tube(Q, [o + V(0, .022, -.080) * s, o + V(0, .010, -.155) * s, o + V(0, -.055, -.205) * s], (.034, .027, .006)))
    return d


def nose(P):
    Q = mirror(P); d = su(ell(P, (0, 2.205, -2.345), (.098, .066, .062)), ell(P, (0, 2.150, -2.335), (.050, .060, .045)), .04); d = ss(d, ell(Q, (.046, 2.190, -2.402), (.021, .017, .030)), .012); d = ss(d, box(P, (0, 2.13, -2.40), (.004, .05, .03), .003), .010); return d


def tongue(P): return np.minimum(ell(P, (0, 1.998, -1.97), (.098, .018, .27)), box(P, (0, 1.996, -1.80), (.135, .022, .12), .02))


def teeth_up(P):
    Q = mirror(P); d = np.full(P.shape[:-1], 9., np.float32)
    for x, z, l, r in ((.118, -2.205, .074, .020), (.052, -2.268, .036, .014), (.018, -2.280, .032, .013), (.140, -2.09, .036, .017), (.150, -2.00, .040, .020), (.158, -1.90, .040, .022)): d = np.minimum(d, cone(Q, (x, 2.035, z), (x, 2.035 - l, z - .008), r, .004))
    return d


def teeth_low(P):
    Q = mirror(P); d = np.full(P.shape[:-1], 9., np.float32)
    for x, z, l, r in ((.088, -2.215, .062, .017), (.035, -2.245, .030, .012), (.118, -2.06, .034, .016), (.128, -1.96, .036, .018)): d = np.minimum(d, cone(Q, (x, 1.972, z), (x, 1.972 + l, z), r, .004))
    return d


FIELD = dict(furry=furry, horns=horns, nose=nose, tongue=tongue, teeth_up=teeth_up, teeth_low=teeth_low)


def build(job):
    nm, lo, hi, h, fine = job; f = FIELD[nm]; ax = [axis(lo[i], hi[i], h, fine[i]) for i in range(3)]; v, q = mesh(f, ax); n = normals(f, v, .004); v = project(f, v, n, 2); n = normals(f, v, .006); return nm, v, n, q


def bones():
    J = [("root", None, V(0, 0, 0)), ("hip", "root", HIP), ("spine", "hip", V(0, 1.48, .34)), ("chest", "spine", CHEST), ("neck", "chest", NECK), ("head", "neck", HEAD), ("jaw", "head", V(0, 2.06, -1.62))]; pre = "hip"
    for i in range(3): J.append((f"tail{i + 1}", pre, TAIL[i])); pre = f"tail{i + 1}"
    for s, x in (("r", 1), ("l", -1)):
        m = V(x, 1, 1); J += [(f"ear_{s}", "head", V(.28, 2.56, -1.40) * m), (f"eye_{s}", "head", EYE * m), (f"leg_{s}1", "chest", SH * m), (f"leg_{s}2", f"leg_{s}1", EL * m), (f"leg_{s}3", f"leg_{s}2", WR * m), (f"hind_{s}1", "hip", HP * m), (f"hind_{s}2", f"hind_{s}1", KN * m), (f"hind_{s}3", f"hind_{s}2", HK * m)]
    return J


def weights(v, J):
    x = v[:, 0]; R, L = step(-.07, .07, x), step(.07, -.07, x); y, z = v[:, 1], v[:, 2]; B = {}; idx = {j[0]: i for i, j in enumerate(J)}; low = step(1.50, 1.18, y)
    hd = step(-1.02, -1.36, z) * step(1.55, 1.85, y); jw = step(MOUTH_Y + .01, MOUTH_Y - .01, y) * step(-1.58, -1.78, z) * step(1.6, 1.75, y)
    B["hip"] = ((0, 1.45, 1.25), (0, 1.45, .75), .50, None); B["spine"] = ((0, 1.46, .60), (0, 1.48, .05), .52, None); B["chest"] = ((0, 1.50, -.05), (0, 1.55, -.62), .56, None); B["neck"] = ((0, 1.80, -.86), (0, 2.02, -1.16), .42, 1 - hd * .7); B["head"] = ((0, 2.18, -1.42), (0, 2.14, -2.2), .40, hd * (1 - jw)); B["jaw"] = ((0, 1.98, -1.66), (0, 1.95, -2.2), .22, jw * hd)
    for i in range(3): B[f"tail{i + 1}"] = (TAIL[i] + (TAIL[i + 1] - TAIL[i]) * .15, TAIL[i + 1], .19, step(1.30, 1.55, z))
    for s, sx, m in (("r", 1, R), ("l", -1, L)):
        k = V(sx, 1, 1); fr = step(.25, -.05, z); hi = step(.35, .65, z)
        B[f"leg_{s}1"] = (SH * k, EL * k, .27, m * fr * step(1.62, 1.30, y) * step(.10, .30, np.abs(x))); B[f"leg_{s}2"] = (EL * k, WR * k, .17, m * fr * low); B[f"leg_{s}3"] = (WR * k + V(0, -.05, -.05), PA * k, .19, m * fr * low)
        B[f"hind_{s}1"] = (HP * k, KN * k, .27, m * hi * step(1.70, 1.30, y) * step(.08, .28, np.abs(x)) * step(1.62, 1.40, z)); B[f"hind_{s}2"] = (KN * k, HK * k, .17, m * hi * low); B[f"hind_{s}3"] = (HK * k + V(0, -.05, 0), FO * k, .17, m * hi * low); e = V(.30, 2.62, -1.40) * k; B[f"ear_{s}"] = (e, e + V(.12 * sx, .24, 0), .13, m * step(2.54, 2.62, y) * step(-1.60, -1.50, z) * step(.12, .2, np.abs(x)))
    names = list(B); bi, bw = skin(v, [B[n] for n in names], 5.0); return np.array([idx[n] for n in names], np.int32)[bi], bw


def shapes(v):
    """Mimik und Genformen als Verschiebungen der Punkte."""
    x, y, z = v.T; ax = np.abs(x); sx = np.sign(x); hd = step(-1.0, -1.35, z) * step(1.6, 1.9, y); O = np.zeros_like(v); up, lat, fwd = V(0, 1, 0), V(1, 0, 0), V(0, 0, 1); S = {}
    g = lambda c, r: np.exp(-(((np.stack([ax, y, z], 1) - V(*c)) / V(*r)) ** 2).sum(1)); lid_u = g((EYE[0], EYE[1] + .088, EYE[2] - .07), (.13, .045, .12)); lid_l = g((EYE[0], EYE[1] - .075, EYE[2] - .07), (.13, .045, .12))
    S["blink"] = -up * (lid_u * .125)[:, None] + up * (lid_l * .052)[:, None] - fwd * (lid_u * .030)[:, None]
    S["smile"] = (up * .055 + np.stack([sx, O[:, 0], O[:, 0]], 1) * .035 + fwd * .02) * g((.15, 2.01, -1.93), (.09, .07, .16))[:, None] + up * (lid_l * .022)[:, None]
    S["sad"] = up * (g((.10, 2.47, -1.88), (.075, .06, .12)) * .055)[:, None] - up * (g((.29, 2.47, -1.78), (.075, .06, .12)) * .035)[:, None] - up * (g((.15, 2.01, -1.95), (.08, .07, .15)) * .035)[:, None]
    S["angry"] = -up * (g((.10, 2.47, -1.88), (.085, .07, .12)) * .062)[:, None] + up * (g((.29, 2.48, -1.78), (.08, .06, .12)) * .022)[:, None] + up * (g((.085, 2.12, -2.24), (.08, .05, .12)) * .028)[:, None]
    S["snout"] = -fwd * (step(-1.80, -2.35, z) * hd * .26)[:, None]                                                                         # lange Schnauze
    t = step(-1.72, -2.1, z) * hd; S["broad"] = np.stack([x * t * .32 + sx * g((.24, 2.1, -1.5), (.2, .25, .3)) * .07, O[:, 0], O[:, 0]], 1)                 # breite Schnauze und Backen
    b = step(-1.3, -.7, z) * step(1.75, 1.35, z) * step(.55, .95, y); S["heavy"] = np.stack([x * b * .24, -(1.5 - y) * b * .14 * step(1.6, 1.2, y), O[:, 0]], 1)     # massiger Rumpf
    e = step(2.56, 2.80, y) * step(-1.62, -1.5, z) * step(.14, .22, ax) * hd; S["ears"] = np.stack([sx * e * .07, e * (y - 2.56) * .62, O[:, 0]], 1)
    return S


def main():
    from concurrent.futures import ProcessPoolExecutor
    t0 = time.time(); H = .034 if "grob" not in sys.argv else .05; hf = .0165
    jobs = [("furry", (-1.0, -.06, -2.52), (1.0, 3.12, 2.98), H, ([(-.40, .40, .026)], [(1.88, 2.62, hf)], [(-2.45, -1.68, hf)])), ("horns", (-.75, -.06, -1.75), (.75, 3.30, 1.1), .017, ([], [], [])), ("nose", (-.13, 2.05, -2.46), (.13, 2.30, -2.22), .009, ([], [], [])), ("tongue", (-.2, 1.95, -2.30), (.2, 2.06, -1.6), .012, ([], [], [])), *[(f"teeth_{k}", (-.2, 1.92, -2.32), (.2, 2.08, -1.84), .008, ([], [], [])) for k in ("up", "low")]]
    with ProcessPoolExecutor(6) as ex: M = {r[0]: r[1:] for r in ex.map(build, jobs)}
    J = bones(); names = [j[0] for j in J]; D = {}
    v, n, q = M["furry"]; q = q[(v[q][:, :, 1] > -.05).all(1)]; x, y, z = v.T; ax = np.abs(x); ao = occlusion(furry, v, n, .35) * .6 + occlusion(furry, v, n, .08) * .4
    head_m = step(-1.25, -1.55, z) * step(1.7, 1.95, y); snout = step(-1.80, -2.08, z) * step(1.7, 1.9, y); inear = clamp((-n[:, 2] - .2) * 2) * step(2.60, 2.70, y) * step(-1.62, -1.5, z) * step(.16, .22, ax)
    eye_d = np.minimum(length(v - EYE), length(v - EYE * V(-1, 1, 1))); mane = np.exp(-(((z + 1.02) / .42) ** 2)) * step(1.25, 1.75, y); belly = step(.15, -.55, n[:, 1]) * step(.85, 1.1, y); paws = step(.42, .20, y)
    # Felllänge: lange Mähne und Schweifspitze, kurze Schnauze, kaum an Pfoten und Augen
    L = .115 + .230 * mane + .05 * belly + .10 * step(1.7, 2.4, z) + .035 * step(1.7, 1.95, y) * step(-.6, .2, z) + .06 * step(2.42, 2.55, y) * step(-1.72, -1.5, z) * step(.16, .06, ax)
    L = L * (1 - snout * .90) * (1 - paws * .62) * (1 - .985 * np.exp(-(eye_d / .172) ** 12)) * (1 - inear * .75) * (1 - .35 * head_m * step(-1.5, -1.8, z)); cheek = np.exp(-((ax - .40) / .13) ** 2 - ((y - 2.10) / .20) ** 2 - ((z + 1.42) / .18) ** 2); L = L + .15 * cheek; L *= step(.02, .06, np.where(z < -1.78, np.abs(y - MOUTH_Y - .004) + step(-2.30, -2.38, z), 1))
    light = clamp(belly * .9 + snout * .85 * step(2.32, 2.16, y) + cheek * .8 + step(.45, .25, y) * .55 + .7 * np.exp(-(eye_d / .20) ** 2) * step(2.25, 2.42, y) * .7 + step(2.2, 2.6, z) * .7 + step(-.72, -.98, z) * step(1.75, 1.35, y) * .8 + inear * .6); stripe = clamp(step(.30, .06, ax) * step(1.55, 1.9, y) * step(-1.7, -1.2, z) + step(2.42, 2.56, y) * step(-1.90, -1.70, z) * .8 + mane * .45)
    # Zeichenflächen: Stirn, Schulter, Flanke
    sig = np.maximum(step(.20, .10, ax) * step(2.36, 2.44, y) * step(-1.95, -1.8, z) * step(-1.42, -1.55, z), step(.30, .42, ax) * step(-1.05, -.9, z) * step(.35, .1, z) * step(1.0, 1.15, y) * step(2.0, 1.85, y))
    inmouth = step(.034, .020, np.abs(y - MOUTH_Y - .004)) * step(-2.30, -2.22, z) * step(-1.72, -1.80, z) * step(-.02, -.05, furry_solid(v)); pad = step(.075, .045, y) * step(-.55, -.8, n[:, 1]); L = L * (1 - inmouth) * (1 - pad)
    # Strichrichtung: nach hinten und unten, an der Schnauze zurück, am Bauch herab
    comb = V(0, -.42, 1.0) + np.stack([np.sign(x) * .15, -.45 * clamp(1 - np.abs(n[:, 1])), 0 * x], 1); comb[:, 1] -= 1.1 * step(1.25, .7, y); comb[:, 2] *= 1 - .75 * step(1.25, .7, y); comb += cheek[:, None] * np.stack([np.sign(x) * 1.0, -.7 + 0 * x, .5 + 0 * x], 1); comb += (step(2.4, 2.6, y) * step(-1.75, -1.4, z))[:, None] * V(0, .9, .3); comb -= n * (comb * n).sum(1)[:, None]; comb /= np.linalg.norm(comb, axis=1)[:, None] + 1e-6
    bi, bw = weights(v, J); D.update(vertex=v, normal=n, color=np.stack([ao, light, stripe, sig], 1), index=tris(q).reshape(-1, 1), custom0=np.concatenate([v, L[:, None]], 1), tangent=np.concatenate([comb, np.ones((len(v), 1))], 1), custom1=np.stack([inmouth, pad, inear, mane], 1), custom2=np.concatenate([comb, np.exp(-(eye_d / .165) ** 10)[:, None]], 1), bones=bi, weights=bw)
    S = shapes(v); keys = list(S)
    for i, k in enumerate(keys): D[f"blend{i + 1}"] = S[k].astype(np.float32)
    rigid = lambda m, bone: (np.tile(np.array([[names.index(bone), 0, 0, 0]], np.int32), (m, 1)), np.tile(V(1, 0, 0, 0), (m, 1)))
    # Horn und Krallen: Krallen folgen Pfoten, Hörner dem Kopf
    v, n, q = M["horns"]; D.update({"s1_vertex": v, "s1_normal": n, "s1_index": tris(q).reshape(-1, 1), "s1_custom0": np.concatenate([v, (v[:, 1:2] > 1)], 1)}); b = np.where(v[:, 1] > 1, names.index("head"), np.where(v[:, 2] < 0, np.where(v[:, 0] > 0, names.index("leg_r3"), names.index("leg_l3")), np.where(v[:, 0] > 0, names.index("hind_r3"), names.index("hind_l3")))); tip = step(2.6, 3.2, v[:, 1]) + (v[:, 1] < 1) * step(.12, .02, v[:, 1]); D["s1_color"] = np.stack([occlusion(horns, v, n, .05), tip, 0 * tip, 0 * tip], 1); D["s1_bones"] = np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32); D["s1_weights"] = np.tile(V(1, 0, 0, 0), (len(v), 1))
    # Nase am Kopf, Zunge am Unterkiefer in einer Fläche
    a, c = M["nose"], M["tongue"]; v = np.concatenate([a[0], c[0]]); n = np.concatenate([a[1], c[1]]); q = np.concatenate([a[2], c[2] + len(a[0])]); isn = np.arange(len(v)) < len(a[0]); D.update({"s2_vertex": v, "s2_normal": n, "s2_index": tris(q).reshape(-1, 1), "s2_color": np.stack([np.ones(len(v)), isn * 1.0, 0 * isn, 0 * isn], 1), "s2_custom0": np.concatenate([v, 0 * v[:, :1]], 1)}); b = np.where(isn, names.index("head"), names.index("jaw")); D["s2_bones"] = np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32); D["s2_weights"] = np.tile(V(1, 0, 0, 0), (len(v), 1))
    # Augen: Kugeln mit Mittelachse nach vorn außen; Iris entsteht im Shader aus uv
    u, w = np.meshgrid(np.linspace(0, 2 * np.pi, 33), np.linspace(0, np.pi, 17)); sp = np.stack([np.sin(w) * np.cos(u), np.sin(w) * np.sin(u), -np.cos(w)], -1).reshape(-1, 3).astype(np.float32); g = np.array([[r * 33 + k, r * 33 + k + 1, (r + 1) * 33 + k + 1, (r + 1) * 33 + k] for r in range(16) for k in range(32)]); vs, ns, qs, bs = [], [], [], []
    for i, (s, sx) in enumerate((("r", 1), ("l", -1))): vs.append(sp * ER + EYE * V(sx, 1, 1)); ns.append(sp); qs.append(g + i * len(sp)); bs.append(np.full(len(sp), names.index(f"eye_{s}")))
    v = np.concatenate(vs); b = np.concatenate(bs); D.update({"s3_vertex": v, "s3_normal": np.concatenate(ns), "s3_index": tris(np.concatenate(qs)).reshape(-1, 1), "s3_uv": np.concatenate([sp[:, :2]] * 2), "s3_custom0": np.concatenate([np.concatenate([sp] * 2), np.repeat([[1.0], [-1.0]], len(sp), 0)], 1), "s3_bones": np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32), "s3_weights": np.tile(V(1, 0, 0, 0), (len(v), 1))})
    a, c = M["teeth_up"], M["teeth_low"]; v = np.concatenate([a[0], c[0]]); q = np.concatenate([a[2], c[2] + len(a[0])]); b = np.where(np.arange(len(v)) < len(a[0]), names.index("head"), names.index("jaw"))
    D.update({"s4_vertex": v, "s4_normal": np.concatenate([a[1], c[1]]), "s4_index": tris(q).reshape(-1, 1), "s4_custom0": np.concatenate([v, 0 * v[:, :1]], 1), "s4_color": np.ones((len(v), 4), np.float32), "s4_bones": np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32), "s4_weights": np.tile(V(1, 0, 0, 0), (len(v), 1))})
    D["joint_pos"] = np.array([j[2] for j in J], np.float32); D["joint_parent"] = np.array([[names.index(j[1]) if j[1] else -1] for j in J])
    D = {k: (a.astype(np.float32) if a.dtype.kind in "fb" else a) for k, a in D.items()}
    os.makedirs(OUT, exist_ok=True); save(f"{OUT}/kreatur.omgm", **D); open(f"{OUT}/kreatur.names", "w", newline="\n").write("\n".join(names)); print("Formen:", keys); print({k: len(m[0]) for k, m in M.items()}, f"{time.time() - t0:.0f} s")


if __name__ == "__main__": main()
