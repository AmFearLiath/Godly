"""Die Kreatur: Wolfsbär mit Mähne, Pranken, Hörnern und Leuchtzeichen.

Ein Netz mit Knochen, Mimikformen und Genformen (Blend Shapes). Größe etwa 3.4 m lang,
im Spiel über die Lebensphase skaliert. Blick nach -Z, Boden y = 0.
Flächen: s0 Fellkörper, s1 Horn und Krallen, s2 Maul innen und Nase, s3 Augen, s4 Zähne.
Farbkanäle s0: R Verdeckung, G heller Bauchton, B Fellmuster (Rückenstreif), A Zeichenfläche.
custom0: Ruhelage + Felllänge, custom1: Strichrichtung + Steifheit.
Über der kurzen Unterwolle (Schalen im Shader) liegen lange Strähnen als gebogene Bänder,
siehe `strands`; sie stehen in einer eigenen Datei `kreatur_fell`.
"""
import sys, os, time; sys.path.insert(0, os.path.dirname(__file__))
from sdf import *
OUT = os.path.join(os.path.dirname(__file__), "out")

# ---------------------------------------------------------------- Gelenke (rechte Seite x > 0)
HIP, CHEST, NECK, HEAD = V(0, 1.42, 1.02), V(0, 1.50, -.42), V(0, 1.86, -.98), V(0, 2.16, -1.38)
SH, EL, WR, PA = V(.52, 1.36, -.62), V(.60, .86, -.42), V(.59, .38, -.68), V(.59, .17, -.88)
HP, KN, HK, FO = V(.40, 1.28, 1.04), V(.52, .80, .80), V(.48, .44, 1.22), V(.48, .15, 1.00)
TAIL = [V(0, 1.60, 1.42), V(0, 1.72, 1.86), V(0, 1.62, 2.30), V(0, 1.36, 2.68)]
EYE = V(.236, 2.318, -1.815); ER = .106
MOUTH_Y = 2.005
def lip(z): return MOUTH_Y - .012 * step(-1.96, -2.10, z) * step(-2.30, -2.16, z) + .115 * step(-2.00, -1.70, z) ** 1.4     # Maulspalte, zum Winkel hin lächelnd


def head(P):
    Q = mirror(P); d = ell(Q, (0, 2.24, -1.52), (.40, .37, .44)); d = su(d, ell(Q, (.21, 2.12, -1.50), (.25, .25, .30)), .14)            # Schädel, Wangen
    d = su(d, ell(Q, (.27, 2.13, -1.60), (.17, .17, .20)), .12); d = su(d, ell(P, (0, 2.450, -1.56), (.31, .21, .27)), .14)                                                                             # Stirn
    d = su(d, cone(P, (0, 2.165, -1.72), (0, 2.110, -2.17), .295, .200), .15); d = su(d, box(P, (0, 2.165, -2.10), (.135, .105, .19), .09), .08)     # Schnauze
    d = su(d, ell(Q, (.112, 2.065, -2.10), (.122, .095, .185)), .05)                                                                       # Lefzen
    d = su(d, cone(Q, (.110, 2.462, -1.905), (.330, 2.505, -1.745), .050, .056), .07)                                                        # Brauenwulst
    # Augenhöhle, darüber Lider als dünne Schale um den Augapfel mit mandelförmiger Öffnung
    d = ss(d, ball(Q, EYE + V(.01, 0, -.02), ER + .012), .025); lid = np.maximum(ball(Q, EYE, ER + .021), -ball(Q, EYE, ER + .002)); q = Q - EYE; tilt = q[..., 1] - q[..., 0] * .24; arc = np.sqrt(clamp(1 - (q[..., 0] / .114) ** 2))
    gap = np.maximum(np.maximum(tilt - .064 * arc - .003, -tilt - .058 * arc), q[..., 2] + .02); d = su(d, ss(lid, gap, .012), .030)
    return d


def jaw(P, drop=0.0):
    q = P
    d = cone(q, (0, 1.985, -1.60), (0, 1.955, -2.08), .215, .135); return su(d, ell(q, (0, 1.930, -2.05), (.125, .080, .13)), .06)


def ear(P):
    Q = mirror(P); M = rot("z", -32) @ rot("x", 10); q = (Q - V(.350, 2.52, -1.34)) @ M; h = q[..., 1] + .06; w = np.maximum(.185 * clamp(1 - np.maximum(h, 0) / .46) ** .62 * step(-.10, .02, h), 1e-3)
    d = np.maximum(length(np.stack([q[..., 0] / w, q[..., 2] / .062], -1)) - 1, -9) * .055; d = np.maximum(d, h - .44); d = np.maximum(d, -.12 - h); cup = ell(np.stack([q[..., 0], q[..., 1], q[..., 2]], -1), (0, .09, -.075), (.112, .27, .068)); return ss(d, cup, .025)


