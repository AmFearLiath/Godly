"""Göttersaal: Terrasse über den Wolken mit Weltenbecken, Schicksalsfenster, Himmelstreppe, Seelenwaage und Podest.
Aufruf: blender -b -P art/saal.py -- <Zielordner> [name …]. Eigene Modelle; vorn ist -Y, Maße in Metern."""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import form
from form import Shape

ONLY = sys.argv[sys.argv.index("--") + 2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
T = lambda a: Matrix.Rotation(a, 3, "Z"); X = lambda a: Matrix.Rotation(a, 3, "X"); Y = lambda a: Matrix.Rotation(a, 3, "Y")
MADE = {}


def save(s, name):
    """Wie Shape.save, nur mit weichen Rundungen: Kanten flacher als 38 Grad werden verschliffen."""
    keep = bpy.ops.export_scene.gltf
    def smooth(**kw):
        o = bpy.context.view_layer.objects.active; bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4); bm.to_mesh(o.data); bm.free()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38)); return keep(**kw)
    form.bpy = type("B", (), {"data": bpy.data, "context": bpy.context, "ops": type("O", (), {"export_scene": type("E", (), {"gltf": staticmethod(smooth)})})})
    s.save(name)


def curve(pts, n=8):
    """Weiche Linie durch gegebene Punkte (Catmull-Rom)."""
    p = [Vector(q) for q in pts]; p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]; out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n; a, b, c, d = p[i - 1:i + 3]; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-2]]


def model(fn):
    MADE[fn.__name__] = fn
    return fn


def rng(n): return random.Random(n)
def light(r, lo=.88): g = r.uniform(lo, 1.0); return (g, g * .985, g * .955)
def ring(n, r, z=0., off=0.): return [Vector((math.cos((k + off) / n * math.tau) * r, math.sin((k + off) / n * math.tau) * r, z)) for k in range(n)]


@model
def boden(s):
    """Ein Feld der Terrasse, 11 m breit, 9 m tief: Rautenplatten, Goldbänder, geschwungene Stufe nach hinten."""
    r = rng(1)
    for i in range(10):
        for j in range(8):
            x = -5.5 + (i + .5) * 1.1; y = -5.2 + (j + .5) * 1.1
            s.box((x, y, -.11), (1.07, 1.07, .22), "marble", bevel=.02, rough=.004, shade=light(r, .8 if (i + j) % 2 else .94), seed=i * 9 + j)
    for y in (-4.12, 2.48): s.box((0, y, .004), (11, .09, .03), "brass", bevel=.008)
    for x in (-5.5, 5.5): s.box((x, -.8, .003), (.09, 8.8, .03), "brass", bevel=.008)
    s.box((0, 3.75, .1), (11, .62, .24), "marble", bevel=.04, rough=.01, shade=(.93, .92, .9)); s.box((0, 3.42, .13), (11, .05, .06), "brass", bevel=.01)


@model
def vorplatz(s):
    """Schlichtes Feld vor der Terrasse, 11 m breit, 6,6 m tief."""
    r = rng(12)
    for i in range(10):
        for j in range(6): s.box((-4.95 + i * 1.1, -2.75 + j * 1.1, -.11), (1.07, 1.07, .22), "marble", bevel=.02, shade=light(r, .8 if (i + j) % 2 else .94), seed=i * 9 + j)
    for x in (-5.5, 5.5): s.box((x, 0, .003), (.09, 6.6, .03), "brass", bevel=.008)


@model
def brüstung(s):
    """Geländer dahinter, 11 m, mit Balustern und Blumenkapitellen."""
    r = rng(2); y = 3.8
    s.box((0, y, .3), (11, .42, .2), "marble", bevel=.03, rough=.01); s.box((0, y, 1.2), (11, .46, .17), "marble", bevel=.05, rough=.01); s.box((0, y - .24, 1.2), (11, .03, .05), "brass", bevel=.008)
    for k in range(22):
        x = -5.25 + k * .5
        s.lathe((x, y, .4), [(.13, 0), (.13, .05), (.065, .1), (.075, .16), (.135, .3), (.12, .4), (.06, .52), (.055, .58), (.12, .64), (.12, .72)], "marble", 10, light(r))


