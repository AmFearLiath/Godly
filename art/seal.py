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
    for j in range(3):
        x=.54+j*.58
        y=-1.85+x*x*.124
        tube('Scroll',[(s*(x-.54),y-.06,.24,.1),(s*(x+.13),y-.36,.28,1),(s*(x+.53),y+.36,.28,1),(s*(x+.21),y+.37,.26,.55),(s*(x+.15),y+.145,.25,.02)],.095,'Gold')
    # Zwei Blattfassungen halten den Stein am unteren Reif.
    for j in range(2):
        x=.32+j*.18
        tube('Leaf',[(s*.06,-2.36,.41,.13),(s*x,-2.16,.45,.75),(s*(x+.08),-1.82,.423,.96),(s*(x+.29),-1.61,.39,.01)],.096,'Gold')

def shape(name,verts,faces,metal):
    data=bpy.data.meshes.new(name)
    data.from_pydata([(-x,z,y) for x,y,z in verts],[],faces)
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return dress(obj,name,metal)

# Navetteschliff mit Krone, Rundiste und einer kleinen Tafel. Die Fassung
# und die Facetten bleiben beim Lichtwechsel um denselben Mittelpunkt.
def navette(t,r,z):
    return (.414*sin(t)*(.79+.21*abs(sin(t)))*r,-1.69+.699*cos(t)*r,z)
for r,z,w,mat in [(1.13,.37,.11,'Copper'),(1.11,.48,.064,'Gold'),(1.01,.538,.032,'Ink')]:
    tube('Bezel',[(*navette(i*tau/48,r,z),1) for i in range(48)],w,mat,True)
N=12
verts=[navette((i+offset)*tau/N,r,z) for r,z,offset in [(1.05,.37,0),(1.,.55,0),(.71,.695,.5),(.43,.758,0)] for i in range(N)]
faces=[]
for j in range(3):
    for i in range(N):
        a,b=j*N+i,j*N+(i+1)%N
        faces.extend([(a,b,a+N),(b,b+N,a+N)] if j!=2 else [(a,b,b+N),(a,b+N,a+N)])
faces.append(tuple(range(N*3,N*4)))
shape('Sapphire',verts,faces,'Crystal')
for k in [0,3,6,9]:
    tube('Grip',[(*navette(k*tau/12,r,z),w) for r,z,w in [(1.16,.34,1.),(1.093,.57,1.),(.91,.649,.5),(.79,.65,.02)]],.06,'Gold')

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
# Gebogener Oberarm, Knöchel und fünf gespannte Finger. Der Daumen liegt
# am Knöchel. Die beiden Hörner sitzen getrennt davon am Reif.
wrist=(4.19,3.54)
tube('Arm',[(2.66,2.09,-.41,.84),(3.10,2.72,-.39,.83),(3.36,3.26,-.33,1.08),(3.96,3.54,-.22,.84),(4.20,3.54,-.15,.85)],.188,'Blood')
tips=[(3.62,.04),(4.42,.09),(5.16,.39),(5.79,1.06),(6.03,1.96),(5.99,2.99)]
def digit(i,t):
    x,y=tips[i]
    dx=(.02,.16,.29,.47,.45,.2)[i]
    dy=(.0,.07,.17,.26,.38,.26)[i]
    return (wrist[0]+(x-wrist[0])*t+dx*sin(t*pi),wrist[1]+(y-wrist[1])*t+dy*sin(t*pi),-.185+.09*sin(t*pi)-.19*t)
for j in range(6):
    pts=[(*digit(j,i/24),1.-.88*(i/24)**.75) for i in range(25)]
    tube('Digit',pts,.15 if j==5 else .093,'Blood')
    tube('Crest',[(x,y,z+.089*w,w) for x,y,z,w in pts],.021 if j==5 else .013,'Copper')
    if j==5: break
    verts=[]
    faces=[]
    for i in range(25):
        t=i/24
        a,b=digit(j,t),digit(j+1,t)
        for k in range(13):
            v=k/12
            x,y,z=[a[u]+(b[u]-a[u])*v for u in range(3)]
            arch=sin(v*pi)
            verts.append((x-.27*arch*t**4*(j/4),y+.44*arch*t**4*(1-j/5),z-.168*arch*sin(t*pi)))
            n=len(verts)-1
            if i*k: faces.append((n-14,n-13,n,n-1))
    silk=shape('Panel',verts,faces,'Silk')
    for poly in silk.data.polygons: poly.use_smooth=True
# Innere Haut zwischen Arm und kleinem Finger.
verts=[]
for i in range(25):
    a=digit(0,i/24)
    verts.extend([a,(2.64,2.26-2.23*i/24,-.54)])
shape('Shoulder',verts,[(i,i+1,i+3,i+2) for i in range(0,48,2)],'Silk')
# Ein dreieckiges Segel schließt die Armbeuge.
shape('Elbow',[(2.54,2.27,-.63),(3.06,2.79,-.52),(3.42,3.223,-.43),(3.89,3.443,-.36),(4.18,3.53,-.25),(3.39,2.1,-.60)],[(0,1,5),(1,2,5),(2,3,5),(3,4,5)],'Silk')
tube('Spur',[(4.02,3.47,-.15,1),(4.17,3.63,-.12,.93),(4.34,3.70,-.06,.53),(4.61,3.72,-.04,.01)],.127,'Horn')
# Wuchsrichtung entlang der jeweiligen Flächennormale, dann nach außen.
for j,(x,y,r) in enumerate([(1.89,3.31,.282),(2.71,2.86,.228)]):
    def spine(t):
        return Vector((x+(.51+j*.31)*t+.108*sin(pi*t)-.19*t**5,
                       y+(1.08-.23*j)*t-.1*sin(pi*t),.215+.08*t+.085*sin(pi*t)))
    def radius(t): return (1-t)**.81*(.98+.034*sin(59*t))
    tube('Horn',[(*spine(i/53),max(.002,radius(i/53))) for i in range(54)],r,'Horn')
    for t,w,m in [(0,.072,'Copper'),(.053,.039,'Gold'),(.135,.021,'Gold'),(.221,.015,'Copper')]:
        c=spine(t)
        along=(spine(t+.01)-c).normalized()
        u=along.cross(Vector((0,0,1))).normalized()
        v=u.cross(along)
        tube('Collar',[(*(c+(u*cos(a)+v*sin(a))*r*(radius(t)+.024)),1) for a in [i*tau/28 for i in range(28)]],w,m,True)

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