def limb_front(Q):
    d = cone(Q, SH + V(-.06, .10, .04), EL, .42, .285); d = su(d, cone(Q, EL, WR, .270, .215), .12); d = su(d, cone(Q, WR, PA + V(0, .03, .04), .218, .225), .10); return d


TOES = ((-.150, -.130), (-.052, -.205), (.052, -.205), (.150, -.130))
PAWS = ((PA, 1.42), (FO, 1.18))


def paw(Q, c, s=1.0):
    d = ell(Q, c + V(0, .012, .02), V(.200, .125, .230) * s)
    for x, z in TOES: d = su(d, ell(Q, c + V(x, -.012, z) * s, V(.064, .090, .130) * s), .030)
    return d


def limb_back(Q):
    d = ell(Q, (.34, 1.18, .98), (.32, .50, .47), rot("x", -18)); d = su(d, cone(Q, KN + V(-.03, .10, .02), KN, .31, .240), .16); d = su(d, cone(Q, KN, HK, .235, .155), .12); d = su(d, cone(Q, HK, FO + V(0, .04, .08), .158, .170), .09); return d


def torso(P):
    Q = mirror(P); d = ell(P, (0, 1.50, -.42), (.68, .70, .72)); d = su(d, ell(P, (0, 1.42, .32), (.58, .57, .80)), .30); d = su(d, ell(P, (0, 1.40, .96), (.53, .53, .54)), .26); d = su(d, ell(P, (0, 1.22, -.76), (.44, .46, .40)), .2)
    d = su(d, cone(P, (0, 1.68, -.62), (0, 2.12, -1.34), .62, .440), .24); d = su(d, ell(Q, (.30, 1.78, -.50), (.30, .34, .42)), .18)     # Hals, Schulterblatt
    d = su(d, tube(P, TAIL, (.15, .200, .22, .10)), .12); return d


def furry(P):
    Q = mirror(P); d = torso(P); d = su(d, limb_front(Q), .16); d = su(d, limb_back(Q), .14); d = su(d, paw(Q, *PAWS[0]), .07); d = su(d, paw(Q, *PAWS[1]), .07); d = su(d, head(P), .16); j = jaw(P)
    # Maulspalte: Unterkiefer bleibt hinten verwachsen und ist vorn getrennt.
    d = su(d, j, .010 + 0 * .1); slit = box(P - np.stack([0 * P[..., 2], lip(P[..., 2]), 0 * P[..., 2]], -1), (0, .004, -2.12), (.27, .013, .40), .012); d = ss(d, slit, .016); d = su(d, ear(P), .06); return np.minimum(d + noise(P, 2.3) * .008, 9)


def furry_solid(P):
    """Kopf ohne Maulspalte, um deren Innenseite zu erkennen."""
    return su(head(P), jaw(P), .10)


def bow(p, n=5):
    """Weiche Kurve durch Stützpunkte (Catmull-Rom)."""
    p = np.array([p[0], *p, p[-1]], np.float32); o = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False): a, b, c, d = p[i - 1:i + 3]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [*o, p[-2]]


def horns(P):
    Q = mirror(P); pts = bow([(.150, 2.54, -1.50), (.215, 2.70, -1.38), (.330, 2.82, -1.26), (.455, 2.92, -1.24), (.530, 3.06, -1.34), (.520, 3.20, -1.48)]); d = tube(Q, pts, np.interp(np.linspace(0, 1, len(pts)), (0, .35, .7, 1), (.092, .074, .044, .007))); a = Q[..., 1] * 34 + Q[..., 0] * 40; d = d + .0060 * np.sin(a) * step(3.10, 2.75, Q[..., 1])
    pts = bow([(.10, 2.60, -1.62), (.125, 2.70, -1.60), (.160, 2.79, -1.61), (.175, 2.87, -1.66)]); d = np.minimum(d, tube(Q, pts, np.interp(np.linspace(0, 1, len(pts)), (0, .5, 1), (.040, .028, .005))))
    for c, s in PAWS:
        for x, z in TOES:
            o = c + V(x, -.015, z) * s; d = np.minimum(d, tube(Q, [o + V(0, .035, -.085) * s, o + V(0, .028, -.165) * s, o + V(0, -.020, -.225) * s, o + V(0, -.085, -.245) * s], (.036 * s, .034 * s, .023 * s, .004)))
    return d