@model
def säule(s):
    """Kannelierte Säule, 7,4 m, mit Goldringen und Voluten."""
    n = 20
    s.box((0, 0, .14), (1.5, 1.5, .28), "marble", bevel=.05, rough=.01); s.lathe((0, 0, .28), [(.72, 0), (.74, .1), (.66, .2), (.62, .24), (.66, .32), (.58, .42)], "marble", 24)
    for k in range(n):
        a = k / n * math.tau; p = lambda z, q: Vector((math.cos(a) * q, math.sin(a) * q, z))
        s.line([p(.7, .5), p(2.6, .49), p(5.0, .455), p(6.4, .42)], .095, "marble", 6, .08)
    s.lathe((0, 0, .7), [(.47, 0), (.46, 1.9), (.43, 4.2), (.40, 5.8)], "marble", 24, (.74, .73, .72))
    for z, q in ((.72, .6), (6.32, .53)): s.lathe((0, 0, z), [(q - .04, -.05), (q + .03, 0), (q - .04, .05)], "brass", 24)
    for m in (-1, 1):
        for d in (-1, 1): s.spiral((.52 * m, .5 * d, 6.72), .27, w=.075)
        s.rod((.52 * m, -.5, 6.72), (.52 * m, .5, 6.72), .2, "marble", "marble", 14)
    s.lathe((0, 0, 6.4), [(.44, 0), (.56, .16), (.6, .32), (.4, .4)], "marble", 24); s.box((0, 0, 7.12), (1.42, 1.3, .22), "marble", bevel=.05, rough=.01); s.box((0, 0, 7.0), (1.3, 1.18, .05), "brass", bevel=.01)
    s.lathe((0, 0, 7.23), [(.5, 0), (.56, .1), (.3, .2), (.24, .34), (.62, .56), (.66, .66), (.5, .6), (0, .52)], "brass", 20)


@model
def becken(s):
    """Weltenbecken, Innenradius 2,5 m: Die Insel liegt auf Höhe 1,0."""
    r = rng(4)
    s.lathe((0, 0, 0), [(1.7, 0), (1.74, .14), (1.5, .22), (1.18, .34), (1.1, .46), (1.42, .6), (2.3, .78), (2.86, .98), (2.92, 1.1), (2.82, 1.17), (2.62, 1.17), (2.56, 1.1), (2.54, .9), (0, .82)], "marble", 56)
    for z, a, b in ((.2, 1.56, 1.6), (.53, 1.2, 1.25)): s.lathe((0, 0, z), [(a - .1, -.05), (b, 0), (a - .1, .05)], "brass", 48)
    s.lathe((0, 0, 1.14), [(2.95, -.05), (2.99, .0), (2.95, .06), (2.9, .06)], "brass", 64); s.lathe((0, 0, 1.17), [(2.68, 0), (2.64, .03), (2.55, .03), (2.52, -.02)], "brass", 64)
    for k, p in enumerate(ring(24, 2.78, 1.175)):
        s.lathe(p, [(.0, .0), (.062, .012), (.045, .03), (0, .036)], "glowing" if k % 6 else "ember", 6, (.7, .85, 1))
    for p in ring(8, 1.98, .62, .5):
        q = math.atan2(p.y, p.x); d = Vector((math.cos(q), math.sin(q), 0))
        s.line(curve([Vector((d.x * 1.62, d.y * 1.62, .04)), d * 2.06 + Vector((0, 0, .3)), d * 2.0 + Vector((0, 0, .58)), d * 2.52 + Vector((0, 0, .9))], 5), .1, "brass", 8, .05); s.ball(d * 1.66 + Vector((0, 0, .1)), .17, "brass", 10, 6)


