"""Der Eulenbund. Blender -b -P art/nebel.py -- game/assets/models/build
Baut die Wohnteile neu. An Dach, Fundament und Nebenteilen bleiben die Anschlüsse
aus den vorhandenen timber-Netzen erhalten. Maßprüfung in Blender und in Godot.
"""
import json
import math
import os
from pathlib import Path
import struct
import sys
import bpy
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape, OUT

bpy.ops.wm.read_factory_settings(use_empty=True)
TAR = (.088, .042, .027)
FIR = (.235, .09, .039)
PINE = (.031, .133, .114)
BIRCH = (.785, .493, .238)
BONE = (.916, .75, .47)
WINE = (.46, .048, .042)
FIRE = (.99, .421, .058)
ROCK = (.27, .322, .36)
DARK = (.017, .012, .023)
BRASS = (.836, .417, .052)
WOOD, SHALE, STONE, AMBER, METAL, MOSS = range(6)
TAGS = {"wood":WOOD,"slate":SHALE,"stone":STONE,"metal":METAL,"pane":AMBER,"cloth":WOOD}
X = lambda angle: Matrix.Rotation(angle,3,'X')
Y = lambda angle: Matrix.Rotation(angle,3,'Y')
HALF = math.pi/2


def original(path, keep):
    data = path.read_bytes()
    n = struct.unpack_from('<I',data,12)[0]
    doc = json.loads(data[20:20+n])

    def values(i):
        a = doc["accessors"][i]
        buf = doc["bufferViews"][a['bufferView']]
        fmt = struct.Struct("<"+str({"SCALAR":1,"VEC3":3,"VEC4":4,"VEC2":2}[a["type"]])+{5126:"f",5123:"H",5125:"I",5121:"B"}[a["componentType"]])
        off = n+28+buf.get("byteOffset",0)+a.get("byteOffset",0)
        return [fmt.unpack_from(data,off+j*buf.get('byteStride',fmt.size)) for j in range(a["count"])]

    low = [100.]*3
    high = [-100.]*3
    for p in doc['meshes'][0]['primitives']:
        attrs = p["attributes"]
        mat = doc["materials"][p["material"]]["name"]
        pos = [Vector((x,-z,y)) for x,y,z in values(attrs["POSITION"])]
        for k in range(3):
            low[k] = min(low[k], min(a[k] for a in pos))
            high[k] = max(high[k],max(a[k] for a in pos))
        if not keep: continue
        uv = [(u,1.-v) for u,v in values(attrs["TEXCOORD_0"])]
        col = values(attrs["COLOR_0"])
        order = [x[0] for x in values(p["indices"])]
        base = len(s.v)
        s.v.extend(pos)
        s.uv.extend(uv)
        for j,c in enumerate(col):
            tint = .68+.49*min(1.,sum(c[:3])/96000.)
            color = {"slate":SLATE,"wood":FIR,"stone":ROCK,"metal":BRASS,"cloth":WINE,"plaster":PINE}.get(mat,TAR)
            if mat=="wood" and abs(pos[j].x)>.917: color=TAR
            s.c.append((*[x*tint for x in color],max(.48,min(c[3]/65535.,1.))))
        for j in range(0,len(order),3):
            s.f.append([base+i for i in order[j:j+3]])
            s.m.append(s.mat(TAGS.get(mat,WOOD)))
    return low, high


def board(x,y,z,w,d,h,col=FIR,turn=0.,bev=.012,tag=WOOD):
    s.box((x,y,z),(w,d,h),tag,Y(turn),min(bev,w*.31,d*.32,h*.3),scale=.69,shade=col)


def bar(x1,z1,x2,z2,y,w,col=BIRCH,depth=.021,tag=WOOD):
    board((x1+x2)/2,y,(z1+z2)/2,math.hypot(x2-x1,z2-z1),depth,w,col,-math.atan2(z2-z1,x2-x1),0.,tag)


def eye(x,y,z,r,col,tag=WOOD):
    # Runder Einsatz auf dem Giebel.
    for j in range(12):
        a,b = j*math.pi/6,(j+1)*math.pi/6
        s.face([Vector((x,y,z)),Vector((x+r*math.cos(a),y,z+r*math.sin(a))),Vector((x+r*math.cos(b),y,z+r*math.sin(b)))],tag,[(.5,.5),(.5+.5*math.cos(a),.5+.5*math.sin(a)),(.5+.5*math.cos(b),.5+.5*math.sin(b))],col,.96)