def nose(P):
    P = P - V(0, .024, .040); P = (P - V(0, 2.18, -2.34)) / 1.22 + V(0, 2.18, -2.34); Q = mirror(P); d = su(ell(P, (0, 2.205, -2.345), (.098, .066, .062)), ell(P, (0, 2.150, -2.335), (.050, .060, .045)), .04); d = ss(d, ell(Q, (.046, 2.190, -2.402), (.021, .017, .030)), .012); d = ss(d, box(P, (0, 2.13, -2.40), (.004, .05, .03), .003), .010); return d * 1.22


def tongue(P): return np.minimum(ell(P, (0, 1.998, -1.97), (.098, .018, .27)), box(P, (0, 1.996, -1.80), (.135, .022, .12), .02))


def teeth_up(P):
    Q = mirror(P); d = np.full(P.shape[:-1], 9., np.float32)
    for x, z, l, r in ((.122, -2.150, .080, .022), (.052, -2.200, .030, .014), (.018, -2.210, .028, .013), (.130, -2.06, .026, .015), (.128, -1.98, .024, .015)): d = np.minimum(d, cone(Q, (x, 2.030 + lip(z) - MOUTH_Y, z), (x, 2.030 + lip(z) - MOUTH_Y - l, z - .008), r, .004))
    return d


def teeth_low(P):
    Q = mirror(P); d = np.full(P.shape[:-1], 9., np.float32)
    for x, z, l, r in ((.088, -2.165, .060, .018), (.035, -2.185, .026, .012), (.110, -2.03, .024, .014)): d = np.minimum(d, cone(Q, (x, 1.975 + lip(z) - MOUTH_Y, z), (x, 1.975 + lip(z) - MOUTH_Y + l, z), r, .004))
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
    hd = step(-1.02, -1.36, z) * step(1.55, 1.85, y); jw = step(.01, -.01, y - lip(z)) * step(-1.58, -1.78, z) * step(1.6, 1.75, y)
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
    S["blink"] = -up * (lid_u * .105)[:, None] + up * (lid_l * .048)[:, None] - fwd * (lid_u * .030)[:, None]
    out = np.stack([sx, O[:, 0], O[:, 0]], 1); brow_in, brow_out = g((.12, 2.45, -1.90), (.085, .07, .12)), g((.31, 2.50, -1.77), (.085, .07, .12)); corner = g((.17, 2.07, -1.80), (.10, .09, .15))
    S["smile"] = (up * .070 + out * .055 + fwd * .03) * corner[:, None] + (up * .035 + out * .030) * g((.30, 2.18, -1.68), (.12, .10, .14))[:, None] + up * (lid_l * .024 + brow_out * .020)[:, None]
    S["sad"] = up * (brow_in * .062)[:, None] - up * (brow_out * .040)[:, None] - up * (corner * .075)[:, None] - up * (lid_u * .018)[:, None]
    S["angry"] = -up * (brow_in * .072)[:, None] + up * (brow_out * .030)[:, None] - out * (brow_in * .020)[:, None] + up * (g((.085, 2.12, -2.20), (.09, .05, .12)) * .034)[:, None] - up * (lid_u * .020)[:, None]
    S["snout"] = -fwd * (step(-1.80, -2.35, z) * hd * .24)[:, None]                                                                         # lange Schnauze
    t = step(-1.72, -2.1, z) * hd; S["broad"] = np.stack([x * t * .32 + sx * g((.24, 2.1, -1.5), (.2, .25, .3)) * .07, O[:, 0], O[:, 0]], 1)                 # breite Schnauze und Backen
    b = step(-1.3, -.7, z) * step(1.75, 1.35, z) * step(.55, .95, y); S["heavy"] = np.stack([x * b * .24, -(1.5 - y) * b * .14 * step(1.6, 1.2, y), O[:, 0]], 1)     # massiger Rumpf
    e = step(2.56, 2.80, y) * step(-1.62, -1.5, z) * step(.14, .22, ax) * hd; S["ears"] = np.stack([sx * e * .05, e * (y - 2.56) * .34, O[:, 0]], 1)
    figure(v, S, hd); return S


