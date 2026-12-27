"""Wendepforte. Blender 4.2 -b --factory-startup -P art/seal.py
Eigene Konturen in Blickrichtung. Blender +Y entspricht Godot -Z.
"""
from pathlib import Path
from math import cos, sin, tau, pi, radians
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[1] / 'game/modules/shell/seal.glb'
materials = {}

def dress(obj, name, metal):
    if metal not in materials:
        materials[metal] = bpy.data.materials.new(metal)
    obj.data.materials.append(materials[metal])
    obj.name = name
    return obj

def ellipse(x, y, w, h, start=0, stop=tau, n=64):
    return [(x+w*cos(start+(stop-start)*i/n), y+h*sin(start+(stop-start)*i/n)) for i in range(n)]

def glyph(c):
    if c == 'O':
        return [ellipse(.52,.5,.52,.515),ellipse(.52,.50,.291,.412)[::-1]]
    if c == 'H':
        return [[(0,0),(.38,0),(.30,.055),(.30,.453),(.714,.453),(.714,.055),(.63,0),(1.02,0),(.94,.055),(.94,.945),(1.02,1),(.63,1),(.714,.945),(.714,.56),(.30,.56),(.30,.945),(.38,1),(0,1),(.08,.945),(.08,.055)]]
    if c == 'M':
        return [[(0,0),(.29,0),(.21,.06),(.21,.705),(.592,-.012),(.958,.73),(.958,.06),(.87,0),(1.26,0),(1.18,.06),(1.18,.94),(1.26,1),(.965,1),(.645,.331),(.29,1),(0,1),(.08,.94),(.08,.06)]]
    if c == 'Y':
        return [[(0,1),(.407,1),(.342,.935),(.565,.548),(.785,.935),(.726,1),(1.033,1),(.94,.932),(.617,.422),(.617,.057),(.70,0),(.31,0),(.394,.057),(.394,.4),(.078,.936)]]
    if c == 'G':
        return [ellipse(.555,.50,.555,.516,.73,5.47)+[(.939,.043),(.960,.041),(.960,.393),(1.016,.459),(.611,.459),(.755,.386),(.755,.186)]+ellipse(.56,.5,.308,.414,5.30,.65)+[(.96,.716),(.98,.716),(.98,.961),(.956,.961)]]
    if c == 'D':
        return [[(0,0),(.085,.061),(.085,.939),(0,1)]+ellipse(.434,.5,.557,.5,pi/2,-pi/2,36)+[(.434,0)],[(.308,.102),(.42,.102)]+ellipse(.426,.5,.321,.398,-pi/2,pi/2,36)+[(.308,.898)]]
    if c == 'S':
        p=[(.708,1),(.708,.71)]
        for a,b,d in [((.51,1.08),(.01,.87),(.392,.665)),((.58,.565),(.812,.521),(.786,.272)),((.778,.028),(.48,-.10),(.1,.053)),((.07,.062),(.05,.037),(.02,0))]:
            p+=cubic(p[-1],a,b,d)
        p+=[(.02,.333)]
        for a,b,d in [((.185,-.011),(.675,.073),(.578,.297)),((.49,.443),(-.002,.448),(.018,.761)),((.03,.957),(.269,1.105),(.649,.962))]:
            p+=cubic(p[-1],a,b,d)
        return [p]
    return [[(0,1.04),(.327,1.04),(.21,.327),(.115,.327)],ellipse(.163,.123,.132,.132)]

def cubic(o,a,b,d):
    return [tuple(o[k]*(1-t)**3+3*a[k]*t*(1-t)**2+3*b[k]*t*t*(1-t)+d[k]*t**3 for k in range(2)) for t in (i/20 for i in range(1,21))]

def relief(name, loops, metal, depth, bevel, front):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='2D'
    data.fill_mode='BOTH'
    data.extrude=depth
    data.bevel_depth=bevel
    data.bevel_resolution=2
    for ring in loops:
        s=data.splines.new('POLY')
        s.points.add(len(ring)-1)
        for p,(x,y) in zip(s.points, ring):
            p.co=(x,y,0,1)
        s.use_cyclic_u=True
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    obj.rotation_euler=(pi/2,0,pi)
    obj.location.y=front
    return dress(obj,name,metal)

def tube(name,points,r,metal,closed=False):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.bevel_depth=r
    data.bevel_resolution=1
    data.resolution_u=4
    s=data.splines.new('POLY' if closed else 'NURBS')
    s.points.add(len(points)-1)
    for p,(x,y,z,w) in zip(s.points,points):
        p.co=(-x,z,y,1)
        p.radius=w
    s.use_cyclic_u=closed
    if not closed:
        s.order_u=min(4,len(points))
        s.use_endpoint_u=True
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return dress(obj,name,metal)

for row,(word,h,base,gap) in enumerate([('OH MY',1.012,1.518,.117),('GODS!',1.546,-.30,.096)]):
    widths={'O':1.04,'H':1.02,'M':1.26,'Y':1.033,'G':1.05,'D':1.,'S':.795,'!':.327,' ':.33}
    x=-(sum(widths[c]*h for c in word)+gap*(len(word)-1))*.5
    for j,c in enumerate(word):
        w=widths[c]*h
        if c!=' ':
            a=-.046*(x+w/2)
            scale=h*(1.108 if c=='G' else 1.)
            cy=base+h*.5-.023*(x+w*.5)**2
            loops=[[(x+w*.5+scale*((u-widths[c]/2)*cos(a)-(v-.5)*sin(a)),cy+scale*((u-widths[c]/2)*sin(a)+(v-.5)*cos(a))) for u,v in ring] for ring in glyph(c)]
            z=.48+row*.18+(.075 if c in 'GM' else 0)+j*.007
            for metal,dep,bevel,dz in [('Ink',.143,.080,-.18),('Copper',.106,.051,-.073),('Type',.072,.021,.049)]:
                relief('Line%d_%d_%s'%(row,j,metal),loops,'Text'+metal,dep,bevel,z+dz)
        x+=w+gap

