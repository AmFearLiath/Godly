"""Göttliche Stätten, Werkstätten und Dorfschmuck: Altar, Monument, Orakel, Ofen, Hort, Banner und mehr.
Aufruf: blender -b -P art/staetten.py -- <Zielordner> [name …]. Eigene Modelle; vorn ist -Y."""
import bpy, math, random, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape
from inseln import DETAILS, keep_bounds
from werkstatt import well, stall, WORKSHOPS

ONLY = sys.argv[sys.argv.index("--") + 2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
T = lambda a: Matrix.Rotation(a, 3, "Z"); X = lambda a: Matrix.Rotation(a, 3, "X"); Y = lambda a: Matrix.Rotation(a, 3, "Y")
RED, BLUE, CREAM, GREEN, OCHRE = (.78, .20, .17), (.20, .42, .72), (1, .95, .82), (.34, .60, .30), (.95, .66, .25)
MADE = {}


def model(fn):
    MADE[fn.__name__] = fn
    return fn


def rng(n): return random.Random(n)
def light(r): g = r.uniform(.84, 1.0); return (g, g * .985, g * .95)
def around(n, r, z=0, off=0): return [Vector((math.cos((k + off) / n * math.tau) * r, math.sin((k + off) / n * math.tau) * r, z)) for k in range(n)]


def slabs(s, r, at, w, d, h, mat="cut", nx=3, ny=2, seed=0):
    """Pflaster oder Sockel aus einzelnen, leicht versetzten Quadern."""
    for i in range(nx):
        for j in range(ny):
            s.box((at[0] + ((i + .5) / nx - .5) * w, at[1] + ((j + .5) / ny - .5) * d, at[2] + h / 2 + r.uniform(-.012, .012)), (w / nx - .03, d / ny - .03, h), mat, T(r.uniform(-.02, .02)), .04, .025, shade=light(r), seed=seed + i * 7 + j)


def candle(s, at, h=.22):
    s.rod(at, Vector(at) + Vector((0, 0, h)), .045, "paper", "paper", 6); s.ball(Vector(at) + Vector((0, 0, h + .07)), .05, "ember", 6, 4, (1, 1, 1), 1.5)


def beast(s, at, k, mat="stone", shade=(1, 1, 1), turn=0.0):
    """Sitzendes Götterwesen: rund, gehörnt, mit offenen Armen. Zeichen der Kreatur, `k` Größe."""
    o = Vector(at); M = T(turn); P = lambda x, y, z: o + M @ Vector((x, y, z)) * k
    s.lathe(o, [(.0, 0), (.62 * k, .02 * k), (.74 * k, .3 * k), (.66 * k, .7 * k), (.46 * k, 1.02 * k), (.3 * k, 1.16 * k), (0, 1.2 * k)], mat, 14, shade)
    s.ball(P(0, -.06, 1.42), .44 * k, mat, 14, 9, shade, .92); s.ball(P(0, -.44, 1.32), .2 * k, mat, 10, 6, shade, .75)
    for m in (-1, 1):
        s.line([P(.24 * m, 0, 1.72), P(.42 * m, .02, 1.98), P(.40 * m, -.05, 2.22), P(.27 * m, -.1, 2.34)], .11 * k, "brass" if mat != "brass" else mat, 7, .02 * k)
        s.lathe(P(.44 * m, .04, 1.44), [(.0, -.1 * k), (.1 * k, 0), (.0, .2 * k)], mat, 7, shade)
        s.line([P(.5 * m, -.1, .92), P(.72 * m, -.3, .68), P(.55 * m, -.62, .66)], .17 * k, mat, 8, .13 * k); s.ball(P(.52 * m, -.66, .67), .16 * k, mat, 9, 6, shade)
        s.ball(P(.42 * m, -.52, .16), .26 * k, mat, 10, 6, shade, .7); s.ball(P(.17 * m, -.44, 1.52), .06 * k, "brass", 7, 5)


def sign(s, draw):
    """Wirtshausschild am Pfosten; `draw(s, y)` setzt das Zeichen auf die Tafel."""
    s.rod((0, 0, 0), (0, 0, 2.75), .085, "wood", "wood", 7, .07); s.rod((-.12, 0, 2.5), (1.25, 0, 2.5), .05, "wood", "wood", 6); s.rod((0, 0, 2.05), (.5, 0, 2.48), .035, "wood", sides=5)
    for x in (.35, 1.05): s.rod((x, 0, 2.48), (x, 0, 2.27), .014, "metal", sides=4)
    s.box((.7, 0, 1.86), (.98, .09, .82), "wood", bevel=.04, rough=.015, shade=(.9, .8, .68)); s.box((.7, 0, 2.3), (1.06, .12, .07), "wood", bevel=.02); s.box((.7, 0, 1.43), (1.06, .12, .07), "wood", bevel=.02)
    for y in (-.07, .07): draw(s, y)
    s.box((0, 0, .08), (.42, .42, .2), "cut", T(.2), .05, .03)


@model
def altar(s):
    r = rng(1); slabs(s, r, (0, 0, 0), 3.4, 2.4, .2, nx=4, ny=3)
    for x in (-.78, .78): s.box((x, 0, .58), (.46, .86, .78), "cut", bevel=.06, rough=.03, shade=light(r), seed=int(x * 9)); s.box((x, 0, .26), (.6, 1.0, .16), "cut", bevel=.04, rough=.02)
    s.box((0, 0, 1.07), (2.5, 1.25, .22), "marble", bevel=.05, rough=.02); s.cloth([[(-.42, -.64, 1.2), (.42, -.64, 1.2), (.42, .64, 1.2), (-.42, .64, 1.2)], [(-.42, -.655, .52), (.42, -.655, .52), (.42, -.655, 1.2), (-.42, -.655, 1.2)]], RED); s.spiral((0, -.69, .84), .25)
    s.lathe((0, 0, 1.2), [(.12, 0), (.1, .1), (.38, .26), (.42, .36), (.34, .34), (0, .26)], "brass", 14); s.ball((0, 0, 1.56), .24, "ember", 9, 6, (1, 1, 1), .8)
    for x, y, h in ((-1.05, .3, .3), (-.86, .42, .2), (1.02, .34, .26), (.9, -.38, .18), (-1.0, -.35, .16)): candle(s, (x, y, 1.18), h)
    for k, x in enumerate((-.62, .66)): s.ball((x, -.2, 1.3), .12, "cloth", 8, 5, ((.85, .22, .16), (.95, .7, .2))[k])


@model
def monument(s):
    r = rng(2); slabs(s, r, (0, 0, 0), 4.4, 4.4, .22, nx=4, ny=4); slabs(s, r, (0, 0, .22), 3.1, 3.1, .24, nx=3, ny=3, seed=30); s.box((0, 0, .8), (2.0, 2.0, .7), "cut", bevel=.08, rough=.03, seed=4)
    z, w = 1.15, 1.42
    for k in range(6): h = 1.02 - k * .06; s.box((r.uniform(-.015, .015), 0, z + h / 2), (w, w, h), "marble", T(r.uniform(-.015, .015)), .05, .015, shade=light(r), seed=k); z += h - .01; w *= .885
    s.lathe((0, 0, z), [(w * .62, 0), (w * .66, .1), (0, .95)], "brass", 4); s.ball((0, 0, z + 1.0), .13, "ember", 9, 6)
    for a in range(4): q = T(a * math.pi / 2); b = len(s.v); s.spiral((0, -.75, 2.0), .46, w=.07); s.v[b:] = [q @ Vector(p) for p in s.v[b:]]
    for p in around(4, 2.55, .22, .5): s.lathe(p, [(.16, 0), (.1, .12), (.09, .5), (.28, .66), (.3, .76), (.2, .72), (0, .68)], "metal", 9); s.ball(p + Vector((0, 0, .84)), .17, "ember", 8, 5, (1, 1, 1), 1.2)


@model
def oracle(s):
    r = rng(3)
    for k, p in enumerate(around(9, 1.7)): s.box(p + Vector((0, 0, .13)), (1.08, .62, .3), "cut", T(math.atan2(p.y, p.x) + math.pi / 2), .06, .04, shade=light(r), seed=k)
    s.lathe((0, 0, .05), [(1.42, 0), (1.42, .1), (0, .1)], "crystal", 18, (.5, .75, .95))
    for p in around(3, .82, .0, .25): s.line([p, p * .8 + Vector((0, 0, .8)), p * .62 + Vector((0, 0, 1.25)), p * .82 + Vector((0, 0, 1.62))], .09, "brass", 7, .05)
    s.lathe((0, 0, 1.18), [(.5, 0), (.62, .08), (.5, .14)], "brass", 14); s.ball((0, 0, 1.86), .66, "glowing", 16, 10, (.62, .72, 1.0))
    for k, p in enumerate(around(5, 1.5, 0, .4)): h = 1.3 + .5 * (k % 3); s.lathe(p + Vector((0, 0, h)), [(0, -.24), (.12, 0), (0, .34)], "crystal", 5, (.8, .7, 1))
    for p in around(4, 2.3, 0, .5): s.box(p + Vector((0, 0, .75)), (.42, .34, 1.5), "rock", T(p.x), .1, .1, shade=light(r), seed=int(p.x * 5)); candle(s, p + Vector((0, 0, 1.46)), .14)


@model
def idol(s):
    r = rng(4); slabs(s, r, (0, 0, 0), 2.8, 2.8, .24, nx=3, ny=3); s.lathe((0, 0, .24), [(1.12, 0), (1.12, .2), (.98, .28), (.98, .72), (1.1, .8), (1.1, .94), (0, .94)], "cut", 16); s.spiral((0, -1.02, .74), .24, w=.05)
    beast(s, (0, 0, 1.18), 1.25)
    for x in (-.95, .95): candle(s, (x, -.9, .24), .3); candle(s, (x * .8, -1.1, .24), .18)


@model
def wonder(s):
    """Wunderstätte: Steinkreis um eine schwebende Flamme."""
    r = rng(5); s.lathe((0, 0, 0), [(4.0, 0), (3.9, .16), (0, .18)], "cut", 28); s.spiral((0, 0, .22), 3.2, w=.09, face="z", steps=48, turns=2.6)
    for k, p in enumerate(around(8, 3.5)): h = r.uniform(2.3, 3.0); s.box(p + Vector((0, 0, h / 2)), (.95, .58, h), "rock", T(math.atan2(p.y, p.x) + math.pi / 2) @ X(r.uniform(-.05, .05)), .14, .13, shade=light(r), seed=k + 3); q = p * .905; s.spiral((q.x, q.y, 1.5), .2, face="z", w=.03) if False else None
    for k in range(0, 8, 2):
        a, b = around(8, 3.5)[k], around(8, 3.5)[k + 1]; m = (a + b) / 2; s.box(m + Vector((0, 0, 2.95)), (3.3, .7, .5), "rock", T(math.atan2((b - a).y, (b - a).x)), .12, .1, shade=light(r), seed=k + 40)
    s.lathe((0, 0, .18), [(.7, 0), (.5, .16), (.42, .5), (.85, .85), (.9, 1.0), (.7, .95), (0, .88)], "brass", 16); s.lathe((0, 0, 1.1), [(.0, 0), (.5, .35), (.42, .8), (.2, 1.3), (0, 1.9)], "glowing", 10, (.6, .8, 1.0))


@model
def oven(s):
    r = rng(6); slabs(s, r, (0, .1, 0), 2.7, 2.5, .5, nx=4, ny=3); s.lathe((0, .2, .5), [(1.05, 0), (1.1, .3), (.98, .75), (.66, 1.1), (.3, 1.26), (0, 1.3)], "plaster", 14, (1, .86, .72)); s.lathe((0, .2, .5), [(1.09, 0), (1.12, .16), (1.07, .2)], "cut", 14)
    s.box((0, -.86, .92), (.86, .24, .16), "cut", bevel=.04, rough=.02); s.box((0, -.9, .74), (.5, .1, .4), "ember", bevel=.05)
    for x in (-.38, .38): s.box((x, -.88, .74), (.18, .26, .46), "cut", bevel=.04, rough=.02)
    s.rod((0, .75, 1.35), (0, .75, 2.5), .21, "cut", "cut", 8, .17); s.box((0, .75, 2.52), (.5, .5, .1), "cut", bevel=.03, rough=.02)
    s.box((1.95, -.3, .72), (.75, 1.6, .1), "wood", bevel=.03)
    for x in (1.65, 2.25):
        for y in (-.95, .35): s.rod((x, y, 0), (x, y, .7), .05, "wood", sides=5)
    for k in range(6): s.ball((1.8 + .3 * (k % 2), -.9 + .46 * (k // 2), .86), .15, "leather", 8, 5, (1, .78, .45), .7)
    s.rod((-1.5, -.6, .05), (-1.1, .1, 2.1), .035, "wood", sides=5); s.box((-1.55, -.68, .1), (.36, .04, .5), "wood", bevel=.02)


@model
def sawbench(s):
    r = rng(7)
    for x in (-1.3, 1.3):
        for m in (-1, 1): s.rod((x, .55 * m, 0), (x, -.18 * m, 1.05), .08, "wood", "wood", 6)
    s.rod((-2.1, 0, 1.12), (2.1, 0, 1.12), .27, "bark", "wood", 10, .24)
    for y in (-.62, .62): s.rod((.1, y, .55), (.1, y, 2.25), .06, "wood", "wood", 6)
    s.rod((.1, -.68, 2.2), (.1, .68, 2.2), .055, "wood", sides=6); s.box((.1, 0, 1.25), (.03, .16, 1.9), "metal", X(0), .01); s.rod((.1, -.62, .6), (.1, .62, .6), .05, "wood", sides=6)
    for k in range(12): s.box((3.1 + (k % 3) * .42 - .42, r.uniform(-.05, .05), .07 + (k // 3) * .11), (.38, 3.0, .09), "wood", T(r.uniform(-.02, .02)), .015, shade=light(r), seed=k)
    s.lathe((-.2, -.5, 0), [(.8, 0), (.5, .16), (.2, .28), (0, .32)], "thatch", 10, (1, .85, .6))


@model
def forge(s):
    r = rng(8); slabs(s, r, (0, 0, 0), 2.3, 1.7, .5, nx=3, ny=2); slabs(s, r, (0, 0, .5), 2.2, 1.6, .4, nx=3, ny=2, seed=20)
    s.box((0, -.05, .92), (1.4, .95, .14), "ember", bevel=.05, rough=.05)
    for k in range(16): s.box((r.uniform(-.6, .6), r.uniform(-.45, .35), 1.0), (.16, .13, .12), "metal", T(r.random() * 3), .03, .04, shade=(.3, .28, .28), seed=k)
    for x, y in ((-1.0, .65), (1.0, .65)): s.box((x, y, 1.35), (.24, .24, 1.0), "cut", bevel=.04, rough=.02)
    s.lathe((0, .25, 1.75), [(1.25, 0), (.42, .85), (.3, 1.0), (.27, 2.1), (.34, 2.2)], "metal", 4, (.55, .5, .48)); s.lathe((1.75, -.3, 0), [(.32, 0), (.38, .35), (.33, .7), (.28, .66), (0, .62)], "wood", 12)
    s.rod((-1.6, .3, 1.0), (-1.0, .1, 1.05), .07, "metal", sides=6, r2=.04); s.lathe((-1.95, .3, .85), [(.1, 0), (.42, .12), (.42, .24), (.12, .36)], "leather", 10); s.rod((-1.95, .3, 0), (-1.95, .3, .85), .08, "wood", sides=6)


@model
def loom(s):
    for x in (-1.0, 1.0):
        s.rod((x, -.5, 0), (x, .3, 2.0), .07, "wood", "wood", 6); s.rod((x, .6, 0), (x, .3, 2.0), .07, "wood", "wood", 6)
    s.rod((-1.15, .3, 2.0), (1.15, .3, 2.0), .08, "wood", "wood", 8); s.rod((-1.1, -.28, .55), (1.1, -.28, .55), .1, "wood", "wood", 8); n = 7
    for k in range(n):
        a, b = k / n, (k + 1) / n; P = lambda x, t: (x, -.28 + .55 * t - .06, .6 + 1.38 * t); c = (RED, CREAM, BLUE, CREAM, OCHRE)[k % 5]
        if k < 5: s.cloth([[P(-.85, a), P(.85, a), P(.85, b), P(-.85, b)]], c)
    for k in range(15): x = -.85 + 1.7 * k / 14; s.rod((x, .05, 1.55), (x, .3, 2.0), .008, "cloth", sides=3)
    s.box((1.75, -.1, .22), (.62, .62, .44), "thatch", bevel=.08, rough=.05)
    for k, c in enumerate((RED, BLUE, OCHRE, GREEN)): s.ball((1.62 + .27 * (k % 2), -.24 + .27 * (k // 2), .5), .16, "cloth", 8, 6, c)


@model
def herbs(s):
    """Heilstätte: Kräutergestell mit Mörser und Verbandskorb."""
    r = rng(9)
    for x in (-1.1, 1.1): s.rod((x, 0, 0), (x, 0, 2.1), .07, "wood", "wood", 6)
    for z in (2.0, 1.35): s.rod((-1.25, 0, z), (1.25, 0, z), .045, "wood", sides=6)
    for k in range(9):
        x = -.95 + k * .24; z = 1.95 if k % 2 else 1.32; c = (GREEN, (.55, .5, .75), (.8, .75, .35), (.45, .62, .3))[k % 4]
        s.rod((x, 0, z), (x, 0, z - .12), .012, "thatch", sides=3)
        for j in range(5): s.rod((x, 0, z - .1), (x + r.uniform(-.09, .09), r.uniform(-.08, .08), z - .5), .035, "cloth", sides=4, r2=.05); s.c[-24:] = [(*c, q[3]) for q in s.c[-24:]]
    s.lathe((0, -.75, .45), [(.1, 0), (.2, .08), (.26, .28), (.2, .26), (0, .1)], "marble", 10); s.rod((0, -.75, .55), (.16, -.7, .95), .035, "marble", "marble", 6); s.box((0, -.75, .22), (.7, .5, .44), "wood", bevel=.04)


@model
def stage(s):
    r = rng(10)
    for k in range(9): s.box((-2.56 + k * .64, 0, .82), (.61, 3.5, .1), "wood", bevel=.02, shade=light(r), seed=k)
    for x in (-2.7, 0, 2.7):
        for y in (-1.6, 1.6): s.rod((x, y, 0), (x, y, .8), .1, "wood", sides=6)
    s.box((0, -1.78, .45), (5.8, .06, .72), "wood", bevel=.02, shade=(.8, .7, .6)); [s.box((-1.9 + k * .5 * 1.27, -1.83, .45), (.34, .04, .5), "cloth", bevel=.02, shade=(RED, CREAM)[k % 2]) for k in range(7)]
    for x in (-2.75, 2.75): s.rod((x, 1.5, .8), (x, 1.5, 4.0), .11, "wood", "wood", 7); s.rod((x, -1.3, .8), (x, -1.3, 4.0), .11, "wood", "wood", 7); s.ball((x, -1.3, 4.12), .16, "brass", 8, 6)
    s.rod((-2.9, -1.3, 3.8), (2.9, -1.3, 3.8), .08, "wood", sides=6); s.rod((-2.9, 1.5, 3.8), (2.9, 1.5, 3.8), .08, "wood", sides=6)
    for m in (-1, 1):
        for k in range(5): a, b = 2.7 - k * .2, 2.7 - (k + 1) * .2; s.cloth([[(m * a, -1.3 + .09 * (k % 2), .9), (m * b, -1.3 + .09 * ((k + 1) % 2), .9), (m * (b - .1), -1.3, 3.75), (m * (a), -1.3, 3.75)]], RED)
    for k in range(10): a, b = -2.7 + k * .54, -2.7 + (k + 1) * .54; s.cloth([[(a, -1.38, 3.75), (b, -1.38, 3.75), (b, -1.45, 3.3), (a, -1.45, 3.3)]], (OCHRE, CREAM)[k % 2])
    s.cloth([[(-2.7, 1.45, .9), (2.7, 1.45, .9), (2.7, 1.45, 3.75), (-2.7, 1.45, 3.75)]], (.35, .45, .68)); s.ball((1.3, 1.36, 3.0), .42, "brass", 12, 8, (1, .9, .6)); [s.box((-2.1 + k * 1.1, 1.38, 1.3 + .25 * (k % 2)), (1.2, .06, .9), "cloth", bevel=.02, shade=GREEN) for k in range(5)]


@model
def maypole(s):
    r = rng(11); s.lathe((0, 0, 0), [(.6, 0), (.55, .3), (.2, .42)], "cut", 10); s.rod((0, 0, .3), (0, 0, 7.0), .13, "wood", "wood", 8, .08); s.ball((0, 0, 7.15), .22, "brass", 10, 7)
    cs = (RED, CREAM, BLUE, OCHRE, GREEN, CREAM)
    for z, q in ((6.2, .85), (5.4, .55)):
        c = [p + Vector((0, 0, z)) for p in around(16, q)]; [s.rod(c[k], c[(k + 1) % 16], .09, "leaf" if False else "moss", sides=6) for k in range(16)]; [s.ball(c[k], .12, "cloth", 6, 4, cs[k % 6]) for k in range(0, 16, 2)]; [s.rod(p + Vector((0, 0, z)), (0, 0, z + .5), .015, "cloth", sides=3) for p in around(4, q)]
    for k, p in enumerate(around(12, 1)):
        a = Vector((p.x * .82, p.y * .82, 6.15)); w = Vector((-p.y, p.x, 0)) * .1; pts = [a.lerp(Vector((p.x * 4.4, p.y * 4.4, 1.5)), t) - Vector((0, 0, math.sin(t * math.pi) * .9)) for t in (0, .25, .5, .75, 1)]
        s.cloth([[pts[j] - w, pts[j] + w, pts[j + 1] + w, pts[j + 1] - w] for j in range(4)], cs[k % 6]); s.rod((p.x * 4.4, p.y * 4.4, 0), (p.x * 4.4, p.y * 4.4, 1.6), .05, "wood", "wood", 6)


@model
def telescope(s):
    s.lathe((0, 0, 0), [(1.1, 0), (1.05, .18), (.4, .26), (.3, .8), (.42, .95)], "cut", 14); a, b = Vector((0, .9, 1.0)), Vector((0, -1.7, 2.9)); d = (b - a)
    s.rod(a, a + d * .3, .16, "brass", "brass", 12, .2); s.rod(a + d * .28, a + d * .68, .24, "brass", "brass", 12, .26); s.rod(a + d * .66, b, .3, "brass", None, 12, .34); s.rod(b - d * .02, b + d * .005, .29, "pane", "pane", 12)
    for t in (.29, .67): s.rod(a + d * (t - .012), a + d * (t + .012), .34, "metal", "metal", 12)
    for x in (-.34, .34): s.rod((x, 0, .9), (x, -.22, 1.85), .06, "metal", sides=6)
    s.ball((1.6, .5, .95), .38, "crystal", 12, 8, (.45, .6, .95)); s.lathe((1.6, .5, 0), [(.3, 0), (.08, .15), (.08, .55), (.2, .62)], "brass", 9); c = around(18, .5); [s.rod(Vector((1.6, .5, .95)) + X(.5) @ c[k], Vector((1.6, .5, .95)) + X(.5) @ c[(k + 1) % 18], .025, "brass", sides=4) for k in range(18)]


@model
def bell(s):
    for x in (-.62, .62):
        for y in (-.4, .4): s.rod((x * 1.25, y, 0), (x, 0, 1.75), .08, "wood", "wood", 6)
    s.rod((-.9, 0, 1.75), (.9, 0, 1.75), .09, "wood", "wood", 7); s.lathe((0, 0, .78), [(.46, 0), (.4, .1), (.27, .42), (.22, .66), (.1, .78), (0, .8)], "brass", 14); s.ball((0, 0, .74), .1, "metal", 7, 5)


@model
def sails(s):
    """Windmühlenflügel; dreht sich im Spiel um die Achse nach vorn."""
    s.rod((0, .5, 0), (0, -.35, 0), .2, "wood", "wood", 8); s.ball((0, -.4, 0), .24, "brass", 9, 6)
    for k in range(4):
        q = Matrix.Rotation(k * math.pi / 2 + .3, 3, "Y"); P = lambda x, z, y=-.2: q @ Vector((x, y, z)); s.rod(P(0, .1), P(0, 4.0), .075, "wood", "wood", 6, .05)
        for j in range(6): s.rod(P(-.08, 1.0 + j * .56), P(.82, 1.0 + j * .56), .03, "wood", sides=4)
        s.rod(P(.82, 1.0), P(.82, 3.8), .03, "wood", sides=4); s.cloth([[P(.05, 1.0 + j * .56, -.25), P(.8, 1.0 + j * .56, -.16), P(.8, 1.56 + j * .56, -.16), P(.05, 1.56 + j * .56, -.25)] for j in range(5)], CREAM if k % 2 else (.93, .62, .5))


@model
def den(s):
    """Kreaturenhort: großes Nest aus Stämmen und Stroh unter einem Hörnerbogen."""
    r = rng(12)
    for lay in range(3):
        for k, p in enumerate(around(13, 3.9 - lay * .12, 0, lay * .5)):
            if p.y < -2.6: continue
            t = Vector((-p.y, p.x, 0)).normalized() * 1.15; s.rod(p - t + Vector((0, 0, .24 + lay * .4)), p + t + Vector((0, 0, .24 + lay * .4 + r.uniform(-.08, .08))), .26, "bark", "wood", 8, .22)
    s.lathe((0, 0, 0), [(3.7, .1), (3.3, .5), (2.4, .32), (0, .24)], "thatch", 20, (1, .88, .6)); s.straw(r, 150, lambda k: ((math.cos(k * 2.4) * (3.5 - (k % 5) * .35), math.sin(k * 2.4) * (3.5 - (k % 5) * .35), .42), (math.cos(k * 2.4 + 1.2), math.sin(k * 2.4 + 1.2), .5)), .55)
    for m in (-1, 1): s.line([(m * 3.2, 2.0, 0), (m * 3.6, 2.0, 1.9), (m * 3.1, 1.9, 3.7), (m * 1.7, 1.6, 4.9), (m * .5, 1.1, 5.1)], .34, "marble", 9, .07); s.lathe((m * 3.2, 2.0, 0), [(.62, 0), (.56, .4), (.4, .5)], "cut", 9)
    for k, p in enumerate(((-2.2, 1.9), (0, 2.6), (2.2, 1.9))): s.cloth([[(p[0] - .5, p[1], 1.4), (p[0] + .5, p[1], 1.4), (p[0] + .5, p[1], 3.0), (p[0] - .5, p[1], 3.0)]], (RED, BLUE, RED)[k]); s.spiral((p[0], p[1] - .05, 2.3), .32)
    s.rod((-3.4, 2.05, 3.05), (3.4, 2.05, 3.05), .07, "wood", sides=6)


@model
def trough(s):
    r = rng(13)
    for y in (-.62, .62): s.box((0, y, .55), (4.0, .14, .72), "wood", X(.16 if y < 0 else -.16), .03, rough=.02, shade=light(r))
    for x in (-1.95, 1.95): s.box((x, 0, .55), (.14, 1.3, .74), "wood", bevel=.03, shade=light(r))
    s.box((0, 0, .26), (3.9, 1.1, .12), "wood", bevel=.02)
    for x in (-1.3, 1.3): s.rod((x, -.9, .12), (x, .9, .12), .14, "bark", "wood", 8)
    for k in range(46): c = ((.85, .24, .16), (.95, .68, .2), (.5, .68, .25), (.62, .3, .5), (.95, .5, .18))[k % 5]; s.ball((r.uniform(-1.75, 1.75), r.uniform(-.42, .42), .72 + r.uniform(0, .2)), r.uniform(.13, .22), "cloth", 7, 5, c)


@model
def dummy(s):
    r = rng(14); s.lathe((0, 0, 0), [(3.4, 0), (3.3, .06), (0, .07)], "soil", 22); s.rod((0, .6, 0), (0, .6, 3.1), .26, "bark", "wood", 9, .22); s.rod((-1.2, .6, 2.2), (1.2, .6, 2.2), .13, "wood", "wood", 7); s.lathe((0, .6, .9), [(.34, 0), (.56, .3), (.58, 1.1), (.36, 1.5)], "thatch", 11, (1, .85, .55))
    s.ball((0, .6, 3.2), .46, "cloth", 11, 8, OCHRE); [s.rod((x, .12, 3.28), (x + .1, .1, 3.36), .035, "metal", sides=4) for x in (-.2, .1)]
    for k, (q, c) in enumerate(((.5, CREAM), (.36, RED), (.2, CREAM), (.09, RED))): s.rod((0, -.02 - k * .02, 1.7), (0, -.05 - k * .02, 1.7), q, "cloth", "cloth", 14); a = len(s.c) - 14 * 2; s.c[a - 56:] = [(*c, .95)] * (len(s.c) - (a - 56))
    for x, q in ((-2.2, .5), (-1.9, .36), (2.2, .62)): s.ball((x, -1.2 + x * .1, q * .85), q, "rock", 9, 7, light(r), .85)
    for x in (1.5, 2.9): s.rod((x, 1.5, 0), (x, 1.5, 1.4), .09, "wood", "wood", 6)
    s.rod((1.3, 1.5, 1.35), (3.1, 1.5, 1.35), .12, "bark", "wood", 8)


@model
def toys(s):
    r = rng(15); B = Vector((-1.6, -.6, 1.15)); n = 12
    for i in range(n):
        c = (RED, CREAM, BLUE, CREAM)[i % 4]
        for j in range(8):
            P = lambda a, b: B + Vector((math.cos(a / n * math.tau) * math.sin(b / 8 * math.pi), math.sin(a / n * math.tau) * math.sin(b / 8 * math.pi), -math.cos(b / 8 * math.pi))) * 1.15; q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]; q = q[1:] if j == 0 else q[:3] if j == 7 else q; s.face(q, "leather", [Vector((0, 0)), Vector((.4, 0)), Vector((.4, .4)), Vector((0, .4))][:len(q)], c, 1)
    for x in (1.0, 3.0): s.rod((x, 1.2, 0), (x, 1.2, 2.6), .16, "bark", "wood", 8); s.rod((x + (.35 if x < 2 else -.35), 1.2, 2.55), (x + (.35 if x < 2 else -.35), 1.2, 1.0), .03, "cloth", sides=4)
    s.rod((.7, 1.2, 2.6), (3.3, 1.2, 2.6), .17, "bark", "wood", 8); s.rod((1.2, 1.2, .85), (2.8, 1.2, .85), .3, "leather", "leather", 10)
    s.line([(2.3, -1.6, .2), (1.4, -1.9, .22), (.6, -1.7, .2)], .13, "marble", 8); [s.ball(p, .2, "marble", 8, 6) for p in ((2.35, -1.45, .22), (2.4, -1.75, .22), (.55, -1.55, .22), (.5, -1.85, .22))]


@model
def nest(s):
    """Brutstätte: warmes Nest zwischen Findlingen und Leuchtkristallen."""
    r = rng(16)
    for k, p in enumerate(around(9, 2.4)): g = r.uniform(.7, 1.1); s.box(p + Vector((0, 0, g * .4)), (g, g * .8, g), "rock", T(r.random() * 3), .16, .14, shade=light(r), seed=k)
    s.lathe((0, 0, 0), [(2.2, .1), (1.9, .62), (1.3, .36), (0, .22)], "thatch", 18, (1, .88, .6)); s.straw(r, 90, lambda k: ((math.cos(k * 2.4) * (2.0 - (k % 4) * .3), math.sin(k * 2.4) * (2.0 - (k % 4) * .3), .45), (math.cos(k * 2.4 + 1.2), math.sin(k * 2.4 + 1.2), .45)), .45)
    for k, p in enumerate(around(5, 2.75, 0, .3)): h = r.uniform(.8, 1.5); s.lathe(p, [(.2, 0), (.26, h * .5), (0, h)], "ember", 6)


@model
def cave(s):
    """Bruthöhle: Findlinge wölben sich über einem Strohnest, Leuchtkristalle weisen den Eingang (vorn)."""
    r = rng(58)
    def rock(p, w, d, h, turn=0, dark=1.0):
        c = light(r); s.box(p, (w, d, h), "rock", T(turn) @ X(r.uniform(-.16, .16)) @ Y(r.uniform(-.16, .16)), min(w, d, h) * .2, .2, shade=tuple(q * dark for q in c), seed=int(r.random() * 900))
    # Drei Lagen im Halbrund, nach vorn offen; je höher, desto weiter lehnen sie sich nach innen.
    for z, rad, size, gap, n in ((.9, 4.3, 2.5, .62, 9), (2.75, 3.75, 2.3, .66, 8), (4.3, 2.5, 2.35, .42, 6)):
        for k in range(n):
            q = -math.pi / 2 + gap + (math.tau - 2 * gap) * k / (n - 1); g = size * r.uniform(.88, 1.16)
            rock((math.cos(q) * rad, math.sin(q) * rad + .7, z + r.uniform(-.15, .15)), g * 1.08, g * .92, g, q)
    rock((0, .9, 5.35), 3.5, 3.3, 1.5, .4); rock((-.15, -1.95, 4.35), 4.7, 1.7, 1.55, .05); rock((1.1, 1.6, 6.05), 1.7, 1.5, 1.0, .9)
    for m in (-1, 1): rock((3.15 * m, -2.3, .6), 1.5, 1.4, 1.5, m * .5); rock((4.6 * m, -1.2, .35), 1.0, 1.1, .9, m)
    s.ball((0, 1.1, 1.7), 2.75, "rock", 16, 9, (.05, .055, .09))
    for k in range(13): q = k * 2.4; rock((math.cos(q) * (1.2 + k * .17), -3.1 - abs(math.sin(q)) * 1.3, .05), r.uniform(.35, .7), r.uniform(.3, .6), .16, q)
    # Nest auf der Schwelle, von oben zu sehen
    o = Vector((0, -2.6, 0))
    s.lathe(o, [(2.15, .06), (1.9, .62), (1.3, .34), (0, .2)], "thatch", 20, (1, .86, .55))
    s.straw(r, 110, lambda k: (tuple(o + Vector((math.cos(k * 2.4) * (2.0 - (k % 4) * .28), math.sin(k * 2.4) * (2.0 - (k % 4) * .28), .45))), (math.cos(k * 2.4 + 1.2), math.sin(k * 2.4 + 1.2), .5)), .5)
    for k in range(7): q = k * 2.1; s.lathe(o + Vector((math.cos(q) * 1.1, math.sin(q) * 1.1, .42)), [(0, 0), (.16, .04), (.05, .3), (0, .42)], "cloth", 5, ((.98, .96, .9), (.75, .86, .95))[k % 2])
    # Leuchtkristalle beiderseits, dazu das Zeichen des Eis über dem Eingang
    for m in (-1, 1):
        for k, (x, y, h) in enumerate(((2.55, -3.1, 1.9), (3.05, -3.5, 1.2), (2.2, -3.75, .85), (3.5, -2.9, .9))): s.lathe((x * m, y, 0), [(.24, 0), (.34, h * .55), (0, h)], "ember", 6, (1, .95, .8))
    s.lathe((-.1, -2.98, 4.0), [(0, 0), (.3, .12), (.43, .42), (.36, .78), (.17, 1.02), (0, 1.1)], "brass", 14, squash=.45)
    # Der dunkle Schlund liegt hinter dem Ei. Massive Wurzeln klammern sich über den Felsbogen.
    s.box((0, .35, 1.76), (4.72, .64, 3.78), "rock", bevel=.27, rough=.09, shade=(.072,.048,.042))
    for j in range(11):
        a=j*math.pi/10
        x=math.cos(a)*2.71
        z=.53+3.46*math.sin(a)
        s.box((x,-2.53,z),(.88,.96,1.27),"rock",Y(-a+1.57),.22,.19,shade=light(r),seed=22+j)
        if j in (1,9,5):
            s.ball((x,-3.04,z),.232,"ember",9,6,(1,.82,.39))
    for side in (-1,1):
        for j in range(5):
            x=2.06+j*.48
            pts=[(.18*side,.36+j*.24,5.97),(side*1.71,-.94,5.62),(side*(x-.35),-2.95,4.52),(side*x,-3.06,3.28),(side*(x+.72),-2.99,1.71),(side*(x+.86),-3.15,.016)]
            s.line(pts,.27,"bark",7,.041)
            s.line([pts[2],(side*(x-.53),-3.08,4.23),(side*(x-.81),-3.19,3.79)],.108,"bark",6,.023)
        for j in range(24):
            x,y=r.uniform(.2,2.51),r.uniform(-1.97,1.18)
            z=5.96-.19*x*x-.067*y*y
            s.ball((x*side,y,z),r.uniform(.38,.86),"moss",7,4,light(r),.49)
    # Efeu hängt über den Sturz, Gras wächst auf dem Dach
    for k in range(15):
        x = -2.4 + k * .34; y = -2.75 - .16 * math.sin(k * 1.9); z = 4.35 - .1 * abs(x); n = r.randint(3, 7)
        if abs(x + .1) < .55: continue
        s.line([(x, y, z + .2), (x + .05, y - .12, z - n * .11), (x - .04, y - .1, z - n * .24)], .035, "cloth", 4)
        for j in range(n): s.lathe((x + .1 * math.sin(j * 2.6), y - .13, z - j * .24), [(0, 0), (.14, .05), (0, .17)], "cloth", 5, GREEN if j % 3 else (.46, .7, .34))
    s.straw(r, 70, lambda k: ((math.cos(k * 2.4) * (k % 9) * .24, .9 + math.sin(k * 2.4) * (k % 9) * .22, 6.0), (math.cos(k) * .25, math.sin(k) * .25, 1)), .5, (.5, .78, .34))


@model
def bath(s):
    """Heilbad der Kreatur: weites Kräuterbecken, dahinter das wachende Wesen mit der Schale."""
    r = rng(31); s.lathe((0, 0, 0), [(3.9, 0), (3.85, .14), (3.2, .16)], "cut", 20)
    s.lathe((0, 0, .1), [(3.1, 0), (3.25, .12), (3.05, .24), (3.05, .74), (3.3, .86), (3.3, 1.04), (2.75, 1.04), (2.6, .5)], "marble", 20); s.lathe((0, 0, .8), [(2.74, 0), (0, .01)], "crystal", 20, (.45, .95, .75))
    s.lathe((0, 2.75, .7), [(.9, 0), (.8, .5), (.95, .7), (.95, .85), (0, .85)], "cut", 12); beast(s, (0, 2.75, 1.55), .95, "marble"); s.lathe((0, 2.05, 2.1), [(.1, 0), (.36, .14), (.4, .24), (.3, .2), (0, .16)], "brass", 12)
    for x in (-.25, 0, .25): s.line([(x, 1.75, 2.3), (x * 1.3, 1.5, 2.15), (x * 1.6, 1.3, 1.6), (x * 1.8, 1.2, .85)], .06, "crystal", 6, .09)
    for k in range(26): a = k * 2.4; q = .4 + 2.2 * ((k * .618) % 1); s.lathe((math.cos(a) * q, math.sin(a) * q - .1, .82), [(.0, 0), (.13, .02), (.0, .05)], "cloth", 6, (GREEN, (.95, .75, .82), (.98, .9, .6))[k % 3])
    for m in (-1, 1):
        s.rod((m * 3.9, -1.9, 0), (m * 3.9, -1.9, 1.7), .1, "wood", "wood", 7); s.rod((m * 3.9, .3, 0), (m * 3.9, .3, 1.7), .1, "wood", "wood", 7); s.rod((m * 3.9, -2.1, 1.6), (m * 3.9, .5, 1.6), .08, "wood", "wood", 7)
        for k, y in enumerate((-1.4, -.4)): s.cloth([[(m * 3.98, y - .42, .55), (m * 3.98, y + .42, .55), (m * 3.92, y + .42, 1.66), (m * 3.92, y - .42, 1.66)]], (CREAM, RED)[k])
    for x, y, c in ((-2.7, -2.9, GREEN), (2.6, -3.0, OCHRE), (3.2, 2.3, RED)): s.lathe((x, y, 0), [(.36, 0), (.42, .3), (.36, .62), (.3, .62), (0, .5)], "wood", 10); [s.ball((x + math.cos(k * 2.1) * .2, y + math.sin(k * 2.1) * .2, .66), .15, "cloth", 6, 4, c) for k in range(4)]


@model
def lectern(s):
    """Kreaturenschule: Schiefertafel in Göttergröße, Lesepult und Bücher so groß wie Betten."""
    r = rng(32)
    for x in (-2.5, 2.5): s.rod((x, 0, 0), (x, 0, 4.7), .2, "bark", "wood", 9, .17); s.box((x, 0, .12), (.8, .8, .24), "cut", T(x), .06, .04); s.rod((x, .1, 1.4), (x, 1.3, .05), .1, "wood", "wood", 7)
    s.box((0, 0, 2.75), (4.7, .16, 2.9), "slate", bevel=.03, shade=(.42, .5, .46)); s.box((0, 0, 4.28), (5.4, .34, .26), "wood", bevel=.05, rough=.02); s.box((0, -.12, 1.24), (5.2, .44, .16), "wood", bevel=.04, rough=.02)
    s.spiral((-1.45, -.1, 3.1), .62, "paper", w=.045); CH = lambda pts, w=.04: s.line([(x, -.1, z) for x, z in pts], w, "paper", 4)
    CH([(.2, 2.3), (.2, 3.0), (.55, 3.35), (.9, 3.0), (.9, 2.3), (.2, 2.3)]); CH([(1.4, 2.2), (1.4, 2.8)]); [s.ball((1.4 + math.cos(k * 1.26) * .26, -.1, 3.0 + math.sin(k * 1.26) * .26), .15, "paper", 6, 4) for k in range(5)]; CH([(-2.0, 1.75), (2.0, 1.75)], .03)
    for k, x in enumerate((-.5, -.2, .15)): s.rod((x, -.24, 1.36), (x + .2, -.22, 1.37), .045, "paper", "paper", 6)
    for k, (w, c) in enumerate(((1.9, RED), (1.7, BLUE), (1.5, GREEN))): q = T(.2 - k * .23); z = .22 + k * .42; s.box((-3.5, -2.0, z), (w, w * .72, .4), "leather", q, .04, shade=c); s.box(Vector((-3.5, -2.0, z)) + q @ Vector((.06, 0, 0)), (w, w * .66, .28), "paper", q, .02)
    s.lathe((3.3, -1.9, 0), [(.6, 0), (.5, .2), (.22, .34), (.2, 1.3), (.4, 1.5)], "wood", 10)
    for m in (-1, 1): s.box((3.3 + m * .52, -1.95, 1.72), (1.06, 1.3, .16), "paper", Y(-m * .18) @ X(.25), .02); s.box((3.3 + m * .54, -1.95, 1.64), (1.14, 1.42, .06), "leather", Y(-m * .18) @ X(.25), .02, shade=(.62, .3, .2))
    for k, (x, y) in enumerate(((-2.0, -2.9), (.2, -3.3), (2.2, -3.1))): s.rod((x, y, 0), (x, y, .42), .42, "bark", "wood", 10, .4)
    s.ball((.2, -3.3, .58), .16, "cloth", 9, 6, RED, .92)


@model
def spellring(s):
    """Wunderarena: Übungskreis mit den vier Kräften Feuer, Wasser, Natur und Sturm."""
    r = rng(33); s.lathe((0, 0, 0), [(5.3, 0), (5.2, .14), (0, .16)], "cut", 32); s.lathe((0, 0, .15), [(3.5, 0), (3.5, .05), (3.2, .05)], "brass", 32); s.spiral((0, 0, .2), 2.9, w=.08, face="z", steps=48, turns=2.6)
    for p in around(20, 5.0, .14): s.box(p + Vector((0, 0, .1)), (.95, .5, .3), "rock", T(math.atan2(p.y, p.x) + math.pi / 2), .08, .06, shade=light(r), seed=int(p.x * 9 + p.y))
    P = around(4, 4.35, .14, .5)
    for k, p in enumerate(P):
        s.box(p + Vector((0, 0, .3)), (1.5, 1.5, .6), "cut", T(math.pi / 4), .08, .03, shade=light(r), seed=k); s.lathe(p + Vector((0, 0, .6)), [(.5, 0), (.4, .2), (.34, 1.5), (.46, 1.7), (.62, 1.85), (.62, 2.0), (0, 2.0)], "marble", 12)
        s.lathe(p + Vector((0, 0, 1.2)), [(.4, 0), (.43, .06), (.4, .12)], "brass", 12)
    a, b, c, d = [p + Vector((0, 0, 2.6)) for p in P]
    s.lathe(a, [(.3, 0), (.62, .3), (.7, .45), (.5, .4), (0, .3)], "brass", 12); s.lathe(a + Vector((0, 0, .35)), [(.0, 0), (.46, .3), (.36, .75), (.14, 1.15), (0, 1.5)], "ember", 9)
    s.lathe(b, [(.34, 0), (.42, .1), (.3, .18)], "brass", 12); s.ball(b + Vector((0, 0, .75)), .62, "crystal", 14, 9, (.45, .75, 1)); [s.lathe(b + q, [(0, -.16), (.1, 0), (0, .24)], "crystal", 6, (.6, .85, 1)) for q in around(3, .95, .9)]
    s.lathe(c, [(.3, 0), (.52, .3), (.56, .42), (0, .4)], "brass", 12); [s.rod(c + Vector((0, 0, .4)), c + q, .05, "bark", sides=5) for q in around(5, .4, 1.1)]; [s.ball(c + q, .34, "cloth", 8, 5, (.36 + .05 * k, .66, .3)) for k, q in enumerate(around(5, .44, 1.2) + [Vector((0, 0, 1.55))])]; [s.ball(c + q, .1, "cloth", 6, 4, (1, .72, .8)) for q in around(6, .7, 1.4, .3)]
    s.lathe(d, [(.32, 0), (.2, .25), (.1, .4)], "brass", 12); s.rod(d + Vector((0, 0, .3)), d + Vector((0, 0, 1.0)), .07, "metal", sides=7); z = [(-.1, 1.0), (.28, 1.35), (.0, 1.5), (.34, 2.1)]; s.line([d + Vector((x, 0, h)) for x, h in z], .13, "glowing", 5, .05); s.lathe(d + Vector((0, 0, 1.0)), [(.5, 0), (.55, .06), (.5, .12)], "brass", 14)


@model
def helix(s):
    """Genomheiligtum: zwei verschlungene Stränge aus Messing und Kristall, darin schwebt das Ei."""
    r = rng(34); s.lathe((0, 0, 0), [(3.4, 0), (3.35, .2), (2.7, .22), (2.65, .44), (2.0, .46), (1.95, .68), (0, .7)], "marble", 24); s.spiral((0, -2.36, .47), .3, w=.05, face="z")
    n, top, R = 44, 6.2, 1.25; A = [Vector((math.cos(k / n * math.tau * 1.5) * R * (1 - .28 * (k / n) ** 2), math.sin(k / n * math.tau * 1.5) * R * (1 - .28 * (k / n) ** 2), .66 + k / n * top)) for k in range(n + 1)]; B = [Vector((-p.x, -p.y, p.z)) for p in A]
    s.line(A, .17, "brass", 9, .1); s.line(B, .17, "marble", 9, .1)
    for k in range(3, n - 1, 3):
        if abs(A[k].z - 3.4) < .95: continue
        m = (A[k] + B[k]) / 2; c = ((1, .55, .4), (.5, .8, 1), (.6, 1, .6), (1, .9, .5))[(k // 3) % 4]; s.rod(A[k], m, .075, "crystal", sides=6); s.rod(m, B[k], .075, "crystal", sides=6); s.ball(m, .15, "glowing", 8, 5, c); s.ball(A[k], .23, "brass", 8, 5); s.ball(B[k], .23, "marble", 8, 5)
    s.lathe((0, 0, 2.72), [(max(math.sin(t / 10 * math.pi), 0) * .52 * (1 + .16 * math.cos(t / 10 * math.pi)), .68 - math.cos(t / 10 * math.pi) * .68) for t in range(11)], "glowing", 14, (1, .86, .62)); s.lathe((0, 0, 2.6), [(.5, 0), (.62, .07), (.5, .14)], "brass", 16)
    s.ball(A[-1], .2, "ember", 8, 5); s.ball(B[-1], .2, "ember", 8, 5)
    for k, p in enumerate(around(6, 2.95, .2)): s.lathe(p, [(.24, 0), (.2, .1), (.17, .7), (.28, .82), (.28, .92), (0, .9)], "cut", 8); s.ball(p + Vector((0, 0, 1.14)), .24, "marble" if k % 2 else "brass", 10, 7, light(r), 1.25)


@model
def pier(s):
    r = rng(17)
    for k in range(22): s.box((r.uniform(-.04, .04), -.25 - k * .5, .55 + r.uniform(-.01, .01)), (2.5, .45, .09), "wood", T(r.uniform(-.02, .02)), .02, shade=light(r), seed=k)
    for k in range(5):
        for x in (-1.15, 1.15): s.rod((x, -.6 - k * 2.45, -5.5), (x, -.6 - k * 2.45, 1.0 if k % 2 else .55), .13, "bark", "wood", 7)
    for x in (-1.0, 1.0): s.rod((x, 0, .45), (x, -11.1, .45), .09, "wood", sides=6)
    s.lathe((.8, -9.8, .6), [(.3, 0), (.36, .3), (.3, .62), (0, .6)], "wood", 10); s.cloth([[(-1.1, -3.2, 1.5), (-1.1, -5.2, 1.5), (-1.1, -5.2, .75), (-1.1, -3.2, .75)]], (.72, .76, .68)); [s.rod((-1.1, y, .6), (-1.1, y, 1.6), .05, "wood", sides=5) for y in (-3.1, -5.3)]


@model
def bannerpole(s):
    s.box((0, 0, .15), (.6, .6, .3), "cut", bevel=.06, rough=.03); s.rod((0, 0, .2), (0, 0, 5.4), .085, "wood", "wood", 7, .06); s.ball((0, 0, 5.5), .13, "brass", 8, 6); s.rod((-.05, -.02, 5.0), (1.15, -.02, 5.0), .045, "wood", "wood", 6)
    # Das Tuch hängt als trim_flag am Querbalken. So kann das Dorf die Seite wechseln.


@model
def garland(s):
    """Wimpelkette zwischen zwei Pfosten, 8 m weit."""
    cs = (RED, CREAM, BLUE, OCHRE, GREEN); n = 16; P = lambda t: Vector((-4 + 8 * t, 0, 3.5 - math.sin(t * math.pi) * .8))
    for x in (-4, 4): s.rod((x, 0, 0), (x, 0, 3.65), .075, "wood", "wood", 7, .06); s.ball((x, 0, 3.75), .11, "brass", 8, 5)
    for k in range(n):
        a, b = P(k / n), P((k + 1) / n); s.rod(a, b, .014, "cloth", sides=3); m = (a + b) / 2 - Vector((0, .04 * (-1) ** k, .42)); s.cloth([[a.lerp(b, .1), a.lerp(b, .9), m + Vector((.02, 0, 0)), m - Vector((.02, 0, 0))]], cs[k % 5], thick=.008)


@model
def booth(s):
    """Marktstand mit gestreiftem Dach und Auslage."""
    r = rng(18)
    for x in (-1.4, 1.4): s.rod((x, -.8, 0), (x, -.8, 2.3), .06, "wood", "wood", 6); s.rod((x, .8, 0), (x, .8, 2.75), .06, "wood", "wood", 6)
    for k in range(10):
        a, b = -1.6 + k * .32, -1.6 + (k + 1) * .32; c = (RED, CREAM)[k % 2]; s.cloth([[(a, -1.15, 2.2), (b, -1.15, 2.2), (b, .95, 2.85), (a, .95, 2.85)], [(a, -1.17, 1.92), (b, -1.17, 1.92), (b, -1.15, 2.2), (a, -1.15, 2.2)]], c)
    s.box((0, -.35, .86), (3.0, 1.2, .1), "wood", X(.14), .03); s.box((0, -.86, .45), (2.9, .08, .8), "wood", bevel=.03, shade=(.85, .75, .6)); [s.rod((x, .2, 0), (x, .2, .9), .05, "wood", sides=5) for x in (-1.35, 1.35)]
    for j in range(5):
        x = -1.2 + j * .6; s.box((x, -.38, .97), (.52, .85, .12), "wood", X(.14), .02, shade=(.8, .7, .5)); c = ((.85, .22, .15), (.55, .7, .25), (.96, .62, .18), (.62, .32, .55), (1, .85, .5))[j]
        for k in range(9): s.ball((x - .16 + .16 * (k % 3), -.62 + .24 * (k // 3), 1.04 + .034 * (k // 3)), .085, "cloth", 7, 5, c)


@model
def fence(s):
    r = rng(19)
    for x in (-1.0, 1.0): s.rod((x, 0, 0), (x, 0, 1.12), .07, "bark", "wood", 7, .06)
    for z in (.42, .84): s.rod((-1.05, -.05, z + r.uniform(-.03, .03)), (1.05, -.05, z + r.uniform(-.03, .03)), .045, "bark", "wood", 6)
    for k in range(5): s.box((-.8 + k * .4, -.1, .55 + r.uniform(-.03, .05)), (.15, .05, 1.05), "wood", Y(r.uniform(-.05, .05)), .02, .01, shade=light(r), seed=k)


@model
def planter(s):
    """Halbes Fass voller Blumen."""
    r = rng(20); s.lathe((0, 0, 0), [(.42, 0), (.5, .28), (.52, .5), (.46, .5), (0, .46)], "wood", 12); [s.lathe((0, 0, z), [(q, 0), (q, .06)], "metal", 12) for z, q in ((.12, .465), (.38, .525))]
    for k in range(34):
        a, d = r.random() * math.tau, r.random() ** .6 * .5; h = r.uniform(.12, .34) + (.5 - d) * .3; p = Vector((math.cos(a) * d, math.sin(a) * d, .46)); q = p + Vector((p.x * .3, p.y * .3, h)); s.rod(p, q, .02, "moss", sides=3); c = ((.9, .25, .3), (1, .85, .3), (.98, .95, .95), (.7, .45, .85), (1, .55, .3))[k % 5]; s.ball(q, r.uniform(.06, .1), "cloth", 6, 4, c, .7); s.ball(p + Vector((0, 0, .08)), .13, "moss", 6, 4, (.8, 1, .7))


@model
def veggies(s):
    """Gemüsebeet: vier Reihen mit Kohl, Möhren, Kürbis und Bohnenstangen."""
    r = rng(21); s.box((0, 0, .08), (4.4, 3.2, .16), "soil", bevel=.08, rough=.05)
    for j in range(4): s.box((0, -1.2 + j * .8, .18), (4.0, .42, .16), "soil", bevel=.07, rough=.05, shade=(.85, .8, .75))
    for k in range(8): s.ball((-1.8 + k * .52, -1.2, .36), r.uniform(.15, .21), "moss", 8, 5, (.75, 1, .6), .8); s.ball((-1.8 + k * .52, -1.2, .42), .11, "cloth", 7, 5, (.72, .9, .55))
    for k in range(11):
        x = -1.85 + k * .37; s.rod((x, -.4, .22), (x, -.4, .34), .05, "cloth", sides=6); [s.rod((x, -.4, .32), (x + r.uniform(-.13, .13), -.4 + r.uniform(-.13, .13), .62), .014, "moss", sides=3, r2=.03) for q in range(4)]
    for k in range(5): s.ball((-1.7 + k * .85, .4, .36), r.uniform(.17, .27), "leather", 9, 6, (1, .55, .18), .75); s.rod((-1.7 + k * .85, .4, .5), (-1.66 + k * .85, .42, .64), .025, "moss", sides=4)
    for k in range(6):
        x = -1.75 + k * .7; [s.rod((x + q * .22, 1.2, .2), (x, 1.2, 1.75), .02, "wood", sides=4) for q in (-1, 1)]; [s.ball((x + r.uniform(-.13, .13), 1.2 + r.uniform(-.09, .09), .4 + q * .24), .12, "moss", 6, 4, (.7, 1, .55), .8) for q in range(5)]


@model
def beastfount(s):
    """Dorfbrunnen: Götterwesen gießt Wasser in ein achteckiges Becken."""
    r = rng(22); s.lathe((0, 0, 0), [(3.3, 0), (3.25, .14), (2.7, .16)], "cut", 8); s.lathe((0, 0, .12), [(2.65, 0), (2.75, .1), (2.6, .2), (2.6, .66), (2.8, .76), (2.8, .9), (2.35, .9), (2.3, .5)], "marble", 8); s.lathe((0, 0, .72), [(2.36, 0), (0, .01)], "crystal", 8, (.45, .75, .95))
    s.lathe((0, 0, .5), [(1.0, 0), (.9, .5), (1.05, .72), (1.05, .9), (0, .9)], "cut", 12); beast(s, (0, 0, 1.4), 1.0, "marble"); s.lathe((0, -.75, 1.98), [(.1, 0), (.34, .14), (.38, .24), (.3, .2), (0, .16)], "brass", 12)
    # Drei runde, fallende Strahlen. Die äußeren lösen sich in dünnere Schnüre auf.
    for k, x in enumerate((-.223, 0, .223)):
        def jet(t):
            return Vector((x * (1 + .83*t), -1.02 - .745*t, 2.196 + .174*t - 1.65*t*t))
        s.line([jet(i/15) for i in range(16)], .079, "crystal", 12, .043)
        for side in (-1, 1):
            s.line([jet(i/15)+Vector((.058*side, -.029*i/15, .017*math.sin(i*1.6))) for i in range(11)], .026, "crystal", 7, .011)
            for i in range(3):
                t = .72+i*.107
                s.ball(jet(t)+Vector((side*.079, -.031, .035*side)), .024, "crystal", 7, 5)
        for i in range(10):
            a = i * math.tau/10
            s.ball((x*1.8+.122*math.sin(a), -1.735+.126*math.cos(a), .753+.025*math.cos(a*4)), .059, "crystal", 7, 4)
    for p in around(8, 2.62, .98, .5):
        s.ball(p, .13, "brass", 24, 16)

    # Sitzkante aus zwei versetzten Kränzen, Wasserspeier und kleine Überläufe.
    s.lathe((0,0,0),[(3.22,.01),(3.25,.172),(2.94,.214),(2.84,.388),(2.47,.45)],"cut",36)
    for k in range(34):
        a=k*math.tau/34
        p=Vector((math.cos(a),math.sin(a),0))
        s.box(p*2.886+Vector((0,0,.411)),(.777,.518,.144),"cut",T(a),.035,.013,shade=light(r),seed=k)
        if k%4==0:
            for j in range(8):
                leaf=p*3.097+Vector((r.uniform(-.116,.116),r.uniform(-.116,.116),r.uniform(.12,.275)))
                s.ball(leaf,r.uniform(.055,.122),"cloth",7,4,(.146,.318,.061),.62)
            s.ball(leaf+Vector((0,0,.093)),.075,"cloth",7,4,CREAM,.7)
    for a in [0,math.pi]:
        s.line([(2.443*math.cos(a),0,.746),(2.723*math.cos(a),0,.711),(2.941*math.cos(a),0,.476)],.057,"crystal",8,.083)


@model
def manger(s):
    for side in (-1,1):
        for k in range(3):
            s.box((0,side*(.565+k*.067),.31+.174*k),(3.43,.101,.19),"wood",X(-side*.299),.023,seed=k)
        s.box((side*1.52,0,.403),(.202,1.43,.603),"wood",bevel=.043)
        for t in (-1,1):
            s.box((side*1.491,t*.537,.16),(.51,.49,.319),"cut",bevel=.048,rough=.016)
            s.box((side*1.491,t*.657,.53),(.175,.166,.519),"wood",X(-t*.237),.026)
            s.ball((side*1.491,t*.746,.625),.052,"brass",8,5)
        s.box((0,side*.713,.736),(3.50,.172,.102),"wood",bevel=.024)
    for i in range(5): s.box((0,.24*(i-2),.218),(3.07,.241,.124),"wood",bevel=.021)


@model
def manger_fruit(s):
    r=rng(43)
    for i in range(47):
        x,y=r.uniform(-1.26,1.26),r.uniform(-.397,.397)
        p=Vector((x,y,.438+.26*(i//23)))
        s.ball(p,r.uniform(.133,.195),"cloth",10,6,[RED,GREEN,OCHRE][i%3])
        s.rod(p,p+Vector((.039,0,.217)),.018,"wood",sides=5)
    for x in [-.869,.618]:
        for i in range(10):
            a=i*math.tau/10
            s.ball((x+.139*math.sin(a),.13+.139*math.cos(a),.875),.188,"cloth",10,6,(.962,.259,.017),1.27)
        s.rod((x, .13,1.),(x+.057,.129,1.186),.048,"wood",sides=7)
    for i in range(3):
        s.lathe((-.229,-.37+.153*i,.796),[(0,-.091),(.233,-.07),(.289,.0),(.199,.09),(0,.121)],"cloth",12,(.711,.315,.088),squash=.59)


@model
def manger_honey(s):
    for i in range(4):
        for h in range(2+(i%2)):
            s.lathe((-.963+.638*i,0,.316+h*.181),[(.229,0),(.321,.039),(.306,.156),(.226,.188),(0,.187)],"cloth",14,(.657,.243,.038))
            s.lathe((-.963+.638*i,0,.46+h*.181),[(.303,0),(.303,.042),(0,.043)],"cloth",14,OCHRE)
    for j in range(3):
        for i in range(5):
            x=-.407+i*.19+(j%2)*.095
            s.lathe((x,-.143+j*.163,.85),[(.113,0),(.113,.084),(.084,.092),(.076,.062),(0,.058)],"cloth",6,(1,.56,.026))


@model
def manger_meat(s):
    for i in range(6):
        x=-.896+.859*(i%3)
        p=Vector((x,-.29+.553*(i//3),.544+.058*(i%3)))
        s.ball(p,.346,"cloth",14,8,(.514,.088,.034),.86)
        tip=p+Vector((.256*(-1 if i%2 else 1),.093,.439))
        s.rod(p,tip,.084,"marble",sides=9)
        for dx in [-.058,.058]: s.ball(tip+Vector((dx,0,0)),.101,"marble",9,6)
        for j in range(3): s.ball(p+Vector((.121*(j-1),-.118,.228)),.073,"cloth",8,5,(.917,.431,.091),.83)


@model
def lantern(s):
    s.box((0, 0, .1), (.36, .36, .2), "cut", bevel=.05, rough=.02); s.rod((0, 0, .15), (0, 0, 2.7), .06, "metal", "metal", 7, .045); s.line([(0, 0, 2.6), (.12, 0, 2.86), (.38, 0, 2.94), (.55, 0, 2.82)], .035, "metal", 5); s.lathe((.55, 0, 2.3), [(.1, 0), (.17, .06), (.17, .1)], "metal", 6); s.lathe((.55, 0, 2.38), [(.13, 0), (.17, .26)], "ember", 6); s.lathe((.55, 0, 2.64), [(.24, 0), (.1, .14), (0, .2)], "metal", 6)


@model
def channel(s):
    """Rinne eines Aquädukts, 2 m Feld, mit Wasser."""
    for y in (-.62, .62): s.box((0, y, .3), (2.02, .28, .6), "cut", bevel=.03, rough=.015)
    s.box((0, 0, .1), (2.02, 1.0, .2), "cut", bevel=.02); s.face([Vector((-1.01, -.5, .42)), Vector((1.01, -.5, .42)), Vector((1.01, .5, .42)), Vector((-1.01, .5, .42))], "crystal", [Vector((0, 0)), Vector((1, 0)), Vector((1, .5)), Vector((0, .5))], (.45, .75, .95), 1)


@model
def sign_bread(s): sign(s, lambda s, y: [s.ball((.7, y, 1.86), .27, "leather", 10, 6, (1, .72, .36), .62), [s.rod((.55 + .15 * k, y * 1.8, 1.78), (.62 + .15 * k, y * 1.8, 1.97), .02, "paper", sides=4) for k in range(3)]])
@model
def sign_mug(s): sign(s, lambda s, y: [s.rod((.66, y, 1.62), (.66, y, 2.0), .17, "brass", "brass", 9), s.ball((.66, y, 2.05), .19, "paper", 8, 5, squash=.6), s.line([(.83, y, 1.94), (.98, y, 1.9), (.98, y, 1.74), (.83, y, 1.7)], .03, "brass", 5)])
@model
def sign_hammer(s): sign(s, lambda s, y: [s.rod((.52, y, 1.62), (.82, y, 2.0), .035, "leather", sides=5), s.box((.82, y, 2.0), (.36, .14, .17), "metal", Y(.67), .02)])
@model
def sign_heart(s): sign(s, lambda s, y: [s.box((.7, y, 1.86), (.16, .07, .5), "cloth", bevel=.02, shade=RED), s.box((.7, y, 1.86), (.5, .07, .16), "cloth", bevel=.02, shade=RED)])
@model
def sign_book(s): sign(s, lambda s, y: [s.box((.56, y, 1.86), (.28, .06, .4), "paper", T(.2 if y < 0 else -.2), .02), s.box((.84, y, 1.86), (.28, .06, .4), "paper", T(-.2 if y < 0 else .2), .02), s.rod((.7, y, 1.64), (.7, y, 2.08), .03, "cloth", sides=5)])
@model
def sign_thread(s): sign(s, lambda s, y: [s.rod((.7, y, 1.64), (.7, y, 2.08), .06, "wood", "wood", 7), s.lathe((.7, y, 1.7), [(.1, 0), (.2, .1), (.2, .22), (.1, .32)], "cloth", 9, BLUE)])


# ---------------------------------------------------------------- Funde auf der Insel, Reisende

@model
def ruin_shrine(s):
    """Altes Heiligtum: geborstene Säulen im Kreis, eine umgestürzt, in der Mitte die Schale der Ahnen."""
    r = rng(51)
    for k, p in enumerate(around(11, 3.5)): s.box((p.x, p.y, .1), (1.9, 1.3, .34), "cut", T((k + .0) / 11 * math.tau + r.uniform(-.1, .1)) @ X(r.uniform(-.06, .06)), .06, .06, shade=light(r), seed=k)
    s.lathe((0, 0, -.1), [(2.7, 0), (2.6, .3), (0, .34)], "cut", 18, (.8, .86, .74))
    for k, p in enumerate(around(7, 3.4, .25)):
        h = (3.6, 1.3, 2.7, .7, 3.6, 1.9, 3.2)[k]; s.lathe(p, [(.5, 0), (.5, .16), (.36, .24), (.33, h), (.0 if h < 3.5 else .33, h + .08)], "marble", 10, light(r))
        if h > 3.5: s.box(p + Vector((0, 0, h + .2)), (1.0, 1.0, .3), "cut", T(k), .05, .04, seed=k)
        s.ball(p + Vector((.2, -.2, .04)), .5, "moss", 8, 4, (.8, 1, .7), .34)
    s.rod((-1.6, -4.4, .35), (1.4, -4.9, .35), .33, "marble", "marble", 10); s.box((2.1, -4.9, .3), (.9, .9, .4), "cut", T(.5) @ X(.4), .05, .05)
    s.lathe((0, 0, .2), [(.62, 0), (.5, .14), (.3, .3), (.3, .8), (.85, 1.1), (.9, 1.24), (.72, 1.2), (0, 1.12)], "marble", 16); s.ball((0, 0, 1.75), .34, "glowing", 12, 8, (.32, .91, 1)); s.spiral((0, -.36, .75), .2, w=.04)
    for k in range(9): a = r.uniform(0, 6.2); q = r.uniform(1.2, 4.6); s.box((math.cos(a) * q, math.sin(a) * q, .2), (r.uniform(.2, .6),) * 3, "cut", T(a) @ X(q), .05, .06, shade=light(r), seed=k)


@model
def ancient(s):
    """Überwuchertes Standbild eines vergessenen Gottes, halb eingesunken, die Augen geschlossen."""
    r = rng(52); beast(s, (0, 0, -1.1), 3.3, "cut", (.86, .92, .8), .12)
    for k in range(34):
        a = r.uniform(0, math.tau); z = r.uniform(.2, 4.25); q = 2.29 * (1 - z / 9.0); s.ball((math.cos(a) * q * .93, math.sin(a) * q * .93 - .1, z), r.uniform(.24, .45), "moss", 7, 4, (r.uniform(.7, 1), 1, r.uniform(.6, .8)), .5)
    for k in range(8):
        a = k / 8 * math.tau + .3; s.line([(math.cos(a) * (3.4 - j * .3), math.sin(a) * (3.4 - j * .3) + math.sin(j) * .2, .1 + j * .62) for j in range(6)], .1, "bark", 5, .03)
    for k in range(12): a = r.uniform(0, 6.2); q = r.uniform(2.8, 4.2); s.box((math.cos(a) * q, math.sin(a) * q, .15), (r.uniform(.4, 1.0), r.uniform(.4, .8), .6), "cut", T(a) @ X(r.uniform(-.5, .5)), .07, .08, shade=light(r), seed=k)


@model
def wreck(s):
    """Schiffswrack: geborstener Rumpf mit Spanten, schiefer Mast, zerrissenes Segel."""
    r = rng(53); L = 6.0; W = lambda y: 1.9 * math.sqrt(max(1 - (y / L) ** 2, 0)) + .12; roll = Y(.32)
    P = lambda x, y, z: roll @ Vector((x, y, z)) + Vector((0, 0, .5))
    for k in range(13):
        y = -L + .6 + k * .92; w = W(y); s.line([P(-w * math.cos(a), y, 1.7 - 1.9 * math.sin(a)) for a in [j / 8 * math.pi for j in range(9)] if not (k in (4, 5, 6) and a > 2.3)], .11, "bark", 5)
    for side in (-1, 1):
        for j in range(6):
            a = .12 + j * .22
            for k in range(8):
                if side > 0 and k in (3, 4) and j < 4 or r.random() < .12: continue
                y0, y1 = -L + k * 1.5, -L + (k + 1) * 1.5; p, q = [P(side * W(y) * math.cos(a), y, 1.7 - 1.9 * math.sin(a)) for y in (y0, y1)]; d = q - p; m = (p + q) / 2
                s.box(m, (.09, d.length + .06, .4), "wood", Matrix.Rotation(math.atan2(-d.x, d.y), 3, "Z") @ Y(side * (a - .1) + .32), .02, .02, shade=(.72 * r.uniform(.85, 1.1),) * 3, seed=k * 7 + j)
    s.line([P(0, y, -.35 + .5 * (abs(y) / L) ** 4 * 4) for y in (-6.2, -5.4, -3, 0, 3, 5.4, 6.2)], .16, "wood", 6)
    s.rod(P(.1, .6, -.2), P(1.4, 1.6, 6.4), .17, "wood", "wood", 8, .1); s.rod(P(-.9, 1.1, 4.7), P(3.0, 1.9, 4.9), .09, "wood", sides=6)
    s.cloth([[P(-.8, 1.1, 4.6), P(.9, 1.35, 4.7), P(.7, 1.0, 2.6), P(-.4, .7, 3.1)], [P(1.1, 1.4, 4.7), P(2.9, 1.8, 4.8), P(2.3, 1.3, 3.4), P(1.2, 1.1, 2.3)]], (.51, .38, .25))
    for x, y in ((3.2, -2.4), (3.9, .6), (-3.4, 1.8)): s.box((x, y, .4), (.8, .8, .75), "wood", T(x), .04, .02, seed=int(y * 9)); 
    s.lathe((-3.0, -2.7, 0), [(.36, 0), (.44, .4), (.36, .84), (0, .82)], "wood", 10)


@model
def bones(s):
    """Gerippe eines Urtiers: Schädel mit Hörnern, Rippenbogen, Wirbelsäule."""
    r = rng(54); C = (.98, .93, .82); S = lambda k: Vector((math.sin(k * .5) * .25, -2.2 + k * .82, 1.9 - .012 * (k - 3) ** 2 * 2))
    for k in range(11): p = S(k); s.ball(p, .3 - k * .012, "paper", 8, 5, C); s.rod(p, p + Vector((0, .1, .5 - k * .03)), .09, "paper", sides=5, r2=.03)
    for k in range(7):
        p = S(k + .5); w = (1.2, 1.6, 1.8, 1.8, 1.65, 1.4, 1.1)[k]
        for m in (-1, 1):
            if (k, m) in ((2, 1), (5, -1)): continue
            s.line([p, p + Vector((m * w * .7, .05, .12)), p + Vector((m * w, .1, -.6)), p + Vector((m * w * .85, .1, -1.5)), p + Vector((m * w * .45, .05, -2.0))], .13, "paper", 6, .05)
    o = Vector((-.1, -3.8, .95)); s.ball(o, .95, "paper", 14, 9, C, .82); s.ball(o + Vector((0, -.9, -.22)), .62, "paper", 12, 7, C, .66); s.box(o + Vector((0, -.9, -.72)), (.8, 1.3, .16), "paper", X(.12), .06, .04, shade=C)
    for m in (-1, 1):
        s.ball(o + Vector((.42 * m, -.72, .18)), .25, "soil", 8, 5, (.3, .25, .2)); s.line([o + Vector((m * .6, .2, .5)), o + Vector((m * 1.4, .3, .9)), o + Vector((m * 1.9, -.2, 1.5)), o + Vector((m * 1.7, -.9, 1.9))], .24, "bark", 7, .04)
        for j in range(5): s.rod(o + Vector((m * .3, -.55 - j * .2, -.52)), o + Vector((m * .3, -.57 - j * .2, -.78)), .06, "paper", sides=5, r2=.01)
    for k in range(10): a = r.uniform(0, 6.2); s.ball((math.cos(a) * 2.6, math.sin(a) * 4.2, .02), r.uniform(.3, .6), "moss", 7, 4, (.8, 1, .7), .35)


def coffer(s, open_):
    r = rng(55); s.ball((0, 0, -.1), 1.5, "soil", 12, 5, (.8, .7, .55), .3)
    s.box((0, 0, .72), (1.5, .95, .75), "wood", T(.1), .04, .015, shade=(.384,.152,.089), seed=2)
    for x in (-.62, 0, .62): s.box(T(.1) @ Vector((x, 0, .72)), (.13, 1.0, .8), "brass", T(.1), .02)
    turn = T(.1) @ (X(-1.15) if open_ else X(0)); hinge = T(.1) @ Vector((0, .46, 1.12)); n = 9
    for k in range(n):
        a, b = k / n * math.pi, (k + 1) / n * math.pi; m = (a + b) / 2; s.box(hinge + turn @ Vector((0, -.47 + math.cos(m) * .47, math.sin(m) * .34)), (1.5, .2, .09), "wood", turn @ X(m + math.pi / 2), .015, shade=(.432,.141,.064), seed=k)
        for x in (-.62, .62): s.box(hinge + turn @ Vector((x, -.47 + math.cos(m) * .5, math.sin(m) * .38)), (.13, .2, .06), "brass", turn @ X(m + math.pi / 2), .01)
    if open_:
        for k in range(46): s.lathe((r.uniform(-.6, .6), r.uniform(-.34, .3), 1.02 + r.uniform(0, .16)), [(0, 0), (.1, .0), (.1, .03), (0, .03)], "brass", 8)
        for k, c in enumerate(((1, .4, .35), (.4, .8, 1), (.5, 1, .5))): s.ball((-.4 + k * .4, -.1, 1.22), .11, "glowing", 6, 4, c)
    for k in range(6): a = r.uniform(0, 6.2); s.box((math.cos(a) * 1.4, math.sin(a) * 1.2, .1), (r.uniform(.2, .4),) * 3, "cut", T(a), .04, .05, shade=light(r), seed=k)


@model
def hoard(s): coffer(s, False)


@model
def hoard_open(s): coffer(s, True)


@model
def bandits(s):
    """Lager der Wegelagerer: zwei geflickte Zelte, Pfähle, Feuerstelle, Beute, schwarze Fahne."""
    r = rng(56)
    for ox, oy, a, c in ((-2.6, 1.4, .5, (.48, .151, .048)), (2.5, 1.7, -.45, (.266, .129, .083))):
        P = lambda x, y, z: T(a) @ Vector((x, y, z)) + Vector((ox, oy, 0)); s.rod(P(0, -1.8, 0), P(0, -1.8, 2.3), .07, "wood"); s.rod(P(0, 1.7, 0), P(0, 1.7, 2.1), .07, "wood"); s.rod(P(0, -2.0, 2.25), P(0, 1.9, 2.05), .06, "wood")
        for m in (-1, 1): s.cloth([[P(m * 1.5, -1.8, .02), P(m * 1.35, 1.7, .02), P(0, 1.7, 2.1), P(0, -1.8, 2.25)]], c); s.cloth([[P(m * .9, -.4, .84), P(m * .85, .4, .9), P(m * .55, .4, 1.36), P(m * .6, -.4, 1.32)]], (.62, .22, .18), thick=.05)
        s.cloth([[P(-1.35, 1.7, .02), P(1.35, 1.7, .02), P(.02, 1.7, 2.1), P(-.02, 1.7, 2.1)]], c)
    for k, p in enumerate(around(9, .62, .08)): s.ball(p, .17, "cut", 7, 4, light(r), .7)
    for k in range(4): s.rod((math.cos(k * 1.6) * .5, math.sin(k * 1.6) * .5, .08), (0, 0, .42), .07, "bark", sides=5)
    s.ball((0, 0, .16), .3, "ember", 8, 4, squash=.5)
    for k in range(19):
        a = .75 + k * .27
        if 4.4 < a < 5.1: continue
        h = r.uniform(1.5, 2.1); p = Vector((math.cos(a) * 5.0, math.sin(a) * 4.5, 0)); s.rod(p, p + Vector((r.uniform(-.1, .1), r.uniform(-.1, .1), h)), .15, "bark", sides=6); s.rod(p + Vector((0, 0, h)), p + Vector((0, 0, h + .4)), .15, "wood", sides=6, r2=.01)
    s.rod((0, 3.6, 0), (0, 3.6, 4.6), .08, "wood", "brass"); s.cloth([[(.06, 3.6, 4.5), (1.7, 3.5, 4.35), (1.5, 3.7, 3.4), (.06, 3.6, 3.5)]], (.12, .11, .12)); s.ball((.85, 3.456, 4.0), .24, "paper", 8, 5)
    for x, y in ((-.9, 3.0), (.8, 3.1), (-.1, 2.8)): s.box((x, y, .36), (.75, .7, .7), "wood", T(x), .04, .02, seed=int(x * 9))
    s.lathe((1.7, 3.2, 0), [(.32, 0), (.4, .36), (.32, .76), (0, .74)], "wood", 10); s.ball((-1.6, 3.2, .3), .4, "leather", 9, 6, squash=.8)


@model
def boat(s):
    """Boot der Siedler mit Segel; der Bug zeigt nach -Y, die Wasserlinie liegt bei 0."""
    r = rng(57); L = 3.6; W = lambda y: 1.25 * math.sqrt(max(1 - abs(y / L) ** 2.4, 0)) + .05; up = lambda y: .75 + .5 * abs(y / L) ** 3
    for side in (-1, 1):
        for j in range(5):
            a = .1 + j * .29; pts = [Vector((side * W(y) * math.cos(a), y, up(y) - (up(y) + .45) * math.sin(a))) for y in [-L + k * L / 5 for k in range(11)]]
            for k in range(10): p, q = pts[k], pts[k + 1]; d = q - p; s.box((p + q) / 2, (.08, d.length + .04, .34), "wood", Matrix.Rotation(math.atan2(-d.x, d.y), 3, "Z") @ Y(side * a), .015, .01, shade=light(r), seed=j * 11 + k)
        s.line([(side * W(y), y, up(y) + .04) for y in [-L + k * L / 5 for k in range(11)]], .07, "bark", 6)
    s.line([(0, -L - .15, 1.7), (0, -L, 1.2), (0, -L * .8, .1), (0, 0, -.45), (0, L * .8, .1), (0, L, 1.25)], .1, "bark", 6); s.ball((0, -L - .2, 1.85), .2, "brass", 8, 5)
    for y in (-1.7, 1.2, 2.3): s.box((0, y, .42), (2 * W(y) - .1, .34, .08), "wood", bevel=.02)
    s.rod((0, -.4, -.2), (0, -.4, 4.9), .1, "wood", "brass", 8, .07); s.rod((-1.75, -.42, 4.3), (1.75, -.42, 4.3), .06, "wood", sides=6)
    B = lambda x, z: (x, -.5 - .55 * math.sin((4.25 - z) / 3.0 * math.pi) * (1 - (x / 2.2) ** 2), z)
    for i in range(6):
        for j in range(5): x0, x1 = -1.65 + i * .55, -1.1 + i * .55; z0, z1 = 4.25 - j * .6, 3.65 - j * .6; s.cloth([[B(x0, z1), B(x1, z1), B(x1, z0), B(x0, z0)]], (.94,.82,.59) if i in (0,5) else (.037,.291,.345))
    s.box((.35, 1.75, .62), (.6, .55, .5), "wood", T(.3), .03, .01); s.ball((-.45, 1.8, .6), .3, "leather", 8, 5, squash=.8)


@model
def antlers(s):
    """Geschnitztes Schild mit hellem Stirnbein, vergoldeter Fassung und acht Enden."""
    s.lathe((0, -.024, .1), [(0, -.42), (.202, -.268), (.27, .025), (.236, .19),
        (0, .279)], "wood", 14, (.57,.36,.25), squash=.23)
    for d in (-1, 1):
        edge = [(0,-.041,-.263),(.164,-.062,-.14),(.244,-.053,.12),(.208,-.059,.275),(0,-.053,.347)]
        s.line([(d*x,y,z) for x,y,z in edge], .014, "brass", 5)
        s.ball((d*.181,-.076,.164),.022,"brass",7,4)
        beam = [(.052,-.102,.184),(.131,-.148,.285),(.256,-.166,.366),(.325,-.139,.548),
                (.293,-.118,.707),(.224,-.15,.839)]
        p = lambda x,y,z: (d*x,y,z)
        s.line([p(*v) for v in beam],.049,"paper",8,.003)
        for k,m,t in [(1,(.146,-.235,.397),(.112,-.326,.483)),
                      (2,(.374,-.206,.447),(.438,-.228,.562)),
                      (3,(.394,-.15,.657),(.411,-.157,.778))]:
            s.line([p(*beam[k]),p(*m),p(*t)],.027,"paper",6,.002)
        s.rod(p(.066,-.112,.2),p(.092,-.128,.237),.059,"brass",sides=9,r2=.05)
        s.ball(p(.072,-.159,.103),.035,"wood",8,5,(.113,.088,.07),1.27)
    s.lathe((0,-.091,.052),[(0,-.212),(.034,-.198),(.046,-.057),(.1,.022),
        (.118,.099),(.084,.147),(0,.171)],"paper",11,(1,.9,.676),squash=.82)
    s.ball((0,-.168,.136),.036,"brass",8,5)


@model
def hiderack(s):
    """Zwei Reihen Tupfen auf einem gewölbten, an allen vier Pfosten verschnürten Fell."""
    for d in (-1, 1):
        s.rod((d*.86,.1,0),(d*.81,-.06,2.25),.061,"bark",sides=8,r2=.045)
        s.rod((d*.86,.78,0),(d*.82,-.02,1.6),.04,"bark",sides=6)
        for z in (.34,2.08):
            x = d*(.86-z*.022)
            for k in (-1,1):
                s.rod((x-.093,-z*.07,z+.075*k),(x+.093,-z*.07,z-.075*k),.018,"leather",sides=5)
    for z in (.34,2.08):
        s.rod((-1.02,.06-z*.07,z),(1.02,.06-z*.07,z),.045,"bark",sides=7)
    edge = [(.44,.183),(.509,.54),(.61,.629),(.857,.449),(1.086,.416),(1.292,.433),
            (1.493,.49),(1.694,.659),(1.756,.572),(1.77,.305),(1.809,.19),(1.969,.106)]
    def hide(x,z):
        return Vector((x,.035-z*.07-.085*(1-2*x*x)*math.sin((z-.4)*2)+.014*math.sin(11*x+z*2),z))
    for d in (-1,1):
        for i, (z,w) in enumerate(edge):
            if i:
                a,b = edge[i-1]
                for l,r,c in [(0,.25,(.35,.116,.039)),(.25,.68,(.559,.216,.063)),
                              (.68,.88,(.714,.359,.116)),(.88,1,(1.,.823,.53))]:
                    q = [hide(d*b*l,a),hide(d*b*r,a),hide(d*w*r,z),hide(d*w*l,z)]
                    s.cloth([q if d>0 else q[::-1]],c,"cloth",.009)
            if i in (0,1,2,4,6,7,8,11):
                tip = hide(d*w,z)
                rz = .34 if i<2 else 2.08 if i>=8 else z
                rx = d*w*1.14 if rz!=z else d*(.86-z*.022)
                s.rod(tip,(rx,.06-rz*.07,rz),.014,"leather",sides=5)
                s.ball(tip,.024,"leather",6,4)
        for k in range(12):
            z = .69+k*.087
            x = (.175+.084*(k%2)+.04*math.sin(2*k))*d
            s.ball(hide(x,z)+Vector((0,-.008,0)),.033+.007*math.cos(3*k),"cloth",6,4,CREAM,1.27)
    for k in range(3):
        a,b = (.41-.44*k,-.381,.128),(.716-.44*k,-.486,.128)
        s.rod(a,b,.131,"leather","cloth",sides=10)
        s.rod(Vector(a).lerp(b,.45),Vector(a).lerp(b,.56),.139,"bark",sides=9)


@model
def smoker(s):
    """Ofen mit Glutrost, Schindeldach, drei Keulen und einem Ring Bratwurst."""
    r = rng(62)
    slabs(s,r,(0,0,0),1.5,1.4,.5,nx=3,ny=2)
    s.box((0,-.68,.249),(.58,.14,.305),"ember",bevel=.043)
    for k in range(-2,3):
        s.rod((k*.114,-.764,.084),(k*.114,-.764,.419),.017,"metal",sides=5)
    for d in (-1,1):
        for y in (-.56,.56):
            s.rod((d*.62,y,.4),(d*.62,y,2.1),.067,"wood",sides=7)
        for k in range(6):
            s.box((d*.62,-.45+k*.18,1.3),(.05,.17,1.5),"wood",bevel=.01,seed=k+9,shade=light(r))
        s.box((d*.42,0,2.27),(.99,1.56,.065),"wood",Y(d*.5),.015,shade=(.44,.32,.28))
        for row in range(2):
            for col in range(7):
                tone = r.uniform(.73,1)
                s.box((d*(.226+row*.379),-.695+col*.232,2.439-row*.207+r.uniform(-.009,.009)),
                      (.565,.227,.072),"wood",Y(d*.43),.012,shade=(tone,.39*tone,.24*tone))
        s.rod((0,-.764,2.546),(d*.863,-.764,2.066),.064,"wood",sides=6)
        s.rod((d*.592,-.593,1.564),(d*.237,-.594,2.023),.052,"wood",sides=5)
        s.ball((d*.607,-.63,1.626),.043,"metal",7,4)
    for k in range(7):
        s.box((-.54+k*.18,.56,1.3),(.17,.05,1.5),"wood",bevel=.01,seed=k,shade=(.4,.27,.25))
    s.box((0,0,2.55),(.24,1.66,.1),"wood",bevel=.02)
    s.rod((-.66,-.3,1.94),(.66,-.3,1.94),.035,"wood",sides=6)
    for x,h in [(-.385,.515),(-.116,.67),(.368,.594)]:
        s.rod((x,-.3,1.94),(x,-.3,1.806),.014,"metal",sides=5)
        s.lathe((x,-.3,1.824-h),[(0,0),(.116,.073),(.129,.182),(.062,h*.78),
            (.038,h*.85),(.038,h)],"leather",10,(1,.315,.23))
        for z in (.757,.829):
            s.rod((x,-.3,1.824-h*z),(x,-.3,1.857-h*z),.137,"wood",sides=10)
    points = [(.132+.096*math.sin(k*math.pi/6),-.372,1.621+.297*math.cos(k*math.pi/6)) for k in range(13)]
    for a,b in zip(points,points[1:]):
        s.rod(a,b,.044,"leather",sides=6,r2=.035)
    for k in range(5):
        s.rod((-.5+k*.06,-1,.06+.09*(k%2)),(.12+k*.06,-.95,.06+.09*(k%2)),.05,"wood",sides=6)


# Die Bauphysik liest diese Maße aus dem GLB. Die neuen Schnitzereien
# sollen exakt in die bisherigen Quader passen (Blender hat Z nach oben).
LODGE_BOUNDS = {
    "antlers": ((-.438430756,-.326761544,-.32),(.438693553,.0394,.838828087)),
    "hiderack": ((-1.02,-.610211253,-.015503381),(1.02,.811808705,2.253051043)),
    "smoker": ((-.892716408,-1.049838185,-.013399348),(.892716408,.83,2.6)),
}


def lodge_bounds(s, name):
    lo, hi = LODGE_BOUNDS[name]
    s.v = [Vector(v) for v in s.v]
    for axis in range(3):
        a, b = min(v[axis] for v in s.v), max(v[axis] for v in s.v)
        for v in s.v:
            v[axis] = lo[axis] + (hi[axis]-lo[axis]) * (v[axis]-a)/(b-a)


MADE.update(well=well, stall=stall)


def plinth(s, r, dark=False):
    """Sockel eines Denkmals mit Schrifttafel nach vorn; Oberkante auf 1,25 m."""
    mat, tint = ("rock", (.52, .48, .5)) if dark else ("marble", (1, 1, 1))
    base = "stone" if dark else "marble"
    slabs(s, r, (0, 0, 0), 2.7, 2.7, .16, base, nx=3, ny=3); s.box((0, 0, .25), (1.9, 1.9, .2), base, bevel=.05, rough=.02, shade=(.86, .84, .8), seed=5)
    s.box((0, 0, .74), (1.25, 1.25, .82), mat, bevel=.07, rough=.05 if dark else .012, shade=tint, seed=6); s.box((0, 0, 1.18), (1.5, 1.5, .14), base, bevel=.04, rough=.015, shade=(.9, .88, .84), seed=7)
    s.box((0, -.645, .76), (.86, .05, .5), "brass", bevel=.02)
    for k in range(4): s.box((r.uniform(-.03, .03), -.675, .92 - k * .1), (.62 - .1 * (k == 3), .012, .026), "metal", bevel=.004)


@model
def memorial(s):
    """Denkmal einer guten Tat: offene Hand, die eine Sonne hält."""
    r = rng(41); plinth(s, r)
    s.lathe((0, 0, 1.25), [(.42, 0), (.4, .1), (.27, .2), (.25, .5), (.31, .74)], "marble", 14, squash=.8)
    s.lathe((0, 0, 1.86), [(.3, 0), (.42, .16), (.46, .34), (.38, .44), (0, .38)], "marble", 14, squash=.72)
    for k in range(4):
        x = -.33 + k * .22; h = (.42, .54, .52, .4)[k]; a = Vector((x, .12, 2.12)); s.line([a, a + Vector((x * .16, .16, h * .5)), a + Vector((x * .2, .1, h * .86)), a + Vector((x * .16, -.05, h * 1.1))], .098, "marble", 9, .07); s.ball(a + Vector((x * .16, -.05, h * 1.1)), .072, "marble", 9, 5)
    s.line([(.38, -.05, 2.0), (.58, -.16, 2.2), (.58, -.22, 2.42)], .11, "marble", 9, .08); s.ball((.58, -.22, 2.42), .082, "marble", 9, 5)
    s.ball((0, -.1, 2.5), .21, "glowing", 14, 9, (1, .86, .5)); s.lathe((0, -.1, 2.5), [(.25, -.02), (.29, 0), (.25, .02)], "brass", 20)
    for p in around(4, 1.18, .3, .5): s.lathe(p, [(.16, 0), (.2, .1), (.16, .16), (0, .14)], "cut", 9); [s.ball(p + Vector((r.uniform(-.1, .1), r.uniform(-.1, .1), .2)), .055, "cloth", 6, 4, (RED, CREAM, OCHRE)[j % 3]) for j in range(5)]


@model
def memorial_dark(s):
    """Denkmal eines Zorns: gespaltener Fels, in dem es noch glimmt, von Ketten gehalten."""
    r = rng(42); plinth(s, r, True)
    for m in (-1, 1):
        for k in range(4): w = .52 - k * .09; s.box((m * (.27 + .05 * k), r.uniform(-.03, .03), 1.45 + k * .44), (w, .66 - k * .1, .5), "rock", T(m * .08 * k) @ Y(m * .1), .07, .09, shade=(.42, .38, .42), seed=k * 5 + m)
        s.lathe((m * .47, 0, 3.1), [(.1, -.06), (.08, .1), (0, .42)], "rock", 6, (.4, .36, .4))
    s.line([(.0, -.08, 1.28), (.07, -.1, 1.6), (-.06, -.1, 1.95), (.06, -.08, 2.3), (-.03, -.05, 2.65), (.02, 0, 3.0)], .085, "ember", 6, .04); s.ball((0, 0, 1.32), .2, "ember", 9, 6, (1, 1, 1), .6)
    for z in (1.66, 2.24):
        for k in range(18): a = k / 18 * math.tau; s.box((math.cos(a) * .72, math.sin(a) * .47, z + .05 * math.sin(a * 2)), (.17, .07, .09) if k % 2 else (.17, .1, .05), "metal", T(a + math.pi / 2), .02)
    for p in around(4, 1.18, .3, .5): s.lathe(p, [(.13, 0), (.09, .1), (.08, .34), (.19, .42), (.17, .48), (0, .44)], "metal", 8); s.ball(p + Vector((0, 0, .54)), .1, "ember", 7, 5, (1, 1, 1), 1.5)


@model
def memorial_beast(s):
    """Denkmal der Kreatur: sitzendes Götterwesen mit Kranz."""
    r = rng(43); plinth(s, r); beast(s, (0, 0, 1.25), 1.15, "marble")
    for k in range(22): a = k / 22 * math.tau; s.box((math.cos(a) * .82, math.sin(a) * .82, .4), (.2, .09, .12), "cloth", T(a + 1.2) @ X(.5), .03, shade=(.30 + .1 * (k % 2), .56, .28), seed=k)
    for k in range(7): a = k / 7 * math.tau; s.ball((math.cos(a) * .86, math.sin(a) * .86, .47), .07, "cloth", 7, 5, (RED, CREAM, OCHRE)[k % 3])


for name, fn in MADE.items():
    if ONLY and name not in ONLY: continue
    s = Shape()
    fn(s)
    if name in DETAILS:
        DETAILS[name](s)
    if name in WORKSHOPS:
        WORKSHOPS[name](s)
    keep_bounds(s, name)
    if name in LODGE_BOUNDS:
        lodge_bounds(s, name)
    s.save(name)