def figure(v, S, hd):
    """Drei unabhängige Formregler. Auflagen der Pfoten, Augen und Gebiss bleiben fest."""
    x,y,z = v.T
    ax,sx = np.abs(x),np.sign(x)
    xyz = lambda a,b,c: np.stack([a,b,c],1)
    g = lambda c,r: np.exp(-(((xyz(ax,y,z)-V(*c))/V(*r))**2).sum(1))
    w = lambda t,center,r: np.exp(-((t-center)/r)**2)
    trunk = step(-1.37,-.66,z)*step(1.63,1.15,z)*step(.42,.91,y)*(1-hd)
    waist = trunk*w(z,.32,.72)
    chin = g((.09,1.875,-1.55),(.24,.17,.22))
    cheek = g((.36,2.1,-1.58),(.155,.166,.28))
    neck = g((.39,1.89,-1.044),(.29,.32,.4))*step(.02,.24,ax)
    # Radiale Ausdehnung um die Knochenachse. Zum Gelenk hin auslaufen lassen,
    # damit zwei aneinandergrenzende Muskeln nicht den Ellenbogen aufblasen.
    def limb(a,b,r):
        delta = xyz(ax,y,z)-a
        t = clamp((delta*(b-a)).sum(1)/np.dot(b-a,b-a))
        axis = delta-(b-a)*t[:,None]
        axis[:,0] *= sx
        mask = np.exp(-(length(axis)/r)**6)*step(.29,.54,y)*step(.05,.29,ax)*step(1.95,1.51,y)
        return axis*mask[:,None],t
    arm,ta = limb(SH,EL,.51)
    fore,tf = limb(EL,WR,.39)
    thigh,tt = limb(HP,KN,.53)
    shin,ts = limb(KN,HK,.39)
    # Das meiste Gewicht sitzt zwischen den Beinen, nicht auf den Schulterblättern.
    barrel = w(z,.31,.825)*step(-1.05,-.51,z)*step(1.57,1.2,z)
    swell = barrel*w(y,1.255,.605)*step(.35,.91,y)
    apron = barrel*step(.48,.83,y)*step(1.44,.81,y)*step(.82,.31,ax)
    flank = g((.53,1.25,.78),(.24,.49,.5))
    jowl = g((.21,1.965,-1.41),(.2,.144,.259))
    S["fat"] = xyz(x*(.89*swell+.145*trunk)+sx*(.168*cheek+.142*neck+.078*jowl+.097*flank),
        -.547*apron+.10*waist*step(1.52,2.,y)-.14*chin-.071*jowl-.062*flank,
        (z-.31)*.118*swell-.042*cheek-.051*chin)
    S["fat"] += arm*.164+thigh*.331+(fore+shin)*.142
    # Eingezogener Bauch und vier gebogene Rippenbögen mit weichen Zwischenräumen.
    ribs = w(y,1.522,.32)*w(z,-.016,.356)*step(.24,.50,ax)*trunk
    ridge = np.cos((z-.16*(y-1.42)+.183*(y-1.42)**2)*32.)
    hip = g((.342,1.792,.978),(.142,.179,.20))
    blade = g((.33,1.948,-.56),(.15,.16,.28))
    hollow = g((.345,2.125,-1.526),(.155,.139,.21))
    S["thin"] = xyz(-x*(.337*trunk+.263*waist)+sx*(.045*ribs*ridge+.119*hip+.092*blade-.096*hollow-.061*neck),
        .356*waist*step(1.55,.855,y)*step(.68,.27,ax)+.099*hip+.094*blade-.038*cheek,
        .03*hollow+.035*waist)
    S["thin"] -= (arm+thigh)*.271+(fore+shin)*.223
    # V-förmiger Rücken, geteilte Brust, kräftiger Trapezmuskel und Schenkel.
    pec = g((.309,1.345,-.941),(.236,.279,.263))
    delt = g((.708,1.558,-.566),(.289,.305,.32))
    trap = g((.205,2.114,-.64),(.33,.216,.44))
    haunch = g((.467,1.353,1.169),(.23,.395,.403))
    S["brawn"] = xyz(sx*(.258*delt+.224*neck+.07*haunch+.05*pec)-x*.161*waist,
        .235*trap+.055*delt+.055*haunch+.102*waist*step(1.38,.85,y),
        -.156*pec-.046*trap+.088*haunch)
    for seg,t,mid,r,volume in [(arm,ta,.41,.32,.746),(fore,tf,.35,.29,.534),
                                (thigh,tt,.39,.33,.51),(shin,ts,.37,.31,.25)]:
        S["brawn"] += seg*(.061+volume*w(t,mid,r))[:,None]