@model
def fenster(s):
    """Schicksalsfenster: lichte Öffnung 3,3 × 4,3 m mit Rundbogen; 16 Fassungen sitzen im Rahmen (siehe hall.gd, SOCKETS)."""
    r = rng(5); w, base, spring, R = 1.65, .55, 3.2, 1.65
    s.box((0, 0, .24), (5.3, 1.0, .48), "marble", bevel=.06, rough=.01); s.box((0, -.5, .24), (5.0, .05, .1), "brass", bevel=.01)
    for m in (-1, 1):
        for k in range(4): s.box(((w + .34) * m, 0, base + .33 + k * .665), (.7, .56, .65), "marble", bevel=.035, rough=.01, shade=light(r), seed=k)
        s.lathe(((w + .86) * m, -.05, .48), [(.24, 0), (.24, .1), (.16, .16), (.15, 2.5), (.23, 2.6), (.26, 2.74)], "marble", 16); s.lathe(((w + .86) * m, -.05, 3.22), [(.28, 0), (.28, .1), (.12, .2), (.2, .42), (0, .74)], "brass", 12)
    for k in range(13):
        a = math.pi * (k + .5) / 13; s.box((math.cos(a) * (R + .34), 0, spring + math.sin(a) * (R + .34)), (.7, .58, .5), "marble", Y(-a), .035, .01, shade=light(r), seed=k + 9)
    rim = [(-w, -.3, base - .06)] + [(-w, -.3, z) for z in (1.2, 2.2)] + [(math.cos(a) * w, -.3, spring + math.sin(a) * w) for a in [math.pi - math.pi * k / 24 for k in range(25)]] + [(w, -.3, z) for z in (2.2, 1.2, base - .06)]
    s.line(rim, .06, "brass", 8); s.line([(x * 1.42, -.3, z if z <= spring else spring + (z - spring) * 1.42) for x, _, z in rim], .05, "brass", 8); s.box((0, -.3, base - .08), (3.36, .14, .1), "brass", bevel=.02)
    s.lathe((0, -.12, spring + R + .72), [(.0, -.2), (.3, 0), (.0, .5)], "glowing", 6, (.7, .85, 1)); s.line([(math.cos(a) * .52, -.12, spring + R + .82 + math.sin(a) * .5) for a in [math.tau * k / 24 for k in range(25)]], .045, "brass", 7)


def _stufe(s, i):
    h = .42 + i * .46; r = rng(20 + i)
    s.lathe((0, 0, 0), [(.98, 0), (.98, .1), (.88, .16), (.86, h - .16), (.98, h - .08), (.98, h), (0, h)], "marble", 6, light(r, .92))
    s.lathe((0, 0, h - .05), [(.96, -.03), (1.02, 0), (.96, .03)], "brass", 6); s.lathe((0, 0, .12), [(.96, -.03), (1.02, 0), (.96, .03)], "brass", 6)
    s.lathe((0, 0, h), [(.66, 0), (.62, .02), (.5, .02), (.48, 0)], "brass", 32)


for _i in range(6):
    MADE["stufe%d" % _i] = (lambda i: lambda s: _stufe(s, i))(_i)


@model
def waage(s):
    """Ständer der Seelenwaage; Drehpunkt auf 3,75 m."""
    s.lathe((0, 0, 0), [(1.25, 0), (1.27, .12), (1.05, .2), (.95, .34), (.62, .46), (.4, .62), (.3, .8)], "marble", 32); s.lathe((0, 0, .2), [(1.02, -.03), (1.1, .02), (1.0, .06)], "brass", 32)
    s.lathe((0, 0, .78), [(.32, 0), (.36, .08), (.22, .2), (.16, .5), (.2, .9), (.26, 1.0), (.2, 1.1), (.13, 1.5), (.12, 2.3), (.18, 2.5), (.28, 2.62), (.2, 2.74), (.15, 2.8)], "brass", 20)
    s.lathe((0, 0, 3.75), [(0, -.3), (.24, -.2), (.3, 0), (.24, .2), (0, .3)], "brass", 20)
    s.line([(math.cos(a) * .42, math.sin(a) * .16, 4.42 + math.sin(a) * .02) for a in [math.tau * k / 28 for k in range(29)]], .042, "glowing", 7)
    for m in (-1, 1): s.line(curve([(.12 * m, 0, 3.98), (.3 * m, -.02, 4.12), (.36 * m, -.03, 4.32), (.25 * m, -.04, 4.5)], 5), .07, "ember", 7, .012)


