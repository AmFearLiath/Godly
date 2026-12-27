"""Vorräte und Steinbruch: Werkstein, Stamm, Sack, Steinstapel, Schutthaufen, Kran.
Aufruf: blender -b -P art/vorrat.py -- <Zielordner>. Eigene Modelle, ohne fremde Vorlagen."""
import bpy, math, random, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape

bpy.ops.wm.read_factory_settings(use_empty=True)
# Farben höchstens 1: glTF speichert sie als Ganzzahl, größere Werte laufen über.
rnd = random.Random(4); T = lambda a: Matrix.Rotation(a, 3, "Z")
light = lambda: (lambda g: (g, g * .985, g * .95))(rnd.uniform(.84, 1.0))

s = Shape(); s.box((0, 0, .24), (.86, .52, .46), "cut", bevel=.035, rough=.03, shade=light(), seed=3); s.save("block")
s = Shape(); s.rod((-1.1, 0, .17), (1.1, 0, .17), .17, "bark", "wood", 9, .15); s.save("trunk")

# Sack: gestauchte Kugel mit zugebundenem Zipfel
s = Shape(); N, M = 12, 8
def sack(i, j):
    t = j / M; a = i / N * math.tau; z = t * .62; r = .30 * math.sin(min(1, t * 1.12) * math.pi) ** .55 if t < .84 else (.075 if t < .92 else .13); r *= 1 + .07 * math.sin(a * 3 + t * 4); r = max(r, .02 if j else .0)
    return Vector((math.cos(a) * r * 1.1, math.sin(a) * r * .9, z))
for j in range(M):
    for i in range(N): s.face([sack(i, j), sack(i + 1, j), sack(i + 1, j + 1), sack(i, j + 1)], "cloth", [Vector((x / N * 2, y / M * .9)) for x, y in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))], (.86, .68, .45), .75 + .25 * j / M)
s.save("sack", True)

s = Shape(); k = 0
for z, row in enumerate([(4, 3), (4, 2), (2, 2)]):
    for x in range(row[0]):
        for y in range(row[1]):
            k += 1; s.box(((x - (row[0] - 1) / 2) * .92 + rnd.uniform(-.04, .04), (y - (row[1] - 1) / 2) * .6 + rnd.uniform(-.04, .04), .24 + z * .48), (.86, .52, .46), "cut", T(rnd.uniform(-.07, .07)), .035, .03, shade=light(), seed=k)
s.save("blockpile")

s = Shape()
for k in range(34):
    a = rnd.random() * math.tau; d = rnd.random() ** .7 * 1.7; g = rnd.uniform(.22, .55); h = max(0, .62 - d * .42)
    s.box((math.cos(a) * d, math.sin(a) * d * .8, h * rnd.uniform(.4, 1) + g * .25), (g, g * rnd.uniform(.7, 1), g * rnd.uniform(.6, .9)), "rock", Matrix.Rotation(rnd.random() * 3, 3, Vector((rnd.random(), rnd.random(), rnd.random() + .1))), g * .16, .05, .7, (1, .98, .93), k)
s.save("rubble")

# Kran: Dreibein mit Ausleger, Tretrad und hängendem Block
s = Shape(); top = Vector((0, 0, 4.6))
for a in (math.pi, math.pi / 2.6, -math.pi / 2.6): s.rod((math.cos(a) * 1.7, math.sin(a) * 1.5, 0), top, .13, "wood", "wood")
s.rod((-1.5, 0, 3.7), (2.7, 0, 5.5), .12, "wood", "wood"); s.rod((-.85, 0, 2.3), (.45, 1.0, 2.5), .06, "wood"); s.rod((-.85, 0, 2.3), (.45, -1.0, 2.5), .06, "wood")
W = Vector((-1.15, 0, 1.25)); R = 1.05
for y in (-.32, .32):
    for t in range(14):
        a, b = t / 14 * math.tau, (t + 1) / 14 * math.tau; s.rod(W + Vector((math.cos(a) * R, y, math.sin(a) * R)), W + Vector((math.cos(b) * R, y, math.sin(b) * R)), .055, "wood", sides=5)
    for t in range(4):
        a = t / 4 * math.pi; s.rod(W + Vector((math.cos(a) * R, y, math.sin(a) * R)), W - Vector((math.cos(a) * R, -y, math.sin(a) * R)), .04, "wood", sides=5)
for t in range(14):
    a = t / 14 * math.tau; s.box(W + Vector((math.cos(a) * R, 0, math.sin(a) * R)), (.05, .66, .2), "wood", Matrix.Rotation(-a, 3, "Y"), .01)
s.rod(W + Vector((0, -.6, 0)), W + Vector((0, .6, 0)), .09, "wood", "wood"); s.rod(W + Vector((0, 0, .1)), (-1.35, 0, 3.75), .022, "cloth", sides=4); s.rod((-1.35, 0, 3.8), (2.6, 0, 5.52), .022, "cloth", sides=4); s.rod((2.6, 0, 5.45), (2.6, 0, 2.35), .022, "cloth", sides=4)
s.box((2.6, 0, 2.05), (.86, .52, .46), "cut", T(.4), .035, .03, shade=(1, .98, .94), seed=9)
for y in (-.27, .27): s.rod((2.6, 0, 2.6), (2.6 + y * .9, y * .55, 2.27), .02, "cloth", sides=4)
s.save("crane")