def strands(v, n, comb, q, T, col, bi, bw, S, dense, cover=5.4):
    """Lange Fellsträhnen: gebogene, spitz zulaufende Bänder, die aus der Haut wachsen, sich in
    Strichrichtung legen und zur Spitze hin hängen. Reihenfolge zufällig, damit jede Teilmenge
    (Detailstufen) gleichmäßig über den Körper verteilt bleibt.

    uv: Spalte der Strähnentextur und Weg entlang; custom0: Ruhelage + Weg; custom1: Zufall, Länge, Steifheit, Breite."""
    r = np.random.default_rng(11); a = v[q]; area = .5 * np.linalg.norm(np.cross(a[:, 2] - a[:, 0], a[:, 3] - a[:, 1]), axis=1); own = np.zeros(len(v)); np.add.at(own, q.ravel(), np.repeat(area / 4, 4))
    wide = lambda l: .020 + .155 * l; want = np.where(T > .05, own * cover * dense / np.maximum(wide(T) * T, 1e-4), 0); k = np.repeat(np.arange(len(v)), np.floor(want + r.random(len(v))).astype(int)); r.shuffle(k); m = len(k)
    l = T[k] * r.uniform(.72, 1.28, m); w = wide(l) * r.uniform(.75, 1.25, m); N, C = n[k], comb[k].copy(); side = np.cross(C, N); C += side * r.normal(0, .26, m)[:, None]; C /= np.linalg.norm(C, axis=1)[:, None]; side = np.cross(C, N); roll = r.normal(0, .42, m)[:, None]; side = side * np.cos(roll) + N * np.sin(roll)
    lift = r.uniform(.42, .80, m) * (1 - .25 * clamp(-N[:, 1])); ROWS = 5; t = np.linspace(0, 1, ROWS)[None, :, None]; root = v[k] + r.normal(0, .010, (m, 3)).astype(np.float32); L3 = l[:, None, None]
    line = root[:, None] - N[:, None] * .012 + L3 * (N[:, None] * (lift[:, None, None] * t - .42 * lift[:, None, None] * t * t) + C[:, None] * (.38 * t + .55 * t * t) + V(0, -1, 0) * .20 * t * t * t); T3 = np.gradient(line, axis=1); T3 /= np.linalg.norm(T3, axis=2)[..., None] + 1e-9
    half = (w[:, None, None] * .5) * (1 - .35 * t); P = np.stack([line - side[:, None] * half, line + side[:, None] * half], 2); up = np.cross(side[:, None], T3); up *= np.sign((up * N[:, None]).sum(2))[..., None] + (np.abs((up * N[:, None]).sum(2))[..., None] < 1e-6); nn = up * .55 + N[:, None] * .75
    NN = np.stack([nn - side[:, None] * .55, nn + side[:, None] * .55], 2); NN /= np.linalg.norm(NN, axis=3)[..., None]; cols = np.array([(.008, .157), (.174, .322), (.338, .489), (.516, .628), (.674, .824)]); u = cols[r.choice(5, m, p=[.10, .30, .24, .06, .30])]; flip = r.random(m) < .5; u[flip] = u[flip][:, ::-1]
    e = lambda x: np.repeat(np.repeat(x[:, None], ROWS, 1)[:, :, None], 2, 2).reshape(m * ROWS * 2, -1); tt = np.broadcast_to(t[..., None], (m, ROWS, 2, 1)); UV = np.concatenate([np.stack([u, u], 1)[:, :1].reshape(m, 1, 2, 1).repeat(ROWS, 1), .02 + .96 * tt], -1); b = np.arange(m)[:, None, None] * ROWS * 2 + np.arange(ROWS - 1)[None, :, None] * 2
    I = np.concatenate([b + V(0, 2, 1).astype(int), b + V(1, 2, 3).astype(int)], 2).reshape(-1); f = lambda x: x.reshape(m * ROWS * 2, -1).astype(np.float32)
    rnd = r.random(m); F = dict(vertex=f(P), normal=f(NN), tangent=np.concatenate([f(np.broadcast_to(T3[:, :, None], P.shape)), np.ones((m * ROWS * 2, 1), np.float32)], 1), uv=f(UV), color=e(col[k]).astype(np.float32), custom0=np.concatenate([f(np.broadcast_to((root[:, None] * .3 + line * .7)[:, :, None], P.shape)), f(tt)], 1).astype(np.float32), custom1=np.stack([e(rnd)[:, 0], e(l)[:, 0], e(T[k])[:, 0], e(w)[:, 0]], 1).astype(np.float32), index=I.reshape(-1, 1), bones=e(bi[k]).astype(np.int32), weights=e(bw[k]).astype(np.float32))
    for i, s in enumerate(S): F[f"blend{i + 1}"] = e(S[s][k]).astype(np.float32)
    # Detailstufen: ab dieser Kantenlänge (Meter im Modell) bleibt nur der erste Teil der Strähnen
    per = (ROWS - 1) * 6
    for i, (err, part) in enumerate(((.014, .55), (.035, .25), (.080, .10))): F[f"lod{i + 1}"] = I[:int(m * part) * per].reshape(-1, 1); F[f"meta_lod{i + 1}"] = np.array([[err]], np.float32)
    print("Strähnen:", m); return F