@model
def balken(s):
    """Waagebalken, 5,2 m, um den Nullpunkt drehbar."""
    s.line(curve([(-2.6, 0, .05), (-2.1, 0, .16), (-1.2, 0, .02), (0, 0, .1), (1.2, 0, .02), (2.1, 0, .16), (2.6, 0, .05)]), .085, "brass", 10)
    for m in (-1, 1):
        s.ball((2.6 * m, 0, .05), .13, "brass", 12, 8); s.spiral((2.12 * m, -.03, .32), .17, w=.05); s.line(curve([(.3 * m, 0, -.06), (.9 * m, 0, -.3), (1.5 * m, 0, -.02)]), .045, "brass", 7)
    s.lathe((0, 0, 0), [(0, -.2), (.2, -.1), (.2, .1), (0, .2)], "glowing", 12, (.7, .85, 1))


def _schale(s, good):
    for p in ring(3, .82, -1.42, .25): s.line([(0, 0, -.05), p], .018, "brass", 5)
    s.lathe((0, 0, -1.72), [(.0, 0), (.42, .05), (.74, .18), (.9, .32), (.94, .34), (.88, .36), (.7, .24), (0, .12)], "brass", 32); r = rng(7 if good else 8)
    if good:
        for k in range(26):
            a = k * 2.4; q = .06 + .026 * k; p = Vector((math.cos(a) * q, math.sin(a) * q, -1.36 + .42 * (1 - (q / .75) ** 2)))
            for j in range(5): b = j / 5 * math.tau; s.lathe(p + Vector((math.cos(b) * .085, math.sin(b) * .085, .05)), [(0, -.02), (.08, .025), (0, .05)], "paper", 6, ((1, .93, .82), (1, .74, .8), (.86, .8, 1))[k % 3])
            s.ball(p + Vector((0, 0, .08)), .035, "brass", 6, 4)
        s.line([(math.cos(a) * .3, math.sin(a) * .3, -.72) for a in [math.tau * k / 24 for k in range(25)]], .04, "glowing", 7)
    else:
        for k in range(20): a = k * 2.4; q = .12 + .033 * k; s.box((math.cos(a) * q, math.sin(a) * q, -1.4 + .40 * (1 - (q / .75) ** 2)), (.22, .2, .18), "ember" if k % 3 == 0 else "rock", T(a) @ X(a), .03, .05, shade=(.35, .3, .3) if k % 3 else (1, 1, 1), seed=k)
        for k in range(7): a = k * 2.4; q = .1 + .06 * k; s.lathe((math.cos(a) * q, math.sin(a) * q, -1.12), [(.07, 0), (.1, .1), (.05, .3), (0, .5 + .04 * (k % 3))], "ember", 6)
        for m in (-1, 1): s.line([(.12 * m, 0, -1.3), (.34 * m, 0, -1.12), (.44 * m, 0, -.86), (.3 * m, 0, -.62)], .085, "rock", 8, .012)


MADE["schale_gut"] = lambda s: _schale(s, True)
MADE["schale_böse"] = lambda s: _schale(s, False)


