"""Baukasten für eigene Kleinmodelle in Blender: Flächen mit Material, UV und Verschattung."""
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

    # ---------------------------------------------------------------- Zusammengesetztes
    def lathe(self, at, prof, mat, sides=12, shade=(1, 1, 1), ao=1.0, squash=1.0, scale=.6):
        """Drehkörper aus [(Radius, Höhe), ...] von unten nach oben."""
        at = Vector(at); l = 0
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            d = math.hypot(r1 - r0, z1 - z0); m = max(r0, r1, .05) * math.tau * scale
            for i in range(sides):
                a, b = i / sides * math.tau, (i + 1) / sides * math.tau; P = lambda r, z, t: at + Vector((math.cos(t) * r, math.sin(t) * r * squash, z))
                pts = [P(r0, z0, a), P(r0, z0, b), P(r1, z1, b), P(r1, z1, a)]; uv = [Vector((i / sides * m, l * scale)), Vector(((i + 1) / sides * m, l * scale)), Vector(((i + 1) / sides * m, (l + d) * scale)), Vector((i / sides * m, (l + d) * scale))]
                if r0 < 1e-4: pts, uv = pts[1:], uv[1:]
                elif r1 < 1e-4: pts, uv = pts[:3], uv[:3]
                self.face(pts, mat, uv, shade, ao)
            l += d

    def ball(self, at, r, mat, sides=12, rows=7, shade=(1, 1, 1), squash=1.0):
        self.lathe((at[0], at[1], at[2]), [(max(math.sin(k / rows * math.pi), 0) * r, -math.cos(k / rows * math.pi) * r * squash) for k in range(rows + 1)], mat, sides, shade)

    def line(self, pts, r, mat, sides=6, r2=None):
        n = len(pts) - 1; r2 = r if r2 is None else r2
        for k in range(n): self.rod(pts[k], pts[k + 1], r + (r2 - r) * k / n, mat, sides=sides, r2=r + (r2 - r) * (k + 1) / n)

    def spiral(self, at, r, mat="brass", turns=2.2, w=.05, face="y", steps=26):
        """Das Zeichen des Gottes: eine Spirale, liegend ("z") oder stehend ("y")."""
        at = Vector(at); p = []
        for k in range(steps + 1):
            t = k / steps; a = t * turns * math.tau; q = r * (.12 + .88 * t); u, v = math.cos(a) * q, math.sin(a) * q; p.append(at + (Vector((u, 0, v)) if face == "y" else Vector((u, v, 0))))
        self.line(p, w * .7, mat, 5, w)

    def cloth(self, quads, shade, mat="cloth", thick=.02):
        """Stoffbahn aus Vierecken, von beiden Seiten sichtbar."""
        for q in quads:
            q = [Vector(p) for p in q]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized() * thick; uv = [Vector((0, 0)), Vector(((q[1] - q[0]).length * .6, 0)), Vector(((q[2] - q[3]).length * .6, (q[3] - q[0]).length * .6)), Vector((0, (q[3] - q[0]).length * .6))]
            self.face([p + n for p in q], mat, uv, shade, .95); self.face([p - n for p in q[::-1]], mat, uv[::-1], shade, .8)

    def straw(self, rnd, n, place, size=.5, shade=(1, .86, .55)):
        """Büschel aus Halmen; `place(k)` liefert Ort und Richtung."""
        for k in range(n):
            p, d = place(k); p, d = Vector(p), Vector(d).normalized() * size * rnd.uniform(.7, 1.3); g = rnd.uniform(.8, 1.0); self.rod(p, p + d, .03, "thatch", sides=3, r2=.01)
