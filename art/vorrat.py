"""Vorräte und Steinbruch: Werkstein, Stamm, Sack, Steinstapel, Schutthaufen, Kran.
Aufruf: blender -b -P art/vorrat.py -- <Zielordner>. Eigene Modelle, ohne fremde Vorlagen."""
import bpy, math, random, sys
from mathutils import Vector, Matrix, noise

OUT = sys.argv[sys.argv.index("--") + 1]


class Shape:
    """Sammelt Flächen mit Material, UV und Verschattung (Vertexfarbe, Alpha = Umgebungslicht)."""
    def __init__(self): self.v, self.f, self.m, self.uv, self.c, self.names = [], [], [], [], [], []

    def mat(self, name):
        if name not in self.names: self.names.append(name)
        return self.names.index(name)

    def face(self, pts, mat, uv, shade=(1, 1, 1), ao=None):
        a = len(self.v); self.v += pts; self.f.append(list(range(a, a + len(pts)))); self.m.append(self.mat(mat)); self.uv += uv
        for i, p in enumerate(pts):
            k = min(1.0, 0.55 + p.z * 0.55) if ao is None else ao
            self.c.append((*shade, k))

    def box(self, at, size, mat, turn=Matrix(), bevel=0.05, rough=0.0, scale=0.5, shade=(1, 1, 1), seed=0):
        """Abgekanteter Quader; `rough` verbeult die Ecken wie grob behauenen Stein."""
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2; b = min(bevel, hx * .6, hy * .6, hz * .6); off = Vector((seed * .37 % 1, seed * .71 % 1))
        def bump(p): return p + Vector([noise.noise(p * 2.1 + Vector((seed, k * 9, 3))) * rough for k in range(3)]) if rough else p
        def put(pts):
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0]); ax = max(range(3), key=lambda k: abs(n[k])); u, w = [(1, 2), (0, 2), (0, 1)][ax]
            self.face([turn @ bump(p) + Vector(at) for p in pts], mat, [Vector((p[u] * scale + off.x, p[w] * scale + off.y)) for p in pts], shade)
        c = lambda sx, sy, sz, ax: Vector((sx * (hx - (0 if ax == 0 else b)), sy * (hy - (0 if ax == 1 else b)), sz * (hz - (0 if ax == 2 else b))))
        S = (-1, 1)
        for ax in range(3):
            for s in S:
                q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; o = []
                for i, j in q:
                    e = [i, j]; e.insert(ax, s); o.append(c(*e, ax))
                put(o if (s > 0) == (ax != 1) else o[::-1])
        for ax in range(3):                       # Kanten
            o1, o2 = [k for k in range(3) if k != ax]
            for i in S:
                for j in S:
                    p = []
                    for t, side in ((-1, o1), (1, o1), (1, o2), (-1, o2)):
                        e = [0, 0, 0]; e[ax] = t; e[o1] = i; e[o2] = j; p.append(c(*e, side))
                    n = (p[1] - p[0]).cross(p[2] - p[0]); d = Vector([0 if k == ax else (i if k == o1 else j) for k in range(3)]); put(p if n.dot(d) > 0 else p[::-1])
        for i in S:                               # Ecken
            for j in S:
                for k in S:
                    p = [c(i, j, k, a) for a in range(3)]; n = (p[1] - p[0]).cross(p[2] - p[0]); put(p if n.dot(Vector((i, j, k))) > 0 else p[::-1])

    def rod(self, a, b, r, mat, end=None, sides=8, r2=None, scale=.6):
        """Runder Stab von a nach b, wahlweise mit Stirnflächen aus anderem Material."""
        a, b = Vector(a), Vector(b); d = (b - a); l = d.length; q = d.to_track_quat('Z', 'Y').to_matrix(); r2 = r if r2 is None else r2
        ring = lambda o, rr: [o + q @ Vector((math.cos(t * math.tau / sides) * rr, math.sin(t * math.tau / sides) * rr, 0)) for t in range(sides + 1)]
        A, B = ring(a, r), ring(b, r2)
        for t in range(sides): self.face([A[t], A[t + 1], B[t + 1], B[t]], mat, [Vector((t / sides * 1.2, 0)), Vector(((t + 1) / sides * 1.2, 0)), Vector(((t + 1) / sides * 1.2, l * scale)), Vector((t / sides * 1.2, l * scale))])
        if end:
            uv = [Vector((.5 + math.cos(t * math.tau / sides) * .2, .5 + math.sin(t * math.tau / sides) * .2)) for t in range(sides)]
            self.face(B[:-1], end, uv, (1, .93, .82)); self.face(A[:-1][::-1], end, uv[::-1], (1, .93, .82))

    def save(self, name, smooth=False):
        me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in self.v], [], self.f)
        for m in self.names: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.polygons.foreach_set("material_index", self.m); me.polygons.foreach_set("use_smooth", [smooth] * len(self.f))
        me.uv_layers.new(name="UVMap"); me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        uv, col = me.uv_layers["UVMap"], me.color_attributes["Color"]   # erst jetzt holen: Anlegen verschiebt ältere Ebenen im Speicher
        for l in me.loops: uv.data[l.index].uv = self.uv[l.vertex_index]; col.data[l.index].color = self.c[l.vertex_index]
        me.color_attributes.active_color = col; o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        if smooth:
            import bmesh
            bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bm.to_mesh(me); bm.free()
        for x in bpy.data.objects: x.select_set(x == o)
        bpy.context.view_layer.objects.active = o
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", use_selection=True, export_format="GLB", export_yup=True, export_attributes=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        print(name, len(self.f), "Flächen"); bpy.data.objects.remove(o)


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
