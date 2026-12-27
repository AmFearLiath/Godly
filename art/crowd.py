"""Bewohnerfiguren: fügt Körper- und Kleidungsteile zu Mann, Frau und Kind zusammen,
vereinfacht sie in drei Stufen und legt Farbe und Bereich in die Punktfarben.

Aufruf: blender -b --factory-startup -P art/crowd.py -- <Ordner mit body.glb, fit.glb, wander.glb, haar1.glb, haar2.glb>
Ausgabe: art/out/crowd_<figur>.glb mit den Netzen <figur>_0..2. Alpha der Punktfarbe = Bereich / 16.
"""
import bpy, os, sys
import numpy as np

SRC = sys.argv[sys.argv.index("--") + 1]; WHO = sys.argv[sys.argv.index("--") + 2]; HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "out")
SKIN, HAIR_A, HAIR_B, BEARD, DYE1, DYE2, LEATHER, METAL, CLOTH, EYE = range(10)
TONE = {"skin": (SKIN, (.62, .40, .29)), "face": (SKIN, (.62, .40, .29)), "dye1": (DYE1, (.8, .8, .8)), "dye2": (DYE2, (.8, .8, .8)), "leather": (LEATHER, (.20, .115, .06)), "gold": (METAL, (.62, .42, .16)), "metal": (METAL, (.45, .46, .48)), "cloth": (CLOTH, (.40, .33, .24)), "fur": (CLOTH, (.30, .23, .16)), "eye": (EYE, (.75, .73, .70)), "hair": (HAIR_A, (.8, .8, .8))}
# Teil: (Datei, Zielzahl Dreiecke in Stufe 0, 1, 2, Bereich oder None)
FIG = {
    "man": dict(morph={"tuck": 1.0}, parts={"face": ("body", 1500, 260, 60, None), "arms": ("body", 420, 110, 26, None), "hands_skin": ("body", 420, 60, 8, None), "eyes": ("body", 130, 0, 0, None), "brow_1": ("body", 70, 0, 0, HAIR_A), "beard_4": ("body", 420, 60, 0, BEARD), "chest_linen": ("fit", 2100, 420, 90, None), "legs_linen": ("fit", 560, 150, 44, None), "feet_linen": ("fit", 460, 80, 16, None), "hair_1": ("haar1", 620, 110, 26, HAIR_A), "hair_5": ("haar1", 620, 110, 0, HAIR_B)}),
    "woman": dict(morph={"fem": 1.0, "tuck": 1.0}, parts={"face": ("body", 1500, 260, 60, None), "arms": ("body", 420, 110, 26, None), "hands_skin": ("body", 420, 60, 8, None), "eyes": ("body", 130, 0, 0, None), "brow_1": ("body", 70, 0, 0, HAIR_A), "chest_gown": ("fit", 2300, 520, 130, None), "legs_linen": ("fit", 380, 90, 20, None), "feet_linen": ("fit", 420, 70, 12, None), "hair_2": ("haar1", 900, 170, 40, HAIR_A), "hair_16": ("haar2", 900, 170, 0, HAIR_B)}),
    "child": dict(morph={"fem": .5, "tuck": 1.0}, head=1.26, parts={"face": ("body", 1300, 220, 54, None), "arms": ("body", 320, 90, 22, None), "hands_skin": ("body", 320, 50, 6, None), "eyes": ("body", 130, 0, 0, None), "brow_1": ("body", 60, 0, 0, HAIR_A), "chest_vest": ("fit", 1500, 330, 80, None), "legs_linen": ("fit", 420, 110, 34, None), "feet_linen": ("fit", 360, 60, 12, None), "hair_5": ("haar1", 560, 100, 24, HAIR_A), "hair_2": ("haar1", 700, 130, 0, HAIR_B)}),
}
KEEP = {"root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"} | {f"{b}_{s}" for b in ("clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball") for s in "lr"}


def load(name, wanted):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{name}.glb"); new = [o for o in bpy.data.objects if o not in old]; arm = next(o for o in new if o.type == "ARMATURE"); out = {}
    for o in new:
        k = o.name.split(".")[0]
        if o.type == "MESH" and k in wanted: out[k] = o
        elif o.type == "MESH": bpy.data.objects.remove(o)
    return arm, out


