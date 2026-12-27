"""Die beiden göttlichen Berater: flauschiger Lichtgeist und kleiner Kobold.

Gleicher Aufbau wie die Kreatur (Flächen s0 Fell, s1 Horn, s2 Nase und Zunge, s3 Augen, s4 Zähne, s5 Flügel),
gemeinsames Skelett, damit beide dieselben Gesten spielen. Höhe etwa 1.9 m im Modell, im Spiel kleiner.
"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from sdf import *
OUT = os.path.join(os.path.dirname(__file__), "out")

K = dict(
    engel=dict(EYE=V(.183, 1.405, -.412), ER=.114, MY=1.175, FZ=-.60, SH=V(.40, .86, -.10), EL=V(.60, .62, -.22), HA=V(.58, .50, -.50), LEG=V(.21, .30, -.02), FOOT=V(.25, .09, -.14), WING=V(.20, .92, .34), EAR=V(.30, 1.74, .02)),
    kobold=dict(EYE=V(.162, 1.350, -.378), ER=.103, MY=1.120, FZ=-.60, SH=V(.31, .84, -.06), EL=V(.52, .60, -.10), HA=V(.52, .46, -.42), LEG=V(.17, .34, -.02), FOOT=V(.22, .09, -.16), WING=V(.16, .90, .26), EAR=V(.36, 1.42, .00)))


def eyes(P, Q, d, k, wide):
    q = Q - k["EYE"]; R = k["ER"]; d = ss(d, ball(Q, k["EYE"] + V(.01, 0, -.02), R + .012), .025); lid = np.maximum(ball(Q, k["EYE"], R + .022), -ball(Q, k["EYE"], R + .002)); tilt = q[..., 1] - q[..., 0] * (-.12 if wide else .34); arc = np.sqrt(clamp(1 - (q[..., 0] / (R * 1.06)) ** 2))
    gap = np.maximum(np.maximum(tilt - R * (.765 if wide else .61) * arc - .004, -tilt - R * (.684 if wide else .59) * arc), q[..., 2] + .02); return su(d, ss(lid, gap, .012), .028)


def solid(nm, P):
    k = K[nm]; Q = mirror(P)
    if nm == "engel":
        d = ell(P, (0, .62, .02), (.47, .52, .43)); h = ell(P, (0, 1.36, -.06), (.49, .44, .44)); h = su(h, ell(Q, (.24, 1.24, -.22), (.24, .20, .24)), .12); h = su(h, ell(P, (0, 1.235, -.46), (.17, .115, .16)), .10); # Wangenpolster und weicher Nasenrücken.
        h = su(h, ell(Q, (.081, 1.237, -.508), (.136, .080, .103)), .043)
        h = su(h, ell(Q, (.272, 1.260, -.345), (.138, .128, .119)), .067)
        h = su(h, ell(P, (0, 1.127, -.434), (.151, .099, .127)), .043)
        # Stirnlocke und zwei seitliche Federbüschel
        h = su(h, tube(P, [V(-.073, 1.697, -.16),V(.004,1.820,-.177),V(.095,1.873,-.163),V(.161,1.851,-.141)], (.099,.083,.045,.009)),.046)
        h = su(h, cone(Q,(.308,1.241,-.212),(.526,1.288,-.152),.123,.013),.056)
        d = su(d, h, .16)
        d = su(d, cone(Q, k["SH"], k["EL"], .150, .120), .10); d = su(d, cone(Q, k["EL"], k["HA"], .118, .112), .08); d = su(d, ell(Q, k["HA"] + V(0, -.02, -.05), (.105, .09, .12)), .05); d = su(d, cone(Q, k["LEG"], k["FOOT"] + V(0, .05, .06), .20, .14), .12)
        d = su(d, ell(Q, (.281, 1.705, .02), (.107, .184, .084), rot("z", -28)), .08); d = su(d, ell(P, (0, .42, .46), (.13, .13, .14)), .08)
    else:
        d = ell(P, (0, .56, .02), (.31, .40, .27)); d = su(d, ell(P, (0, .84, -.02), (.32, .26, .25)), .14); h = ell(P, (0, 1.30, -.07), (.40, .36, .38)); h = su(h, ell(Q, (.20, 1.18, -.22), (.18, .15, .20)), .10); h = su(h, cone(P, (0, 1.19, -.34), (0, 1.165, -.54), .165, .105), .10); h = su(h, cone(Q, (.07, 1.455, -.42), (.27, 1.52, -.30), .040, .052), .05); h = su(h,ell(Q,(.077,1.188,-.517),(.121,.080,.102)),.05)
        h = su(h,ell(Q,(.23,1.204,-.329),(.130,.099,.086)),.046)
        h = su(h,ell(P,(0,1.064,-.438),(.145,.076,.124)),.06)
        h = su(h,cone(Q,(.267,1.183,-.197),(.453,1.215,-.112),.093,.012),.049)
        h = su(h,tube(P,[V(-.026,1.551,-.061),V(.006,1.693,-.112),V(.116,1.79,-.062)],(.10,.076,.008)),.042)
        d = su(d, h, .10)
        d = su(d, cone(Q, k["SH"], k["EL"], .110, .078), .08); d = su(d, cone(Q, k["EL"], k["HA"], .078, .070), .06); d = su(d, ell(Q, k["HA"] + V(0, -.01, -.05), (.085, .065, .10)), .04); d = su(d, cone(Q, k["LEG"], k["FOOT"] + V(0, .05, .05), .155, .085), .10)
        for i in (-1, 0, 1): d = su(d, cone(Q, k["HA"] + V(i * .045, -.01, -.11), k["HA"] + V(i * .062, -.03, -.20), .034, .026), .025)
        # Große spitze Ohren
        q = (Q - V(.36, 1.40, .0)) @ (rot("z", -62) @ rot("y", 18)); hh = q[..., 1]; w = np.maximum(.135 * np.sqrt(clamp(1 - (np.abs(hh - .10) / .42) ** 1.5)), 1e-3); e = (length(np.stack([q[..., 0] / w, q[..., 2] / .045], -1)) - 1) * .042; e = np.maximum(np.maximum(e, hh - .50), -.10 - hh); e = ss(e, ell(q, (0, .17, -.05), (.085, .25, .050)), .02); d = su(d, e, .05)
        d = su(d, tube(P, [V(0, .36, .22), V(0, .26, .50), V(0, .36, .80), V(0, .64, .98)], (.085, .055, .042, .032)), .08)
    d = su(d, ell(Q, k["FOOT"], (.145 if nm == "engel" else .105, .10, .21)), .06); return d


def grin(nm, x):
    # Die Oberlippe ist in der Mitte geteilt. Grimms Mundwinkel stehen schief.
    u = np.minimum(np.abs(x) / .171, 1.)
    return (.042 if nm=="engel" else .049)*u*u - .013*np.sin(u*np.pi) + (.0 if nm=="engel" else .066)*x

def furry(nm, P):
    k = K[nm]; Q = mirror(P); d = solid(nm, P); d = eyes(P, Q, d, k, nm == "engel"); # Gebogener, zu den Mundwinkeln hin schmaler werdender Mund.
    lip = P.copy()
    lip[...,1] -= grin(nm,P[...,0])
    opening = ell(lip,(0,k["MY"],-.495),(.192,.024 if nm=="engel" else .026,.218))
    return ss(d,opening,.008)+noise(P,3.)*.003


def horn(nm, P):
    k = K[nm]; Q = mirror(P); d = np.full(P.shape[:-1], 9., np.float32); f = k["FOOT"]
    for x in (-.07, 0, .07): d = np.minimum(d, cone(Q, f + V(x, .01, -.18), f + V(x, -.03, -.25), .026, .008))
    if nm == "kobold":
        t = tube(Q, [V(.17, 1.58, -.10), V(.27, 1.74, -.04), V(.33, 1.92, -.06), V(.29, 2.08, -.18)], (.078, .062, .042, .008)); d = np.minimum(d, t + .004 * np.sin(Q[..., 1] * 70))
        for i in (-1, 0, 1): d = np.minimum(d, cone(Q, k["HA"] + V(i * .062, -.03, -.205), k["HA"] + V(i * .066, -.06, -.265), .020, .004))
        q = P - V(0, .74, 1.02); s = np.maximum(np.abs(q[..., 0]) * .85 + q[..., 1] * .5 - .085, -q[..., 1] - .08 + np.abs(q[..., 0]) * .55); d = np.minimum(d, np.maximum(s, np.abs(q[..., 2] - q[..., 1] * .3) - .016))
    return d


def nose(nm,P):
    y = 1.278 if nm=="engel" else 1.234
    z = -.623 if nm=="engel" else -.646
    q = mirror(P)
    d = su(ell(P,(0,y,z),(.068,.040,.048)),ell(P,(0,y-.027,z),(.031,.029,.035)),.023)
    return ss(d,ell(q,(.038,y-.009,z-.041),(.014,.010,.013)),.004)
def tongue(nm, P): k = K[nm]; return ell(P, (0, k["MY"] - .012, k["FZ"] + .12), (.079, .013, .108))


def teeth(nm, P):
    k = K[nm]; Q = mirror(P); m = k["MY"]; z = k["FZ"]
    if nm == "engel": return box(Q, (.017, m - .001, z + .032), (.014, .015, .009), .006)
    d = cone(Q, (.107, m + .027, z + .026), (.119, m - .053, z + .035), .022, .003)

    return d


def build(job):
    nm, part, lo, hi, h = job; f = lambda P: globals()[part](nm, P); ax = [axis(lo[i], hi[i], h, [(-.34, .34, h * .7)] if part == "furry" and i == 0 else ([(1.05, 1.56, h * .62)] if part == "furry" and i == 1 else ([(-.70, -.28, h * .62)] if part == "furry" else []))) for i in range(3)]; v, q = mesh(f, ax); n = normals(f, v, .003); v = project(f, v, n, 2); n = normals(f, v, .005); return (nm, part), v, n, q


def bones(nm):
    k = K[nm]; J = [("root", None, V(0, 0, 0)), ("hip", "root", V(0, .36, 0)), ("chest", "hip", V(0, .72, 0)), ("head", "chest", V(0, 1.04, 0)), ("jaw", "head", V(0, k["MY"] + .02, -.22)), ("tail1", "hip", V(0, .36, .22)), ("tail2", "tail1", V(0, .26, .50)), ("tail3", "tail2", V(0, .36, .80))]
    for s, x in (("r", 1), ("l", -1)):
        m = V(x, 1, 1); J += [(f"eye_{s}", "head", k["EYE"] * m), (f"ear_{s}", "head", k["EAR"] * m), (f"arm_{s}1", "chest", k["SH"] * m), (f"arm_{s}2", f"arm_{s}1", k["EL"] * m), (f"arm_{s}3", f"arm_{s}2", k["HA"] * m), (f"leg_{s}", "hip", k["LEG"] * m), (f"wing_{s}1", "chest", k["WING"] * m), (f"wing_{s}2", f"wing_{s}1", (k["WING"] + V(.42, .30, .10)) * m)]
    return J


def weights(nm, v, J):
    k = K[nm]; x, y, z = v.T; names = [j[0] for j in J]; up = step(.98, 1.14, y); jw = step(k["MY"] + .008, k["MY"] - .008, y-grin(nm,x)) * step(-.30, -.42, z) * step(.24, .16, np.abs(x)) * step(1.0, 1.06, y)
    B = {"hip": ((0, .30, 0), (0, .52, 0), .42, 1 - up), "chest": ((0, .72, 0), (0, .95, 0), .40, 1 - up), "head": ((0, 1.20, -.05), (0, 1.45, -.05), .45, up * (1 - jw)), "jaw": ((0, k["MY"], -.3), (0, k["MY"], -.6), .2, jw)}
    if nm == "kobold":
        for i, (a, b) in enumerate((((0, .36, .26), (0, .26, .50)), ((0, .26, .50), (0, .36, .80)), ((0, .36, .80), (0, .64, .98)))): B[f"tail{i + 1}"] = (a, b, .08, step(.22, .32, z) * (1 - up))
    for s, sx in (("r", 1), ("l", -1)):
        m = V(sx, 1, 1); side = step(-.02, .06, x * sx); out = side * step(.24, .40, x * sx) * (1 - up); B[f"arm_{s}1"] = (k["SH"] * m, k["EL"] * m, .13, out); B[f"arm_{s}2"] = (k["EL"] * m, k["HA"] * m, .11, out); B[f"arm_{s}3"] = (k["HA"] * m, (k["HA"] + V(0, 0, -.15)) * m, .10, out); B[f"leg_{s}"] = (k["LEG"] * m, k["FOOT"] * m, .20, side * step(.46, .30, y) * step(.3, .2, z)); e = k["EAR"]; B[f"ear_{s}"] = (e * m, (e + (V(.06, .16, 0) if nm == "engel" else V(.38, .20, .06))) * m, .12, side * (step(1.64, 1.70, y) if nm == "engel" else step(.36, .44, x * sx) * step(1.2, 1.3, y)))
    N = list(B); bi, bw = skin(v, [B[n] for n in N], 5.0); return np.array([names.index(n) for n in N], np.int32)[bi], bw


def shapes(nm, v):
    k = K[nm]; E = k["EYE"]; R = k["ER"]; x, y, z = v.T; ax = np.abs(x); sx = np.sign(x); O = np.zeros_like(v); up, fwd = V(0, 1, 0), V(0, 0, 1); g = lambda c, r: np.exp(-(((np.stack([ax, y, z], 1) - V(*c)) / V(*r)) ** 2).sum(1)); s = R / .112
    lu = g((E[0], E[1] + .092 * s, E[2] - .06), (.15 * s, .052 * s, .12)); ll = g((E[0], E[1] - .080 * s, E[2] - .06), (.15 * s, .050 * s, .12)); S = {}; wide = 1.45 if nm == "engel" else 1.0
    S["blink"] = -up * (lu * .125 * s * wide)[:, None] + up * (ll * .055 * s * wide)[:, None] - fwd * (lu * .03)[:, None]
    c = (.14, k["MY"], k["FZ"] + .10); S["smile"] = (up * .055 + np.stack([sx, O[:, 0], O[:, 0]], 1) * .035) * g(c, (.08, .06, .15))[:, None] + up * (ll * .03)[:, None]
    b = E[1] + R + .035; S["sad"] = up * (g((.09, b, E[2] - .04), (.075, .06, .14)) * .060)[:, None] - up * (g((E[0] + .08, b, E[2] + .04), (.08, .06, .14)) * .042)[:, None] - up * (g(c, (.08, .06, .15)) * .04)[:, None]
    S["angry"] = -up * (g((.08, b, E[2] - .04), (.085, .07, .14)) * .070)[:, None] + up * (g((E[0] + .09, b, E[2] + .04), (.08, .06, .14)) * .03)[:, None]
    return S


def wings(nm):
    """Rechter Flügel als Punkte, dazu Spiegelung. Farbe: R Verdeckung, G Lage 0..1 entlang, B Federnummer, A Schaft."""
    k = K[nm]; o = k["WING"]; vs, ns, cs, qs, w2 = [], [], [], [], []
    def strip(P, N, C, W): r, c = P.shape[:2]; b = sum(len(a) for a in vs); vs.append(P.reshape(-1, 3)); ns.append(N.reshape(-1, 3)); cs.append(C.reshape(-1, 4)); w2.append(W.reshape(-1)); qs.append(np.array([[b + i * c + j, b + i * c + j + 1, b + (i + 1) * c + j + 1, b + (i + 1) * c + j] for i in range(r - 1) for j in range(c - 1)]))
    arm = lambda t: o + V(.42, .30, .10) * min(t / .45, 1) + V(.52, .06, .04) * max(t - .45, 0) / .55
    if nm == "engel":
        rng = np.random.default_rng(3)
        for layer, (cnt, lo, hi, wd, lift) in enumerate(((17, .62, .98, .085, .0), (15, .40, .56, .075, .022), (13, .22, .30, .062, .040), (12, .10, .13, .055, .055))):
            for i in range(cnt):
                t = i / (cnt - 1); a = arm(t); ang = np.radians(-100 + 96 * t ** 1.25 + rng.normal() * 1.5); L = (lo + (hi - lo) * t ** .8) * (1 + rng.normal() * .03); d = V(np.cos(ang), np.sin(ang), .16); d /= np.linalg.norm(d); s = np.cross(d, V(0, 0, 1)); s /= np.linalg.norm(s); u = np.cross(s, d)
                g = np.linspace(0, 1, 9); h = np.linspace(-1, 1, 5); W = wd * np.sqrt(np.clip(1 - (2 * g - 1.0) ** 6, 0, 1)) * (.62 + .38 * np.sin(g * 2.6)); W[-1] = .006; P = a + d * (g[:, None, None] * L) + s * (W[:, None, None] * h[None, :, None]) + u * ((-.10 * L * g ** 2)[:, None, None] - (.22 * W[:, None] * h[None] ** 2)[..., None]) - V(0, 0, 1) * (lift + i * .0016); N = np.broadcast_to(-u, P.shape) + s * h[None, :, None] * .35
                strip(P, N, np.stack(np.broadcast_arrays(.62 + .38 * g[:, None], g[:, None], rng.random(), 1 - np.abs(h)[None]), -1), np.full(P.shape[:2], clamp(np.float32((t - .35) / .2))))
        g = np.linspace(0, 1, 11); a = np.linspace(0, 2 * np.pi, 9); C = np.array([arm(t) for t in g]); r = .058 * (1 - .55 * g); P = C[:, None] + (np.cos(a)[None, :, None] * V(0, 1, 0) + np.sin(a)[None, :, None] * V(0, 0, 1)) * r[:, None, None]; strip(P, P - C[:, None], np.broadcast_to(V(.9, .2, .5, 0), P.shape[:2] + (4,)), np.broadcast_to(clamp((g - .35) / .2)[:, None], P.shape[:2]))
    else:
        wr = arm(.45); tips = [wr + V(.66, .30, .10), wr + V(.72, -.14, .16), wr + V(.44, -.50, .16), wr + V(.04, -.62, .10), o + V(.02, -.34, .02)]
        fingers = [lambda t, e=e, b=b: (wr * (1 - t) + e * t + b * 4 * t * (1 - t)) if t <= 1 else e for e, b in zip(tips[:4], (V(-.02, .10, 0), V(.03, .05, .03), V(.05, .02, .04), V(.05, 0, .04)))] + [lambda t: o * (1 - t) + tips[4] * t]
        for a in range(4):
            g = np.linspace(0, 1, 13); h = np.linspace(0, 1, 11); A = np.array([fingers[a](t) for t in g]); B = np.array([fingers[a + 1](t) for t in g]) if a < 3 else np.array([o * (1 - t) + tips[4] * t for t in g]); P = A[:, None] * (1 - h[None, :, None]) + B[:, None] * h[None, :, None]; cut = np.sin(np.pi * h)[None, :, None] * g[:, None, None] ** 3 * .20; root = wr if a < 3 else (wr + o) / 2; P = P + (root - P) * cut + V(0, 0, .07) * (np.sin(np.pi * h)[None, :, None] * g[:, None, None]); N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9; N *= np.where(N[..., 2:] > 0, -1, 1); strip(P, N, np.stack(np.broadcast_arrays(.9, g[:, None], np.abs(h - .5)[None] * 2, 0), -1), np.full(P.shape[:2], 1.0) if a < 3 else np.broadcast_to(1 - h[None], P.shape[:2]))
        lines = [([o, arm(.2) + V(0, .02, 0), wr], (.046, .040, .036))] + [([f(t) for t in np.linspace(0, 1, 7)], np.linspace(.028, .006, 7)) for f in fingers[:4]]
        for C, r in lines:
            C = np.array(C); a = np.linspace(0, 2 * np.pi, 7); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; U = np.cross(T, V(0, 0, 1)); U /= np.linalg.norm(U, axis=1)[:, None]; R = np.cross(T, U); P = C[:, None] + (np.cos(a)[None, :, None] * U[:, None] + np.sin(a)[None, :, None] * R[:, None]) * np.array(r)[:, None, None]; strip(P, P - C[:, None], np.broadcast_to(V(1, .1, 1, 1), P.shape[:2] + (4,)), np.broadcast_to(clamp((np.linalg.norm(C - o, axis=1) - .2) / .25)[:, None], P.shape[:2]))
        v = wr + V(.02, .03, -.01); strip(*[np.stack([a, b]) for a, b in ((np.array([v + V(-.02, 0, 0), v + V(.02, 0, 0)]), np.array([v + V(0, .13, -.02)] * 2)), (np.array([[0, 0, -1]] * 2), np.array([[0, 0, -1]] * 2)), (np.array([[1, 0, 1, 1]] * 2),) * 2, (np.ones(2),) * 2)])
    v = np.concatenate(vs).astype(np.float32); n = np.concatenate(ns).astype(np.float32); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; c = np.concatenate(cs).astype(np.float32); q = np.concatenate(qs); w = np.concatenate(w2).astype(np.float32); m = V(-1, 1, 1); L = len(v)
    return np.concatenate([v, v * m]), np.concatenate([n, n * m]), np.concatenate([c, c]), np.concatenate([q, q[:, ::-1] + L]), np.concatenate([w, w]), np.arange(2 * L) < L


def finish(nm, M):
    k = K[nm]; J = bones(nm); names = [j[0] for j in J]; D = {}; v, n, q = M["furry"]; x, y, z = v.T; ax = np.abs(x); f = lambda P: furry(nm, P); ao = occlusion(f, v, n, .25) * .6 + occlusion(f, v, n, .06) * .4; ed = np.minimum(length(v - k["EYE"]), length(v - k["EYE"] * V(-1, 1, 1))); R = k["ER"]; face = step(-.30, -.44, z) * step(1.05, 1.12, y) * step(1.62, 1.5, y); muz = step(-.44, -.54, z) * step(1.0, 1.08, y) * step(1.36, 1.28, y); hands = step(.22, .10, length(np.stack([ax, y, z], 1) - k["HA"] - V(0, 0, -.06))); feet = step(.22, .12, y)
    if nm == "engel":
        cheek = np.exp(-((ax - .40) / .15) ** 2 - ((y - 1.22) / .20) ** 2 - ((z + .12) / .20) ** 2); L = .150 + .09 * step(.6, 1.0, y) * step(1.18, 1.0, y) + .11 * cheek + .10 * step(1.62, 1.78, y) * step(.2, .05, ax) + .05 * step(.3, .42, z); L *= (1 - .88 * muz) * (1 - .55 * face) * (1 - .45 * hands) * (1 - .5 * feet); light = clamp(.35 + .5 * step(.3, -.4, n[:, 1]) + face * .4); stripe = .5 * cheek + .4 * step(1.66, 1.84, y); inear = 0 * x
    else:
        cheek = np.exp(-((ax - .34) / .10) ** 2 - ((y - 1.16) / .14) ** 2 - ((z + .10) / .15) ** 2); top = step(1.50, 1.62, y) * step(.26, .10, ax); ruff = np.exp(-((y - .98) / .13) ** 2) * step(.1, -.1, np.abs(z) - .3); L = .052 + .096 * top + .10 * ruff + .08 * cheek + .10 * step(.80, .94, z); earz = step(.42, .50, ax) * step(1.25, 1.32, y); inear = earz * step(-.1, -.5, n[:, 2]) * np.exp(-((y-1.42-.51*(ax-.36))/.071)**2-((ax-.572)/.172)**2); L *= (1 - .92 * muz) * (1 - .65 * face) * (1 - .8 * hands) * (1 - .6 * feet) * (1 - .8 * earz); light = clamp(face * .30 + step(-.05, -.3, z) * step(.92, .8, y) * step(.2, .1, ax) * .4 + hands * .2); stripe = clamp(top + ruff * .6)
    L *= 1 - .985 * np.exp(-(ed / (R * 1.42)) ** 12); inm = step(.048, .022, np.abs(y - k["MY"] - grin(nm,x))) * step(k["FZ"] + .34, k["FZ"] + .24, z) * step(-.002, -.022, solid(nm, v)) * step(.20, .16, ax); L *= 1 - inm; L *= step(.012, .045, np.where((z < -.38) & (ax < .2), np.abs(y - k["MY"] - grin(nm,x)), 1))
    # Härchen über den weichen Wangen bleiben kurz, damit die Mimik lesbar ist.
    L *= (1-.45*face)*(1-.24*step(1.0,1.13,y))
    comb = np.stack([np.sign(x) * (.25 + cheek * .9), -1 + .8 * step(1.55, 1.75, y) * 2, .30 + 0 * x], 1); comb -= n * (comb * n).sum(1)[:, None]; comb /= np.linalg.norm(comb, axis=1)[:, None] + 1e-6; bi, bw = weights(nm, v, J)
    D.update(vertex=v, normal=n, color=np.stack([ao, light, stripe, 0 * x], 1), index=tris(q).reshape(-1, 1), custom0=np.concatenate([v, L[:, None]], 1), tangent=np.concatenate([comb, np.ones((len(v), 1))], 1), custom1=np.stack([inm, np.full_like(x,-1 if nm=="engel" else -2), inear, cheek * .6], 1), custom2=np.concatenate([comb, np.exp(-(ed / (R * 1.36)) ** 10)[:, None]], 1), bones=bi, weights=bw)
    for i, a in enumerate(shapes(nm, v).values()): D[f"blend{i + 1}"] = a.astype(np.float32)
    one = lambda b: dict(bones=np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32), weights=np.tile(V(1, 0, 0, 0), (len(b), 1))); idx = names.index
    def put(s, v, n, q, b, **o): D.update({f"s{s}_{a}": c for a, c in dict(vertex=v, normal=n, index=tris(q).reshape(-1, 1), custom0=np.concatenate([v, 0 * v[:, :1]], 1), **one(b), **o).items()})
    v, n, q = M["horn"]; r = v[:, 0] > 0; b = np.where(v[:, 1] > 1.2, idx("head"), np.where(v[:, 2] > .6, idx("tail3"), np.where(v[:, 1] > .25, np.where(r, idx("arm_r3"), idx("arm_l3")), np.where(r, idx("leg_r"), idx("leg_l"))))); t = step(1.75, 2.08, v[:, 1]) + (v[:, 1] < 1.2) * .6; put(1, v, n, q, b, color=np.stack([1 + 0 * t, t, 0 * t, 0 * t], 1)); D["s1_custom0"][:, 1] += 1.1
    a, c = M["nose"], M["tongue"]; m = np.arange(len(a[0]) + len(c[0])) < len(a[0]); put(2, np.concatenate([a[0], c[0]]), np.concatenate([a[1], c[1]]), np.concatenate([a[2], c[2] + len(a[0])]), np.where(m, idx("head"), idx("jaw")), color=np.stack([1.0 + 0 * m, m * 1.0, 0 * m, 0 * m], 1))
    u, w = np.meshgrid(np.linspace(0, 2 * np.pi, 33), np.linspace(0, np.pi, 17)); sp = np.stack([np.sin(w) * np.cos(u), np.sin(w) * np.sin(u), -np.cos(w)], -1).reshape(-1, 3).astype(np.float32); g = np.array([[r * 33 + i, r * 33 + i + 1, (r + 1) * 33 + i + 1, (r + 1) * 33 + i] for r in range(16) for i in range(32)]); E = k["EYE"]; H = len(sp)
    put(3, np.concatenate([sp * R + E, sp * R + E * V(-1, 1, 1)]), np.concatenate([sp, sp]), np.concatenate([g, g + H]), np.repeat([idx("eye_r"), idx("eye_l")], H), uv=np.concatenate([sp[:, :2]] * 2)); D["s3_custom0"] = np.concatenate([np.concatenate([sp, sp]), np.repeat([[1.0], [-1.0]], H, 0)], 1)
    v, n, q = M["teeth"]; put(4, v, n, q, np.full(len(v), idx("head")), color=np.ones((len(v), 4)))
    v, n, c, q, w, r = wings(nm); put(5, v, n, q, 0 * r, color=c); a = np.where(r, idx("wing_r1"), idx("wing_l1")); D["s5_bones"] = np.stack([a, a + 1, 0 * a, 0 * a], 1).astype(np.int32); D["s5_weights"] = np.stack([1 - w, w, 0 * w, 0 * w], 1)
    D["joint_pos"] = np.array([j[2] for j in J], np.float32); D["joint_parent"] = np.array([[idx(j[1]) if j[1] else -1] for j in J]); D = {a: (c.astype(np.float32) if np.asarray(c).dtype.kind in "fb" else c) for a, c in D.items()}
    os.makedirs(OUT, exist_ok=True); save(f"{OUT}/{nm}.omgm", **D); open(f"{OUT}/{nm}.names", "w", newline="\n").write("\n".join(names)); print(nm, {a: len(b[0]) for a, b in M.items()}, len(D["s5_vertex"]))


def main():
    from concurrent.futures import ProcessPoolExecutor
    t0 = time.time(); jobs = []; h = .0185 if "grob" not in sys.argv else .03
    for nm in K:
        k = K[nm]; m = k["MY"]; jobs += [(nm, "furry", (-.95, -.06, -.80), (.95, 1.98, 1.12 if nm == "kobold" else .72), h), (nm, "horn", (-.70, -.06, -.75), (.70, 2.14, 1.10), .013), (nm, "nose", (-.09, 1.15, -.72), (.09, 1.35, -.54), .008), (nm, "tongue", (-.13, m - .04, -.70), (.13, m + .02, -.28), .008), (nm, "teeth", (-.13, m - .08, -.68), (.13, m + .04, -.48), .006)]
    M = {}
    with ProcessPoolExecutor(8) as ex:
        for (nm, part), v, n, q in ex.map(build, jobs): M.setdefault(nm, {})[part] = (v, n, q)
    for nm in K: finish(nm, M[nm])
    print(f"{time.time() - t0:.0f} s")


if __name__ == "__main__": main()