@model
def podest(s):
    """Bühne des Tiers, Standfläche auf 0,5 m, Radius 2,1 m."""
    s.lathe((0, 0, 0), [(2.7, 0), (2.7, .2), (2.62, .24), (2.3, .24), (2.3, .46), (2.24, .5), (0, .5)], "marble", 48)
    for z, q in ((.22, 2.68), (.47, 2.28)): s.lathe((0, 0, z), [(q - .02, -.03), (q + .04, 0), (q - .02, .03)], "brass", 48)
    s.lathe((0, 0, .5), [(1.94, 0), (1.92, .014), (1.8, .014), (1.78, 0)], "brass", 48)
    for k, p in enumerate(ring(12, 2.48, .25)): s.lathe(p, [(0, 0), (.055, .02), (0, .05)], "glowing" if k % 2 else "ember", 6, (.7, .85, 1))


TILT = math.radians(38)
def lie(x, v, w): return Vector((x, v * math.sin(TILT) - w * math.cos(TILT), 2.35 + v * math.cos(TILT) + w * math.sin(TILT)))
def swell(x): return .02 + .30 * math.sin(min(abs(x) / 2.62, 1) ** .55 * math.pi * .86) ** 1.0


@model
def buch(s):
    """Buch der Erinnerung: aufgeschlagen auf 5,5 × 3,5 m, um 38 Grad geneigt, Mitte auf 2,35 m (siehe hall.gd, LEAF)."""
    r = rng(21); H = 1.72; L = Matrix.Rotation(TILT - math.pi / 2, 3, "X").inverted()
    turn = Matrix((lie(1, 0, 0) - lie(0, 0, 0), lie(0, 1, 0) - lie(0, 0, 0), lie(0, 0, 1) - lie(0, 0, 0))).transposed()
    for m in (-1, 1):
        s.box(lie(1.43 * m, 0, -.13), (2.86, 3.68, .1), "leather", turn, .03, .004, shade=(.62, .2, .22) if m < 0 else (.58, .18, .2), seed=3 + m)
        for q in (-1, 1):
            s.box(lie(2.62 * m, 1.6 * q, -.115), (.52, .52, .14), "brass", turn, .04); s.lathe(lie(2.62 * m, 1.6 * q, -.05), [(.1, 0), (.07, .06), (0, .09)], "ember", 8)
        s.box(lie(2.87 * m, 0, -.1), (.1, .7, .16), "brass", turn, .03)
        n = 26
        for lay in range(5):                                            # Blattlagen, jede ein wenig kürzer
            top = 1 - lay * .17; far = 2.62 + lay * .025
            # Unter dem Deckblatt sieht die Kamera nur die äußeren Blattkanten.
            for k in range(0 if lay == 0 else n-2, n):
                a, b = far * k / n, far * (k + 1) / n; z = lambda x: swell(x) * top + .0
                g = lambda x: 1.0 if lay == 0 else .7
                pts = [lie(a * m, -H, z(a)), lie(b * m, -H, z(b)), lie(b * m, H, z(b)), lie(a * m, H, z(a))]; t = (1, .955, .86) if lay == 0 else (.93, .86, .72)
                s.face(pts if m > 0 else pts[::-1], "paper", [Vector((p.x * .22 + 3, i // 2 * .7)) for i, p in enumerate(pts)] if m > 0 else [Vector((p.x * .22 + 3, i // 2 * .7)) for i, p in enumerate(pts[::-1])], tuple(c * g((a + b) / 2) for c in t), 1.0)
        for lay in range(9):                                            # Schnitt vorn, unten und oben
            w0, w1 = -.08 + lay * .03, -.08 + (lay + .82) * .03; e = 2.62 + .012 * (lay % 3); c = (.98 - .07 * (lay % 2), .88 - .07 * (lay % 2), .70)
            pts = [lie(e * m, -H, w0), lie(e * m, H, w0), lie(e * m, H, w1), lie(e * m, -H, w1)]; s.face(pts if m > 0 else pts[::-1], "paper", [Vector((0, 0)), Vector((2, 0)), Vector((2, .1)), Vector((0, .1))], c, .9)
        for q in (-1, 1):
            for k in range(n):
                a, b = 2.62 * k / n, 2.62 * (k + 1) / n; pts = [lie(a * m, H * q, -.08), lie(b * m, H * q, -.08), lie(b * m, H * q, swell(b)), lie(a * m, H * q, swell(a))]
                s.face(pts if (m * q) < 0 else pts[::-1], "paper", [Vector((0, 0)), Vector((.2, 0)), Vector((.2, .2)), Vector((0, .2))], (.92, .82, .66), .85)
    s.rod(lie(0, -1.86, -.16), lie(0, 1.86, -.16), .13, "leather", "leather", 12)
    band = [lie(x, v, swell(x + .13) + .02) for x, v in ((.10, 1.74), (.09, 1.2), (.05, .6), (.05, 0), (.07, -.6), (.10, -1.2), (.16, -1.76))] + [ lie(.22, -2.05, -.05), lie(.34, -2.3, -.42)]
    s.cloth([(a, b, b + Vector((.13, 0, 0)), a + Vector((.13, 0, 0))) for a, b in zip(band, band[1:])], (.80, .12, .16))
    for m in (-1, 1):                                                   # Pult
        s.line(curve([lie(1.7 * m, -1.75, -.25), lie(1.75 * m, -.4, -.5), Vector((1.2 * m, .3, 1.3)), Vector((.55 * m, .2, .62))], 6), .13, "brass", 10, .09); s.spiral(lie(1.72 * m, -1.98, -.25), .22, w=.06)
    # Geprägter Beschlag an der Bindung, abseits der beschriebenen Blätter.
    for q in (-1, 1):
        for i in range(7):
            v = .17 * i
            s.box(lie(q * .067, 1.56 - v, .134), (.026, .119, .018), "brass", turn, .006)
            s.box(lie(q * .067, v - 1.56, .134), (.026, .119, .018), "brass", turn, .006)
    s.box(lie(0, 0, -.28), (4.4, 3.0, .18), "marble", turn, .05, .01); s.box(lie(0, -1.9, -.12), (4.6, .16, .34), "brass", turn, .05)
    s.lathe((0, .2, 0), [(1.25, 0), (1.25, .16), (1.1, .22), (.62, .3), (.46, .46), (.42, 1.1), (.6, 1.5), (.95, 1.75)], "marble", 32); s.lathe((0, .2, .24), [(1.08, 0), (1.12, .04), (1.08, .08)], "brass", 32)


@model
def lesepult(s):
    """Rund um das Buch: Kerzenständer, Bücherstapel, Schriftrollen und die Feder, die von selbst schreibt."""
    # Intarsien an den beiden Seiten des Lesepults als Sockel für die Reliefs.
    turn = Matrix((lie(1, 0, 0) - lie(0, 0, 0), lie(0, 1, 0) - lie(0, 0, 0), lie(0, 0, 1) - lie(0, 0, 0))).transposed()
    for m in (-1, 1):
        s.box(lie(3.09*m, .27, -.082), (.696, 2.64, .188), "leather", turn, .044, shade=(.23, .15, .12))
        for side in (-1, 1):
            s.box(lie(3.09*m + side*.33, .27, .02), (.036, 2.58, .04), "brass", turn, .011)
        for j in range(6):
            s.box(lie(3.09*m, 1.505 - j*.49, .03), (.64, .027, .046), "brass", turn, .008)
        for i in range(3):
            s.box(lie(3.09*m, 1.61, .018), (.36 - i*.085, .36 - i*.085, .03), "brass" if i != 1 else "leather", turn @ T(math.pi*.25), .01)
    r = rng(22); tone = ((.72, .22, .2), (.2, .34, .62), (.22, .48, .34), (.62, .44, .16), (.45, .24, .5), (.82, .74, .6))
    for m in (-1, 1):
        at = Vector((3.62 * m, -.5, 0)); s.lathe(at, [(.42, 0), (.44, .06), (.2, .14), (.07, .3), (.06, 1.2), (.13, 1.3), (.06, 1.4), (.055, 2.3), (.3, 2.46), (.34, 2.54), (.1, 2.5)], "brass", 18)
        for k, p in enumerate(ring(3, .2, 2.5, .2)):
            h = .34 + .14 * k; s.lathe(at + p, [(.075, 0), (.072, h), (.03, h + .02)], "paper", 10, (1, .94, .82)); s.lathe(at + p + Vector((0, 0, h + .02)), [(.02, 0), (.05, .07), (0, .24)], "ember", 8)
        for k in range(7):
            w = r.uniform(.72, .95); d = r.uniform(.5, .66); h = r.uniform(.13, .2); z = .0 + sum([.17] * k); t = T(r.uniform(-.35, .35) + .3 * m); c = tone[(k + (m > 0) * 2) % 6]; o = Vector((3.35 * m + r.uniform(-.05, .05), -2.0, z + h / 2))
            s.box(o, (w, d, h), "leather", t, .025, shade=c, seed=k); s.box(o + t @ Vector((0, -.03, 0)), (w - .06, d, h * .62), "paper", t, .01, shade=(.98, .9, .74)); s.box(o + t @ Vector((-w * .3, .0, 0)), (.05, d + .01, h + .012), "brass", t, .006)
        for k in range(5):
            a = T(.2 * k - .4 + .5 * m); p = Vector((2.75 * m, -2.75 - .02 * k, .11 + .19 * (k // 3))) + a @ Vector((0, .24 * (k % 3) - .2, 0)); q = a @ Vector((.52, 0, 0)); s.rod(p - q, p + q, .1, "paper", "paper", 12); s.rod(p - q * .16, p + q * .16, .108, "cloth", None, 12)
            for e in (-1, 1): s.ball(p + q * 1.04 * e, .06, "brass", 8, 5)


@model
def feder(s):
    """Schreibfeder, 1,3 m, Spitze im Nullpunkt, zeigt nach oben."""
    pts = curve([(0, 0, 0), (.025, .02, .26), (.07, .04, .62), (.15, .02, .96), (.32, 0, 1.35)], 8)
    s.line(pts, .015, "brass", 7, .004)
    s.lathe((0, 0, 0), [(0, 0), (.036, .107), (.023, .16), (.029, .19), (.019, .218)], "brass", 9)
    s.ball((0, -.031, .105), .009, "leather", 8, 5)
    for i in (6, 8, 10): s.ball(pts[i], .028 if i != 8 else .041, "brass" if i != 8 else "glowing", 10, 6)
    for m in (-1, 1):
        def edge(i, ratio=1):
            u = (i - 9) / (len(pts) - 10)
            wide = (.216 if m < 0 else .148) * math.sin(u * math.pi) ** .68
            if i in (12, 16, 23, 24, 28) and (i+m) % 3: wide *= .62
            return pts[i] + Vector((m*wide, -.021 + .042*m, wide*.44)) * ratio
        for i in range(9, len(pts)-1):
            t = (i-9) / (len(pts)-10)
            ink = (.021 + .068*t, .085 + .48*t, .195 + .62*t) if m < 0 else (.064, .22+.46*t, .38+.41*t)
            s.cloth([(pts[i], pts[i+1], edge(i+1), edge(i))], ink, "cloth", .003)
            if i % 3 == 1: s.line([pts[i]+Vector((0,-.013,0)), edge(i,.90)+Vector((0,-.013,0))], .004, "brass", 4, .001)
            if i > 24 or i in (13,14): s.line([edge(i),edge(i+1)], .006, "brass", 5, .003)


for name, fn in MADE.items():
    if ONLY and name not in ONLY: continue
    s = Shape(); fn(s)
    save(s, name.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue"))