def bake(o, fig, region, part=""):
    """Formregler anwenden, Farbe je Werkstoff in die Punktfarben legen."""
    me = o.data; ks = me.shape_keys
    if ks:
        P = np.empty(len(me.vertices) * 3, np.float32); ks.key_blocks[0].data.foreach_get("co", P); base = P.copy()
        for k, w in fig["morph"].items():
            if k in ks.key_blocks: q = np.empty_like(P); ks.key_blocks[k].data.foreach_get("co", q); P += (q - base) * w
        o.shape_key_clear(); me.vertices.foreach_set("co", P)
    n = len(me.vertices); old = me.color_attributes[0] if len(me.color_attributes) else None; C = np.ones((n, 4), np.float32)
    if old is not None:
        raw = np.empty(len(old.data) * 4, np.float32); old.data.foreach_get("color", raw); raw = raw.reshape(-1, 4)
        if old.domain == "POINT": C = raw
        else: li = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); C[li] = raw
    mat = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", mat); names = [m.name.split(".")[0] if m else "skin" for m in me.materials] or ["skin"]; vm = np.zeros(n, np.int32)
    for p in me.polygons: vm[list(p.vertices)] = mat[p.index]
    tone = np.array([TONE.get(k, (CLOTH, (.5, .45, .4)))[1] for k in names], np.float32)[vm]; reg = np.array([TONE.get(k, (CLOTH, 0))[0] for k in names])[vm]; reg = np.full(n, region) if region is not None else reg
    rgb = tone * np.where((reg == EYE)[:, None], 1, np.clip(C[:, :3], 0, 1.4)) * (.45 + .55 * C[:, 3:4]); rgb = np.where(np.isin(reg, [HAIR_A, HAIR_B, BEARD])[:, None], np.clip(C[:, :3].mean(1, keepdims=True) * 1.2 * (.4 + .6 * C[:, 3:4]), .15, 1), rgb)
    if part == "face":
        # Beim Gesicht sind die Farbkanäle Masken: R Vorderseite, G Röte, B Bartzone. Augenhöhe 1,67 m, Mund 7,5 cm darunter.
        P = np.array([v.co[:] for v in me.vertices]); x, y = np.abs(P[:, 0]), P[:, 2] - 1.67; base = np.array(TONE["face"][1]); rgb = np.repeat(base[None], n, 0) * (.55 + .45 * C[:, 3:4]); front = P[:, 1] < -.06
        red = np.clip(C[:, 1], 0, 1)[:, None] * .55; rgb = rgb * (1 - red) + rgb * np.array([1.12, .72, .66]) * red
        lip = (np.exp(-((y + .0755) / .0062) ** 2) * (x < .024) * front)[:, None] * .75; rgb = rgb * (1 - lip) + np.array([.46, .19, .15]) * lip
        lid = (np.exp(-((y - .004) / .011) ** 2 - ((x - .033) / .017) ** 2) * front)[:, None] * .38; rgb = rgb * (1 - lid) + rgb * np.array([.62, .52, .50]) * lid
    if (reg == EYE).any(): P = np.array([v.co[:] for v in me.vertices]); c = np.array([[np.sign(x) * .032, 0, 0] for x in P[:, 0]]); mid = np.array([P[P[:, 0] * s > 0].mean(0) for s in (1, -1)]); ctr = np.where(P[:, :1] > 0, mid[:1], mid[1:]); front = P[:, 1] < ctr[:, 1] - .004; r = np.hypot(P[:, 0] - ctr[:, 0], P[:, 2] - ctr[:, 2]); rgb[front & (r < .0062)] = (.10, .07, .045); rgb[front & (r < .003)] = (.01, .01, .01)
    while len(me.color_attributes): me.color_attributes.remove(me.color_attributes[0])
    a = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([rgb, ((reg + .5) / 16)[:, None]], 1).astype(np.float32).ravel()); me.materials.clear()
    # Fingerknochen gehen in der Hand auf
    for g in list(o.vertex_groups):
        if g.name in KEEP: continue
        s = g.name[-1]; to = f"hand_{s}" if any(k in g.name for k in ("index", "middle", "ring", "pinky", "thumb")) else "head" if "head" in g.name else f"ball_{s}" if "ball" in g.name else None
        if to:
            t = o.vertex_groups.get(to) or o.vertex_groups.new(name=to); gi = g.index
            for v in me.vertices:
                for e in v.groups:
                    if e.group == gi and e.weight > 0: t.add([v.index], e.weight, "ADD")
        o.vertex_groups.remove(o.vertex_groups[g.name])
    if fig.get("head"):
        k = fig["head"]; hv = o.vertex_groups.get("head"); gi = hv.index if hv else -1; piv = np.array([0, .01, 1.52])
        for v in me.vertices:
            w = next((e.weight for e in v.groups if e.group == gi), 0) if gi >= 0 else 0
            if w: v.co = piv + (np.array(v.co) - piv) * (1 + (k - 1) * w)


def reduce_(o, target):
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons); bpy.context.view_layer.objects.active = o
    if tris > target: m = o.modifiers.new("d", "DECIMATE"); m.ratio = target / tris; m.use_collapse_triangulate = True; bpy.ops.object.modifier_move_to_index(modifier="d", index=0); bpy.ops.object.modifier_apply(modifier="d")


bpy.ops.wm.read_factory_settings(use_empty=True); fig = FIG[WHO]; arms, parts = None, {}
for f in sorted({p[0] for p in fig["parts"].values()}):
    a, got = load(f, {k for k, p in fig["parts"].items() if p[0] == f}); parts.update(got)
    if arms is None: arms = a
print(WHO, "Teile", sorted(parts)); assert set(parts) == set(fig["parts"]), set(fig["parts"]) - set(parts)
for k, o in parts.items(): o.parent = arms; [setattr(m, "object", arms) for m in o.modifiers if m.type == "ARMATURE"]; bake(o, fig, fig["parts"][k][4], k)
keep = [arms]
for lod in range(3):
    obs = []
    for k, o in parts.items():
        n = fig["parts"][k][1 + lod]
        if n: c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); bpy.ops.object.select_all(action="DESELECT"); c.select_set(True); reduce_(c, n); obs.append(c)
    bpy.ops.object.select_all(action="DESELECT"); [c.select_set(True) for c in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); j = obs[0]; j.name = j.data.name = f"{WHO}_{lod}"; keep.append(j); print(j.name, sum(len(p.vertices) - 2 for p in j.data.polygons), "Dreiecke")
for o in list(bpy.data.objects):
    if o not in keep: bpy.data.objects.remove(o)
os.makedirs(OUT, exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{OUT}/crowd_{WHO}.glb", export_format="GLB", export_animations=False, export_morph=False, export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_attributes=False, export_skins=True, export_def_bones=False)