def owl(x,y,z,r):
    board(x,y,z-.19*r,.73*r,.026,.73*r,PINE,.785,0.)
    for sign in (-1,1):
        a = x+sign*r*.253
        for i,col in enumerate((BIRCH,DARK,FIRE,DARK)):
            eye(a,y-.015-i*.003,z,.248*r*(1-i*.216),col,AMBER if i==2 else WOOD)
        bar(x,z+.075*r,x+sign*.566*r,z+.39*r,y-.031,.106*r,BONE,.017)
        bar(x+sign*.392*r,z-.217*r,x+sign*.051*r,z-.593*r,y-.031,.052*r,BIRCH,.017)
        if style == "thorn":
            bar(a,z+.18*r,a+sign*.195*r,z+.394*r,y-.023,.123*r,TAR)
            bar(a+sign*.195*r,z+.394*r,a+sign*.155*r,z+.54*r,y-.024,.056*r,FIRE,tag=METAL)
        elif style == "pearl":
            bar(a,z+.18*r,a+sign*.195*r,z+.394*r,y-.026,.054*r,BRASS,tag=METAL)
    board(x,y-.037,z-.172*r,.133*r,.013,.133*r,BRASS,.785,0.,METAL)


def row(x,y,z,count,pitch,scale):
    for i in range(count):
        u = x+i*pitch
        board(u,y,z,scale,.012,scale,BIRCH,.785,0.)
        board(u,y-.007,z,scale*.6,.009,scale*.6,PINE,.785,0.)


def wall(part):
    door = part=='door'
    window = part in ('window','bigwin')
    h = float(part[-1]) if part in ('wall2','wall1') else 3.
    # Senkrechte, einzeln gefaste Bohlen statt Gefachen.
    for i in range(9):
        x = -.88+i*.22
        col = [TAR,FIR,PINE,TAR,PINE,TAR,FIR,TAR,PINE][i]
        board(x,0,h*.5,.221,.144,h,col)
    for sign in (-1,1):
        x = sign*.922
        board(x,0,h*.5,.156,.224,h,FIR)
        board(x,-.116,h*.5,.024,.011,h-.09,BIRCH,bev=0.)
    for z in [.109,h-.087]:
        board(0,0,z,2,.229,.166,TAR)
        board(0,-.116,z,1.97,.012,.026,BIRCH,bev=0.)
    if door or window:
        w = .583 if door else (.719 if part=="bigwin" else .498)
        lo = .0 if door else (.564 if part=="bigwin" else .967)
        hi = 2.19
        if door:
            for i in range(7):
                board((i-3)*w*.285,-.092,hi/2,w*.284,.054,hi,PINE if i%2 else ((.049,.20,.153) if style=="mist" else FIR))
            for z in (.24,1.51):
                board(0,-.123,z,w*2,.021,.078,TAR,bev=.004)
                for x in [-.44,.44]:
                    eye(x,-.134,z,.024,BRASS,METAL)
            eye(.323,-.134,.917,.091,BRASS,METAL)
            owl(0,-.09,1.93,.366)
        else:
            board(0,-.105,(hi+lo)/2,w*2,.048,hi-lo,FIRE,bev=0.,tag=AMBER)
            board(0,-.149,(hi+lo)/2,.063,.043,hi-lo,TAR,bev=0.)
            for z in (lo+.34,hi-.34):
                board(0,-.151,z,w*2,.05,.058,TAR,bev=0.)
            for sign in [-1,1]:
                bar(0,hi-.354,sign*(w-.036),hi-.747,-.16,.037,TAR)
                bar(0,lo+.314,sign*(w-.036),lo+.737,-.16,.037,TAR)
            board(0,-.124,lo-.047,w*2+.24,.132,.095,FIR)
        for sign in (-1,1):
            x = sign*(w+.063)
            board(x,-.091,(lo+hi)/2,.112,.087,hi-lo+.13,BIRCH)
            bar(sign*(w+.165),hi-.04,0,hi+.481,-.098,.177,FIR,.072)
            bar(sign*(w+.159),hi-.016,0,hi+.473,-.13,.027,BONE,.01)
        board(0,-.099,hi,w*2+.216,.067,.135,TAR)
        row(-.42,-.128,hi,5,.21,.076)
    elif h==3.:
        board(0,-.083,1.52,1.18,.026,1.18,TAR,.785)
        owl(0,-.076,1.707,1.)
        row(-.6,-.117,.43,7,.2,.08)
    else:
        for i in [-1,1]:
            bar(.88*i,h-.12,0,.17,-.094,.12,FIR,.057)
    if not window: board(0,.098,h*.51,1.94,.048,.109,TAR)
    if style != "mist" and h == 3:
        # Die Ranken folgen dem Türsturz und bleiben zwischen den Ständern.
        for sign in (-1,1):
            last = (sign*.86,1.82)
            for i in range(7):
                x = sign*(.87+.047*math.sin(1.6*i)-max(i-3,0)**2*.041)
                z = 1.94+.156*i-max(i-4,0)*.088
                bar(*last,x,z,-.107,.046,PINE,.025)
                if style == "pearl":
                    bar(x,z,x-sign*.102,z+.061,-.113,.048,PINE,.014)
                    if i%2==0:
                        for k in range(4):
                            board(x+.039*math.cos(k*HALF),-.128,z+.039*math.sin(k*HALF),.059,.012,.059,BONE,.785,0.)
                        board(x,-.137,z,.043,.012,.043,BRASS,.785,0.,METAL)
                else:
                    # Three-sided tapered thorn set into a bent vine.
                    v = Vector((x,-.122,z))
                    tip = v+Vector((sign*(-.176 if i%2 else .108),-.014,.113))
                    rim = [v+Vector(p) for p in [(0,0,.051),(.023,-.026,-.036),(-.024,.018,-.044)]]
                    for j in range(3):
                        s.face([rim[j].copy(),rim[(j+1)%3].copy(),tip.copy()],WOOD,[(0,0),(1,0),(.5,1)],BIRCH,.9)
                last = (x,z)