def main():
    from concurrent.futures import ProcessPoolExecutor
    t0 = time.time(); H = .034 if "grob" not in sys.argv else .05; hf = .0165
    jobs = [("furry", (-1.22, -.06, -2.52), (1.22, 3.16, 3.02), H, ([(-.40, .40, .019)], [(1.88, 2.62, hf)], [(-2.45, -1.68, hf)])), ("horns", (-.95, -.06, -1.75), (.95, 3.30, 1.1), .017, ([], [], [])), ("nose", (-.16, 2.02, -2.46), (.16, 2.32, -2.14), .010, ([], [], [])), ("tongue", (-.2, 1.95, -2.30), (.2, 2.06, -1.6), .012, ([], [], [])), *[(f"teeth_{k}", (-.2, 1.92, -2.32), (.2, 2.08, -1.84), .008, ([], [], [])) for k in ("up", "low")]]
    with ProcessPoolExecutor(6) as ex: M = {r[0]: r[1:] for r in ex.map(build, jobs)}
    J = bones(); names = [j[0] for j in J]; D = {}
    v, n, q = M["furry"]; q = q[(v[q][:, :, 1] > -.05).all(1)]; x, y, z = v.T; ax = np.abs(x); ao = occlusion(furry, v, n, .35) * .6 + occlusion(furry, v, n, .08) * .4
    head_m = step(-1.25, -1.55, z) * step(1.7, 1.95, y); snout = step(-1.80, -2.08, z) * step(1.7, 1.9, y); inear = clamp((-n[:, 2] - .35) * 2.2) * step(2.56, 2.66, y) * step(-1.62, -1.5, z) * step(.24, .30, ax)
    eye_d = np.minimum(length(v - EYE), length(v - EYE * V(-1, 1, 1))); mane = np.exp(-(((z + 1.02) / .46) ** 2)) * step(1.25, 1.75, y); belly = step(.15, -.55, n[:, 1]) * step(.85, 1.1, y); paws = step(.46, .22, y)
    G = lambda c, r: np.exp(-(((np.stack([ax, y, z], 1) - V(*c)) / V(*r)) ** 2).sum(1)); cheek = G((.42, 2.10, -1.42), (.15, .24, .20)); crown = step(2.44, 2.60, y) * step(-1.80, -1.55, z) * step(.24, .12, ax); eyes = np.exp(-(eye_d / .155) ** 8); mouth = step(.02, .06, np.where(z < -1.72, np.abs(y - lip(z) - .004) + step(-2.30, -2.38, z), 1))
    inmouth = step(.034, .020, np.abs(y - lip(z) - .004)) * step(-2.30, -2.22, z) * step(-1.66, -1.76, z) * step(-.02, -.05, furry_solid(v)); pad = step(.075, .045, y) * step(-.55, -.8, n[:, 1]); bare = (1 - inmouth) * (1 - pad); chest = step(-.55, -.95, z) * step(2.0, 1.5, y) * step(.75, 1.0, y); legs = step(1.15, .75, y) * (1 - belly)
    # Länge der langen Strähnen: Mähne, Backen, Brust, Schweif; keine an Schnauze und um die Augen
    lobe = step(2.56, 2.70, y) * step(.26, .36, ax) * step(-1.62, -1.5, z)
    T = .235 + .33 * mane + .13 * chest + .10 * belly + .20 * step(1.7, 2.3, z) + .34 * crown - .075 * legs; T = np.maximum(T * (1 - head_m * step(-1.45, -1.72, z) * (1 - crown) * .72), .30 * cheek); T = np.where(T > .06, np.maximum(T, .15), T); T *= (1 - lobe * .62) * (1 - paws * .42) * (1 - inear * .8) * bare * (1 - np.exp(-(eye_d / .20) ** 6)) * (1 - step(-1.78, -1.95, z) * head_m)
    # Kurze Unterwolle als Schalen: dicht am Körper, an der Schnauze samtig
    L = np.clip(.045 + T * .30, 0, .115) * (1 - snout * .62) * (1 - .985 * eyes) * (1 - inear * .5) * mouth * bare * (1 - np.exp(-((ax / .125) ** 4 + ((y - 2.205) / .095) ** 4 + ((z + 2.30) / .13) ** 4)))
    light = clamp(belly * .75 + snout * 1.0 * step(2.36, 2.20, y) + cheek * 1.05 + step(.55, .20, y) * .60 + .75 * G((.12, 2.45, -1.90), (.09, .055, .12)) + .55 * np.exp(-(eye_d / .19) ** 2) * step(2.36, 2.26, y) + step(2.2, 2.6, z) * .7 + chest * .62 + inear * .6 + .35 * step(1.0, .6, y)); stripe = clamp(lobe * (1 - inear) * .9 + step(.34, .06, ax) * step(1.55, 1.9, y) * step(-1.7, -1.2, z) + step(2.44, 2.58, y) * step(-1.90, -1.70, z) * step(.34, .16, ax) * .9 + mane * .45 + .55 * G((.26, 2.40, -1.72), (.13, .07, .14)) + .5 * step(.10, .0, ax) * step(2.24, 2.34, y) * step(-1.7, -1.9, z))
    # Zeichenflächen: Stirn, Schulter, Oberarm, Flanke
    sig = np.maximum(step(.30, .20, ax) * step(2.34, 2.42, y) * step(-1.98, -1.85, z) * step(-1.05, -1.25, z), step(.30, .42, ax) * step(-1.25, -1.1, z) * step(1.25, 1.0, z) * step(.55, .75, y) * step(2.25, 2.05, y) * step(.45, .80, np.abs(n[:, 0])))
    # Strichrichtung: nach hinten und unten, Backen nach außen, Schopf nach hinten oben, Brust herab
    comb = V(0, -.42, 1.0) + np.stack([np.sign(x) * .15, -.55 * clamp(1 - np.abs(n[:, 1])), 0 * x], 1); comb[:, 1] -= 1.1 * step(1.25, .7, y); comb[:, 2] *= 1 - .75 * step(1.25, .7, y); comb += cheek[:, None] * np.stack([np.sign(x) * 1.1, -.8 + 0 * x, .9 + 0 * x], 1) + (crown + .8 * step(2.40, 2.6, y) * step(-1.75, -1.4, z))[:, None] * V(0, .75, .5) + chest[:, None] * V(0, -1.3, -.55) + lobe[:, None] * np.stack([np.sign(x) * 1.6, 2.6 + 0 * x, -.3 + 0 * x], 1) + (paws * step(.2, -.3, n[:, 2] * -1 + .4))[:, None] * V(0, -.4, -.5)
    comb -= n * (comb * n).sum(1)[:, None]; comb /= np.linalg.norm(comb, axis=1)[:, None] + 1e-6
    bi, bw = weights(v, J); D.update(vertex=v, normal=n, color=np.stack([ao, light, stripe, sig], 1), index=tris(q).reshape(-1, 1), custom0=np.concatenate([v, L[:, None]], 1), tangent=np.concatenate([comb, np.ones((len(v), 1))], 1), custom1=np.stack([inmouth, pad, inear, mane], 1), custom2=np.concatenate([comb, np.exp(-(eye_d / .142) ** 10)[:, None]], 1), bones=bi, weights=bw)
    S = shapes(v); keys = list(S)
    for i, k in enumerate(keys): D[f"blend{i + 1}"] = S[k].astype(np.float32)
    F = strands(v, n, comb, q, T, np.stack([ao, light, stripe, sig * (1 - .85 * head_m)], 1), bi, bw, S, 1 + .9 * chest + .7 * cheek + .5 * head_m - .15 * legs)
    rigid = lambda m, bone: (np.tile(np.array([[names.index(bone), 0, 0, 0]], np.int32), (m, 1)), np.tile(V(1, 0, 0, 0), (m, 1)))
    # Horn und Krallen: Krallen folgen Pfoten, Hörner dem Kopf
    v, n, q = M["horns"]; D.update({"s1_vertex": v, "s1_normal": n, "s1_index": tris(q).reshape(-1, 1), "s1_custom0": np.concatenate([v, (v[:, 1:2] > 1)], 1)}); b = np.where(v[:, 1] > 1, names.index("head"), np.where(v[:, 2] < 0, np.where(v[:, 0] > 0, names.index("leg_r3"), names.index("leg_l3")), np.where(v[:, 0] > 0, names.index("hind_r3"), names.index("hind_l3")))); tip = step(2.6, 3.2, v[:, 1]) + (v[:, 1] < 1) * .92; D["s1_color"] = np.stack([occlusion(horns, v, n, .05), tip, 0 * tip, 0 * tip], 1); D["s1_bones"] = np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32); D["s1_weights"] = np.tile(V(1, 0, 0, 0), (len(v), 1))
    # Nase am Kopf, Zunge am Unterkiefer in einer Fläche
    a, c = M["nose"], M["tongue"]; v = np.concatenate([a[0], c[0]]); n = np.concatenate([a[1], c[1]]); q = np.concatenate([a[2], c[2] + len(a[0])]); isn = np.arange(len(v)) < len(a[0]); D.update({"s2_vertex": v, "s2_normal": n, "s2_index": tris(q).reshape(-1, 1), "s2_color": np.stack([np.ones(len(v)), isn * 1.0, 0 * isn, 0 * isn], 1), "s2_custom0": np.concatenate([v, 0 * v[:, :1]], 1)}); b = np.where(isn, names.index("head"), names.index("jaw")); D["s2_bones"] = np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32); D["s2_weights"] = np.tile(V(1, 0, 0, 0), (len(v), 1))
    # Augen: Kugeln mit Mittelachse nach vorn außen; Iris entsteht im Shader aus uv
    u, w = np.meshgrid(np.linspace(0, 2 * np.pi, 33), np.linspace(0, np.pi, 17)); sp = np.stack([np.sin(w) * np.cos(u), np.sin(w) * np.sin(u), -np.cos(w)], -1).reshape(-1, 3).astype(np.float32); g = np.array([[r * 33 + k, r * 33 + k + 1, (r + 1) * 33 + k + 1, (r + 1) * 33 + k] for r in range(16) for k in range(32)]); vs, ns, qs, bs = [], [], [], []
    for i, (s, sx) in enumerate((("r", 1), ("l", -1))): vs.append(sp * ER + EYE * V(sx, 1, 1)); ns.append(sp); qs.append(g + i * len(sp)); bs.append(np.full(len(sp), names.index(f"eye_{s}")))
    v = np.concatenate(vs); b = np.concatenate(bs); D.update({"s3_vertex": v, "s3_normal": np.concatenate(ns), "s3_index": tris(np.concatenate(qs)).reshape(-1, 1), "s3_uv": np.concatenate([sp[:, :2]] * 2), "s3_custom0": np.concatenate([np.concatenate([sp] * 2), np.repeat([[1.0], [-1.0]], len(sp), 0)], 1), "s3_bones": np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32), "s3_weights": np.tile(V(1, 0, 0, 0), (len(v), 1))})
    a, c = M["teeth_up"], M["teeth_low"]; v = np.concatenate([a[0], c[0]]); q = np.concatenate([a[2], c[2] + len(a[0])]); b = np.where(np.arange(len(v)) < len(a[0]), names.index("head"), names.index("jaw"))
    D.update({"s4_vertex": v, "s4_normal": np.concatenate([a[1], c[1]]), "s4_index": tris(q).reshape(-1, 1), "s4_custom0": np.concatenate([v, 0 * v[:, :1]], 1), "s4_color": np.ones((len(v), 4), np.float32), "s4_bones": np.stack([b, 0 * b, 0 * b, 0 * b], 1).astype(np.int32), "s4_weights": np.tile(V(1, 0, 0, 0), (len(v), 1))})
    # Nase, Maul, Hörner, Augen und Zähne gehen bei Schnauzen- und Kopfform mit
    for pre in ("s1_", "s2_", "s3_", "s4_"):
        W = shapes(D[pre + "vertex"])
        for k in ("snout", "broad"): D[f"{pre}blend{keys.index(k) + 1}"] = (W[k] if pre in ("s2_", "s4_") else W[k] * 0).astype(np.float32)
    D["joint_pos"] = np.array([j[2] for j in J], np.float32); D["joint_parent"] = np.array([[names.index(j[1]) if j[1] else -1] for j in J])
    D = {k: (a.astype(np.float32) if a.dtype.kind in "fb" else a) for k, a in D.items()}
    os.makedirs(OUT, exist_ok=True); save(f"{OUT}/kreatur.omgm", **D); save(f"{OUT}/kreatur_fell.omgm", **F); [open(f"{OUT}/{f}.names", "w", newline="\n").write("\n".join(names)) for f in ("kreatur", "kreatur_fell")]; print("Formen:", keys); print({k: len(m[0]) for k, m in M.items()}, f"{time.time() - t0:.0f} s")


if __name__ == "__main__": main()