# Geprägter Doppelreif mit gedrehtem Golddraht und Zackenkranz
relief('Portal',[ellipse(0,1,3.54,2.77,n=128)],'Portal',.09,.025,-.235)
for rx,ry,r,z,metal in [(3.54,2.76,.24,-.11,'Ink'),(3.55,2.77,.195,.02,'Copper'),(3.76,2.96,.041,.04,'Gold'),(3.35,2.56,.058,.103,'Gold'),(3.25,2.46,.021,.096,'Gold')]:
    tube('Orbit',[(x,y,z,1) for x,y in ellipse(0,1,rx,ry,n=144)],r,metal,True)
for s in [-1,1]:
    tube('Braid',[((3.55+s*.074*sin(24*a))*cos(a),1+(2.77+s*.074*sin(24*a))*sin(a),.204+.045*s*cos(24*a),1) for a in (i*tau/432 for i in range(432))],.033,'Gold',True)
    if s>0:
        tube('Horn',[(s*1.94,3,.11,1),(s*2.35,3.51,.18,.84),(s*2.04,3.94,.26,.38),(s*2.012,4.27,.33,.001)],.315,'Blood')
    for j in range(3):
        x=.54+j*.58
        y=-1.85+x*x*.124
        tube('Scroll',[(s*(x-.54),y-.06,.24,.1),(s*(x+.13),y-.36,.28,1),(s*(x+.53),y+.36,.28,1),(s*(x+.21),y+.37,.26,.55),(s*(x+.15),y+.145,.25,.02)],.095,'Gold')
    for i in range(3):
        a=(i-1)*.39
        pts=[(s*(.30+sin(a)*t)+s*u,-1.69-cos(a)*t,.38) for t,u in [(-.68,0),(-.05,-.27),(.84,0),(-.05,.27)]]
        if i!=1:
            tube('Finial',[(x,y,z,1) for x,y,z in pts],.048,'Gold',True)
for r,z,metal in [(1.24,.39,'Gold'),(.94,.64,'Crystal')]:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,location=(0,z,-1.64))
    gem=bpy.context.object
    gem.scale=(r*.37,.22,r*.71)
    dress(gem,metal,metal)

# Übereinanderliegende, leicht gewölbte Schwungfedern, mit einzelnen Kielen.
for j in range(16):
    t=j%10/9 if j<10 else (j-10)/6
    row=int(j>=10)
    root=(-2.63-.66*t,2.72-1.6*t,-.29+row*.23)
    tip=(-4.08-1.65*sin(t*2.58)+.78*row,4.17-4.14*t-.65*row,-.5+row*.24)
    curve=[]
    for i in range(25):
        u=i/24
        x,y,z=[root[k]*(1-u)+tip[k]*u for k in range(3)]
        curve.append((x-.51*sin(pi*u),y+.43*sin(pi*u),z+.235*sin(pi*u)+j*.012,(sin(pi*u)**.64+.008)*(1-.32*u)))
    obj=tube('Plume',curve,.326 if not row else .245,'Pearl')
    obj.scale.y=.25
    obj.location.y=-.33+row*.21-.018*(j%10)
    tube('Quill',[(x,y,obj.location.y+.086+z*.25,w) for x,y,z,w in curve],.02,'Quill')
# Eine Flughaut, von Fingern aufgespannt
pivot=(3.21,3.56)
tips=[(3.83,.08),(4.65,.24),(5.38,.58),(5.99,1.28),(5.69,2.48)]
for j in range(4):
    verts=[]
    faces=[]
    for i in range(19):
        u=i/18
        for k in range(13):
            v=k/12
            x,y=[tips[j][a]*(1-v)+tips[j+1][a]*v for a in range(2)]
            x=pivot[0]*(1-u)+x*u+sin(pi*u)*(.58+j*.09)
            y=pivot[1]*(1-u)+y*u+.47*sin(pi*v)*u+.29*sin(pi*u)
            verts.append((-x,-.29-.22*sin(pi*v)*sin(pi*u),y))
            n=len(verts)-1
            if i*k: faces.append((n-14,n-13,n,n-1))
    m=bpy.data.meshes.new('Silk')
    m.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new('Silk',m)
    bpy.context.collection.objects.link(obj)
    dress(obj,'Silk','Silk')
    for edge in ([0,12] if j==3 else [0]):
        tube('Rib',[(-x,z,y,.96-i*.052) for i,(x,y,z) in enumerate(verts[edge::13])],.126,'Blood')
tube('Claw',[(2.4,2.68,-.34,1),(3.5,3.7,-.19,1),(3.2,3.85,-.06,.53),(3.15,4.24,-.22,.01)],.24,'Blood')

bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.convert(target='MESH')
# Ein Zeichenvorgang pro Material und beweglicher Baugruppe.
for mat in materials:
    bpy.ops.object.select_all(action='DESELECT')
    parts=[o for o in bpy.context.scene.objects if o.data.materials[0].name==mat]
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    if len(parts)>1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    parts[0].name='Seal'+mat
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB',export_texcoords=False,export_cameras=False,export_lights=False)