def gable(cap):
    # Zwei gegenläufige Schnitzbänder ergeben zusammen ein Paar Flügel.
    if cap:
        for sign in [-1,1]:
            bar(0,1.01,sign*1.024,-.008,-.09,.126,BIRCH,.047)
        owl(0,-.064,.47,.547)
    else:
        bar(-.983,.023,1.,2.,-.092,.164,TAR,.052)
        bar(-.987,.046,.996,2.025,-.119,.031,BONE,.014)
        for i in range(6):
            x = -.659+i*.277
            bar(x,x+.95,x+.178,x+.904,-.118,.046,BIRCH,.016)
            bar(x+.174,x+.905,x+.145,x+.73,-.118,.043,BIRCH,.016)
        owl(.395,-.082,.681,.77)


def dress(k):
    if k=='beam':
        row(-.8,-.091,-.117,7,.266,.093)
    if k=='pillar':
        for z in (.331,2.38,2.724):
            board(0,0,z,.315,.315,.074,BRASS,tag=METAL)
        for j in range(3):
            board(0,-.152,1.16+j*.317,.132,.013,.132,BIRCH,.785,0.)
    if k in ('fence','rail','battle'):
        for i in range(3):
            board((i-1)*.52,-.049,.704,.123,.02,.123,BIRCH,.785,0.)
    if k in ('slope','top','peak','rin','rout','cone','rend'):
        # Die sichtbaren Schindeln erhalten deutliche Helligkeitsunterschiede.
        for j,p in enumerate(s.v):
            r,g,b,a = s.c[j]
            if b<=r: continue
            t = .64+.39*math.sin(1.7*math.floor(p.x*3.1)+math.floor(p.z*5.2))
            s.c[j] = (r*t,g*t,b*t,a)


def save(k,bounds):
    # Mittelpunkte und Außenkanten wie am Bestand, keine Änderungen an der Physik.
    for j,(lo,hi) in enumerate(zip(*bounds)):
        low = min(v[j] for v in s.v)
        high = max(v[j] for v in s.v)
        for v in s.v:
            v[j] = lo+(hi-lo)*(v[j]-low)/(high-low)
    # Material und Verschattung teilen sich den Alphakanal. Ein Netz, ein Aufruf.
    orig = s.c.copy()
    for f,mat in zip(s.f,s.m):
        for i in f:
            r,g,b,a = orig[i]
            s.c[i] = (r,g,b,(s.names[mat]+.12+.76*min(1.,a))/8.)
    s.names = ["wood"]
    s.m = [0]*len(s.f)
    s.save(style+"_"+k)


def build(path):
    global s
    s = Shape()
    key = path.stem[7:]
    rebuild = key in ("wall","wall1","wall2","door","window","bigwin")
    bounds = original(path,not rebuild)
    if rebuild: wall(key)
    elif key in ("gable","gabletop"): gable(key=="gabletop")
    else: dress(key)
    save(key,bounds)

# Die Anschlussmaße kommen immer vom Fachwerk. Der Stil bestimmt die Schnitzerei,
# die Palette im Netz und die Patina in mistwood.gdshader.
styles = sys.argv[sys.argv.index("--")+2:] or ["mist","pearl","thorn"]
for style in styles:
    if style=="pearl":
        TAR,FIR,PINE = (.24,.375,.385),(.723,.57,.324),(.037,.342,.303)
        BIRCH,BONE,FIRE = (.99,.696,.249),(.978,.863,.718),(1.,.693,.122)
        BRASS,ROCK,SLATE = (.981,.618,.095),(.57,.739,.762),(.516,.72,.83)
    elif style=="thorn":
        TAR,FIR,PINE = (.022,.014,.028),(.155,.052,.044),(.313,.018,.032)
        BIRCH,BONE,FIRE = (.682,.205,.064),(.812,.526,.292),(1.,.047,.008)
        BRASS,ROCK,SLATE = (.763,.25,.082),(.118,.074,.107),(.054,.028,.056)
    else:
        assert style=="mist" and styles[0]=="mist"
        SLATE = (.073,.124,.192)
    for path in sorted(Path(OUT).glob("timber_*.glb")):
        build(path)
