"""Eigene Tierfiguren und durchgerechnete Gangarten. Aufruf: python art/fauna.py
Danach Import und --headless -s res://tools/fauna_bake.gd. Maße in Metern, Nase nach -Z.
Die Gelenke liegen nebeneinander unter der Wurzel. Die fertigen Weltposen lassen
sich deshalb auch außerhalb von Godot direkt aus dem GLB abspielen.
"""
from pathlib import Path
from math import sin, cos, pi, atan2, sqrt
import json
import struct
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game/assets/models/fauna"
TAU = 2*pi
V = lambda *v: np.array(v, dtype=float)
def unit(v):
    return v / max(np.linalg.norm(v), 1e-8)

def color(h):
    return (np.frombuffer(bytes.fromhex(h), dtype=np.uint8) / 255.)**2.2

def quat(pitch, yaw=0., roll=0.):
    x,y,z = pitch/2, yaw/2, roll/2
    a,b,c,d,e,f = sin(x),cos(x),sin(y),cos(y),sin(z),cos(z)
    return V(d*a*f+c*b*e, c*b*f-d*a*e, d*b*e-c*a*f, d*b*f+c*a*e)

def rotate(q,v):
    return v+2*np.cross(q[:3], np.cross(q[:3],v)+q[3]*v)

class Model:
    def __init__(self):
        self.p, self.col, self.bones, self.tris = [], [], [], []
        self.bind = {}
        self.blend = {}
        self.clips = {}

    def joint(self, name, center):
        self.bind[name] = center
        self.j = len(self.bind)-1

    def tube(self, rings, dye, sides=8):
        # Elliptische Schnitte senkrecht zur Mittellinie, durchgehende weiche Normalen.
        axis = unit(rings[-1][0]-rings[0][0])
        x = unit(np.cross(V(0,0,1) if abs(axis[0])>.85 else V(1,0,0),axis))
        y = unit(np.cross(axis,x))
        start = len(self.p)
        for k,(center,rx,ry) in enumerate(rings):
            for i in range(sides):
                a = TAU*i/sides
                # y spannt die seitliche Achse auf.
                p = center + x*cos(a)*ry + y*sin(a)*rx
                self.p.append(p)
                self.bones.append([self.j,0,0,0])
                tone = dye(p, k, i) if callable(dye) else dye
                self.col.append(tone)
                if k:
                    b = start + sides*(k-1)
                    u, v = b+i,b+(i+1)%sides
                    self.tris.extend([(u,v,v+sides),(u,v+sides,u+sides)])
        end = len(self.p)-sides
        for i in range(1,sides-1):
            self.tris.extend([(start,start+i+1,start+i),(end,end+i,end+i+1)])

    def limb(self, a, b, r, s, dye, sides=7, shape=1.):
        self.tube([(a,r,r*shape),(b,s,s*shape)],dye,sides)

    def oval(self, p, w, h, d, dye, pitch=0., sides=9, rings=5):
        a = V(0,cos(pitch),sin(pitch))
        self.tube([(p-a*(h*cos(pi*k/rings)),w*max(.04,sin(pi*k/rings)),d*max(.04,sin(pi*k/rings)))
                   for k in range(rings+1)],dye,sides)

    def export(self, name, scale):
        raw = bytearray()
        g = {"asset":{"version":"2.0","generator":"Oh My Gods! · Fauna"},"scene":0,"scenes":[{"nodes":[0,1]}],
             "nodes":[{"name":name+"Root","children":list(range(2,len(self.bind)+2))},
                      {"name":name+"Body","skin":0,"mesh":0}],
             "bufferViews":[],"accessors":[],"animations":[]}
        def put(data, size, dtype='<f4'):
            while len(raw)%4: raw.append(0)
            a = np.array(data,dtype=dtype).reshape((-1,size))
            assert np.isfinite(a).all()
            view = len(g["bufferViews"])
            g["bufferViews"].append({"buffer":0,"byteOffset":len(raw),"byteLength":a.nbytes})
            raw.extend(a.tobytes())
            ac = {"bufferView":view, "componentType":{"<f4":5126,"<u2":5123,"u1":5121}[dtype],
                  "type":{1:"SCALAR",3:"VEC3",4:"VEC4",16:"MAT4"}[size],"count":len(a)}
            if size in (1,3):
                ac.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
            g["accessors"].append(ac)
            return len(g["accessors"])-1
        inverse = []
        for j,p in self.bind.items():
            g["nodes"].append({"name":j,"translation":(p*scale).tolist()})
            m=np.eye(4)
            m[3,:3]=-p*scale
            inverse.append(m)
        g["skins"]=[{"joints":g["nodes"][0]["children"],"skeleton":0,"inverseBindMatrices":put(inverse,16)}]
        xyz = np.array(self.p)
        normal = np.zeros_like(xyz)
        for a,b,c in self.tris:
            n = unit(np.cross(xyz[b]-xyz[a],xyz[c]-xyz[a]))
            normal[[a,b,c]]+=n
        normal=np.array([unit(n) if np.linalg.norm(n)>1e-7 else V(0,1,0) for n in normal])
        colors = np.clip(np.array(self.col)*(1+.12*normal[:,1:2]),0,1)
        attrs = {"POSITION":put(xyz*scale,3),"NORMAL":put(normal,3),"COLOR_0":put(colors,3),
                 "JOINTS_0":put(self.bones,4,"u1"),"WEIGHTS_0":put([[1-self.blend.get(i,0),self.blend.get(i,0),0,0] for i in range(len(xyz))],4)}
        g["materials"]=[{"name":"Fell","pbrMetallicRoughness":{"metallicFactor":0,"roughnessFactor":.91}}]
        g["meshes"]=[{"primitives":[{"attributes":attrs,"indices":put(self.tris,1,"<u2"),"material":0}]}]
        for what, (length, frames) in self.clips.items():
            anim={"name":what,"samplers":[],"channels":[]}
            times=put(np.linspace(0,length,len(frames)),1)
            for i,key in enumerate(self.bind):
                for k,prop in enumerate(("translation","rotation")):
                    values=[f[key][k]*(scale if k==0 else 1.) for f in frames]
                    if k:
                        for j in range(1,len(values)):
                            if np.dot(values[j-1],values[j])<0: values[j]*=-1
                    anim["channels"].append({"sampler":len(anim["samplers"]),"target":{"node":i+2,"path":prop}})
                    anim["samplers"].append({"input":times,"output":put(values,3+k)})
            g["animations"].append(anim)
        while len(raw)%4: raw.append(0)
        g["buffers"]=[{"byteLength":len(raw)}]
        text=json.dumps(g,separators=(',',':')).encode()
        text+=b' '*(-len(text)%4)
        blob=struct.pack('<4sIIII',b'glTF',2,28+len(text)+len(raw),len(text),0x4e4f534a)+text
        (OUT/(name+'.glb')).write_bytes(blob+struct.pack('<II',len(raw),0x004e4942)+raw)
        print(name,len(self.tris),'Dreiecke,',len(self.bind),'Gelenke,',len(self.clips),'Bewegungen')

# Schulterhöhe, Brustbreite und -tiefe, Länge, Hals, Stirn, Schnauze, Fellfarben
KINDS = {
    'deer': (1.38,.22,.295,.58,.54,.145,.32,'aa6338','60352b','f3d09a'),
    'fawn': (1.05,.157,.216,.455,.39,.151,.22,'d88139','863e20','fff3ce'),
    'doe': (1.05,.20,.275,.55,.49,.138,.29,'ce8147','8e4727','ffe2b7'),
    'wolf': (.88,.235,.312,.635,.37,.197,.355,'77747a','343341','f5dec2'),
    'dog': (.55,.235,.325,.60,.34,.212,.31,'c77c36','813d1b','fff1ce'),
    'cat': (.325,.21,.286,.62,.27,.25,.19,'d47939','863d29','fff0c8'),
    'cow': (1.45,.29,.39,.61,.41,.178,.354,'eee0c7','613b2b','fff5cc'),
    'sheep': (.83,.345,.406,.555,.33,.182,.26,'ebd8b8','49332f','fff6d8')
}

def pelt(m, name, pole, skull, front, back, w,h,L, hw, snout, legs):
    """Eine einzige geschlossene Haut von der Stirn bis zur Fessel.
    Distanzfelder und Gewichtung entstehen nur beim Export (scikit-image)."""
    from skimage.measure import marching_cubes
    cow, sheep = name=='cow', name=='sheep'
    farm = cow or sheep
    step = .032 if farm else .041
    origin = V(-.52,-.04,-1.34)
    x,y,z = np.mgrid[-.52:.52:step,-.04:1.55:step,-1.34:.94:step]
    sdf = np.ones_like(x)
    def mass(c,r,blend=.069,rot=0):
        nonlocal sdf
        dx,dy,dz=x-c[0],y-c[1],z-c[2]
        val = (np.sqrt((dx/r[0])**2+((dy*cos(rot)+dz*sin(rot))/r[1])**2+((dz*cos(rot)-dy*sin(rot))/r[2])**2)-1)*min(r)
        sdf=np.minimum(sdf,val)-blend*.25*np.clip(1-abs(sdf-val)/blend,0,1)**2
    height = m.bind['body'][1]
    mass(V(0,height,-.105),(w*1.04,h,L*.866))
    mass(V(0,height+.046,.325),(w*.95,h*.93,L*.555))
    mass(V(0,height+.102,.0),(w*.83,h*.79,L*1.018))
    mass((pole+skull)*.5,(w*.689,w*.79,np.linalg.norm(skull-pole)*.807),.087,atan2(skull[1]-pole[1],pole[2]-skull[2]))
    if cow: mass(pole+V(0,-.045,-.22),(.074,.236,.149),.054,-.24)
    mass(skull,(hw,hw*1.132,hw*1.18),.044)
    mass(skull+V(0,-hw*.238,-snout*.51),(hw*.79,hw*.687,snout*.598),.046,-.25)
    for tag,side,fore,hip,knee,foot in legs:
        u = .051 if sheep else .065 if cow else .059
        mass(hip+V(-.047*side,-.036,0),(w*.546,h*.802,L*.326),.068)
        mid = hip*.43+knee*.57+V(.0,0,-.006 if fore else -.05)
        mass(mid,(u*1.49,.239,u*(1.71 if fore else 2.03)),.047)
        mass(knee,(u*.921,u*1.341,u*1.05),.04)
        for t in np.linspace(.0,1.,6):
            mass(knee+(foot-knee)*t,(u*.72,u*1.13,u*.76),.022)
    pts,idx,_,_=marching_cubes(sdf,0.,spacing=(step,)*3)
    pts += origin
    # Rückt die fetten Wollwirbel bis an die Silhouette.
    if sheep:
        for i,p in enumerate(pts):
            a,b,c=p
            if b<.47 or c<-.647: continue
            d=V(a,(b-height)*.94,c*.49)
            t=sin(43*c+2.1*sin(24*b))*cos(32*b-1.6*sin(a*29))+sin(a*39+cos(b*51))
            pts[i] += unit(d)*t*.009
    j0=len(m.p)
    a,b,c = pts[idx].transpose(1,0,2)
    if np.sum(a*np.cross(b,c))<0: idx=idx[:,::-1]
    m.tris.extend(idx.astype(int)+j0)
    def smooth(k):
        a=max(0.,min(1.,k))
        return a*a*(3.-2.*a)
    keys=list(m.bind)
    for p in pts:
        a,b,c=p
        tag,side,fore,hip,knee,foot = min(legs,key=lambda l:(l[4][0]-a)**2+(l[4][2]-c)**2)
        d=-(c-pole[2])+.246*(b-pole[1])
        if d>.012 and b>height-.21:
            u=smooth((d-.016)/.278)
            v=smooth((d-.208)/.168)
            joint=('neck','head',v) if d>.208 else ('body','neck',u)
        elif b<height+.136 and abs(c)>.14:
            v=smooth((knee[1]+.085-b)/.173)
            joint=(tag,tag+'shin',v) if v else ('body',tag,smooth((height+.137-b)/.365))
        else:
            joint=('body','body',0.)
        j,k,t=joint
        m.p.append(p)
        m.bones.append([keys.index(j),keys.index(k),0,0])
        m.blend[len(m.p)-1]=t
        # Grün markiert die zusammenhängende Haut im Zwischenformat.
        m.col.append(V(.0,1.,.0))
    assert len(m.p)<65535


def animal(name):
    scale,w,h,L,neck,hw,snout,brown,black,white = KINDS[name]
    fur,dark,pale = map(color,(brown,black,white))
    eyes,highlight = color('180f1c'),color('fff7ce')
    wolf = name=='wolf'
    buck,roe = name=='deer',name=='doe'
    fawn = name=="fawn"
    deer = buck or roe or fawn
    pet = name in ('cat','dog')
    cat,sheep,cow = name=='cat',name=='sheep',name=='cow'
    pawed = wolf or pet
    m = Model()
    height=1-h+.056
    front = V(0,height+.05,-L*.68)
    back = V(0,height+.02,L*.7)
    pole = V(0,height+.11,-L*.64)
    slope = .56 if deer else 1.12 if cow else .89
    skull = pole+V(0,neck*cos(slope),-neck*sin(slope))
    tail = V(0,height+.105,L*.85)
    jaw = skull+V(0,-hw*.33,-hw*.17)
    m.joint("body",V(0,height,0))
    def coat(p,k,i):
        if cow and sin(p[2]*13+p[1]*9)+.52*cos(p[1]*16+p[0]*9)>.28: return dark
        if p[1]<height-.52*h: return pale*.83
        if wolf or cat:
            if p[1]>height+.38*h: return dark*1.35
            if (i+k)%5==0: return fur*.72
        if deer and p[2]>.81*L: return pale
        return fur*(.78+.22*cos(p[2]*7.))
    smooth = cow or sheep or pet
    if not smooth:
        m.tube([(V(0,height+t*h,z*L),w*rx,h*ry) for z,t,rx,ry in
                [(-1,.11,.21,.37),(-.86,.03,.77,.84),(-.64,.01,1.,1.),(-.26,0,1.04,.95),
                 (.11,.016,.95,.81),(.44,.07,.8,.68 if pawed else .86),
                 (.68,.07,.91,.89),(.91,.03,.78,.74),(1.04,0,.37,.43)]],coat,12)
    if fawn:
        for side in (-1,1):
            for row in range(2):
                for i,rx in enumerate([.95,1.,1.02,1.01,.98,.93,.85,.82,.86,.89]):
                    z=-.63+i*.148+.046*row
                    a=.17+.41*row+.075*sin(i*2+side)
                    p=V(side*w*(rx*cos(a)-.033),height+h*(sin(a)*.88+.045*z),z*L)
                    r=.019+.005*cos(4*i+row+side)
                    m.oval(p,.016,r,r*1.35,pale,sides=6,rings=3)
    if cow:
        m.oval(V(0,height-h*.77,.26),.178,.151,.199,color("e69e86"),sides=16,rings=9)
        for side in (-1,1):
            for z in [.183,.313]:
                m.limb(V(.067*side,height-h,z),V(.069*side,height-h-.105,z),.029,.018,color('c57a6d'),10)
    m.joint('neck',pole)
    def mane(p,k,i):
        if k<2 and p[2]<pole[2]-.1: return pale*.94
        if wolf or buck: return dark*(1.15+.18*(i%3))
        return fur
    if not smooth: m.tube([(pole+(skull-pole)*k,w*u,w*u*1.22) for k,u in [(-.22,.81),(.13,1.05),(.48,.81),(.94,.59),(1.08,.38)]],mane,11)
    if wolf or buck or pet:
        for i in range(22):
            a=i*TAU/11+.13*(i//11)
            p=pole+V(w*.69*sin(a),.15+.088*(i//11),.144*cos(a)-.057*(i//11))
            dye=dark*(1.14+.27*(i%3)) if cos(a)>.05 else pale*.87 if cos(a)<-.48 else fur*.68
            m.limb(p,p+V(.098*sin(a),-.166-.022*(i%3),.119*cos(a)+.032),.079,.004,dye,6)
    m.joint('head',skull)
    face=dark if sheep else fur
    if not smooth: m.oval(skull,hw,hw*1.14,hw*1.19,face,sides=12,rings=7)
    muzzle=skull+V(0,-hw*.46,-snout)
    if not smooth: m.tube([(skull+V(0,-hw*t,-snout*k),hw*rx,hw*ry) for k,t,rx,ry in
           [(.26,.04,.89,.91),(.56,.19,.68,.67),(.95,.43,.69 if cow else .47,.4),(1.09,.51,.5 if cow else .37,.25)]],
           lambda p,k,i: pale if p[1]<muzzle[1] or (pawed and k>1) else face*.95,10)
    m.oval(muzzle+V(0,.026,-.018),hw*(.816 if cow else .425),hw*(.469 if cow else .275),hw*(.463 if cow else .31),color('cb8471') if cow or cat else eyes,sides=16 if smooth else 9,rings=8 if smooth else 4)
    for side in (-1,1):
        if cow: m.oval(muzzle+V(side*.068,.046,-.086),.027,.023,.016,eyes,sides=9,rings=5)
        p=skull+V(hw*.713*side,hw*.133,-hw*.74)
        m.oval(p,hw*.31,hw*.27,hw*.27,dark if not sheep else pale,sides=8,rings=4)
        m.oval(p+V(hw*.106*side,0,-hw*.118),hw*.227,hw*.217,hw*.241,eyes,sides=9,rings=5)
        m.oval(p+V(hw*.168*side,hw*.048,-hw*.287),hw*.13,hw*.158,hw*.117,color('e5a645') if wolf else color('996039'),sides=7,rings=4)
        m.oval(p+V(hw*.169*side,hw*.095,-hw*.378),hw*.067,hw*.067,hw*.068,highlight,sides=5,rings=3)
        m.limb(p+V(hw*.22*side,hw*.27,0),p+V(-hw*.27*side,hw*(.275 if wolf else .45),-hw*.246),hw*.074,hw*.117,pale,6)
        ear=skull+V(hw*.67*side,hw*.59,0)
        head_index=m.j
        if deer or wolf: m.joint("ear"+str(side),ear)
        dr=V(side*hw*(1.22 if deer or sheep or cow else .44),hw*(-.49 if sheep or name=='dog' else .23 if cow else 1.23),.034)
        m.tube([(ear+dr*k,hw*r,hw*r*.52) for k,r in [(0,.26),(.44,.48 if deer else .42),(.91,.21),(1.12,.025)]],dark,8)
        m.limb(ear+dr*.21+V(0,0,-hw*.184),ear+dr*.94+V(0,0,-hw*.12),hw*.265,hw*.04,color('cf8974'),6,.34)
        m.j=head_index
        if wolf or cat:
            m.limb(skull+V(side*hw*.72,-.044,-.03),skull+V(side*hw*1.35,-hw*.76,.072),hw*.53,.008,pale,6)
        if buck or cow:
            root=skull+V(.074*side,hw*.69,.017)
            arcs=[(0,0,0),(.11,.18,.036),(.248,.319,.13),(.351,.46,.259),(.373,.61,.387),(.314,.713,.465)] if buck else [(0,0,0),(.141,.057,0),(.211,.163,-.05)]
            path=[root+V(x*side,y,z) for x,y,z in arcs]
            horn=color('8d5933') if buck else pale
            for k,(a,b) in enumerate(zip(path,path[1:])):
                m.limb(a,b,.034-.006*k,.025-.005*k if k<len(path)-2 else .003,horn*min(2.,1+.36*k))
                if buck and k<4:
                    origin=b-(b-a)*.36
                    mid=origin+V(side*(.075-.02*k),.071,-.145+.035*k)
                    tip=mid+V(side*(.017-.031*k),.102+.05*(k%3),-.081+.041*k)
                    m.limb(origin,mid,.025,.014,color('ae7241'),7)
                    m.limb(mid,tip,.015,.001,color('dfb978'),7)
                    if k==2: m.limb(mid,mid+V(side*.109,.12,.026),.012,.001,color('deb477'),6)
    if cow:
        # Leder, Messingkante, offene Krempe und Klöppel.
        m.limb(pole+(skull-pole)*.423,pole+(skull-pole)*.594,.219,.215,color('87351e'),22,1.23)
        b=pole+V(0,-.196,-.292)
        m.tube([(b+V(0,k,0),r,r*.774) for k,r in [(-.123,.109),(-.101,.106),(-.072,.081),(.012,.065),(.033,.023)]],color('f7ac39'),18)
        m.oval(b+V(0,-.13,0),.033,.036,.031,eyes,sides=10)
        m.limb(b,b+V(0,.15,.043),.021,.022,color('4a2815'))
    if name=='dog':
        m.limb(pole+(skull-pole)*.28,pole+(skull-pole)*.47,w*.965,w*.97,color('ac2c1a'),12,1.19)
        m.oval(pole+V(0,-.099,-.278),.077,.081,.065,color('edab37'))
    m.joint('jaw',jaw)
    m.limb(jaw,muzzle+V(0,-hw*.31,.023),hw*.68,hw*.402,pale if not sheep else dark,9,.59)
    if pawed:
        m.limb(jaw+V(0,.01,0),muzzle+V(0,-hw*.16,.046),hw*.5,hw*.324,color('602433'),8,.37)
        m.oval(muzzle+V(0,-hw*.23,.073),hw*.27,.02,.095,color('c0514e'),sides=7,rings=4)
    if wolf:
        for side in (-1,1):
            p=muzzle+V(side*.06,-hw*.31,.049)
            m.limb(p,p+V(0,.058,0),.018,.001,highlight)
    m.joint('tail',tail)
    tip=tail+(V(0,.30,.67) if pet else V(0,-.46,.63) if wolf else V(0,-.66,.08) if cow else V(0,-.19,.152))
    bush=.053 if cat else .117 if pawed else .029 if cow else .082
    m.tube([(tail+(tip-tail)*k+V(0,(.165 if pet else -.064)*sin(pi*k),0),bush*r,bush*r*1.13)
            for k,r in [(0,.6),(.27,.96),(.62,1.03),(.9,.68),(1,.05)]],
           lambda p,k,i: (pale if deer or pet else dark) if k>=3 else fur,8)
    if cow: m.oval(tip,.051,.113,.049,dark)
    legs = []
    for side in (-1,1):
        for fore in (True,False):
            tag=('fore' if fore else 'hind')+('L' if side<0 else 'R')
            hip=(front if fore else back)+V(side*w*.601,0,0)
            knee=V(hip[0],hip[1]*.49,hip[2]+(.042 if fore else .143))
            foot=V(hip[0],.066,hip[2]+(-.038 if fore else .086))
            thick=.036 if fawn else .046 if deer or sheep else .068
            legs.append((tag,side,fore,hip,knee,foot))
            m.joint(tag,hip)
            if not smooth: m.tube([(hip+V(0,.1,0),thick*1.52,thick*2.25),
                    (hip,thick*1.98,thick*2.61),
                    (hip*.51+knee*.49+V(0,0,-.013 if fore else -.092),thick*1.35,thick*(1.9 if fore else 2.48)),
                    (knee+V(0,-.022,0),thick*.85,thick)],fur if not sheep else dark,8)
            m.joint(tag+'shin',knee)
            if not smooth: m.tube([(knee+V(0,.031,0),thick*.88,thick),(knee*.64+foot*.36,thick*.66,thick*.73),
                    (foot,thick*.7,thick*.7)],pale if pawed else dark,7)
            m.oval(foot+V(0,.032,0),thick*.81,thick*1.03,thick*.81,pale if pawed else dark,sides=6,rings=3)
            m.joint(tag+'foot',foot)
            if pawed:
                m.oval(foot+V(0,-.008,-.041),.08,.063,.12,pale,sides=8,rings=4)
                for k in (-1,0,1):
                    m.oval(foot+V(k*.037,-.024,-.122),.036,.037,.052,pale*.77,sides=5,rings=3)
            else:
                for k in (-1,1):
                    m.limb(foot+V(.014*k,.039,0),foot+V(.024*k,-.046,-.034),thick*.58,thick*.74,eyes,6,1.58)
    if smooth: pelt(m,name,pole,skull,front,back,w,h,L,hw,snout,legs)
    def frame(clip,phase):
        dead,alert,held=clip=="dead",clip=="alert",clip=="held"
        t=0. if dead else TAU*phase
        idle=clip=='idle'
        rest=clip=='lie'
        eat=clip=='eat'
        run=clip=='run'
        move=run or clip=='walk'
        howl=clip=='howl'
        snap=clip=='snap'
        pounce=sin(pi*phase)**6 if snap else 0
        drop=height-h*1.025 if rest else .051 if eat else 0.
        bounce=.086*sin(t+.27) if run else .024*sin(2*t) if move else .012*sin(t)
        shift=V(.018*sin(t) if move else 0,bounce-drop,-.182*pounce)
        pose={'body':(m.bind['body']+shift,quat(0))}
        bend=.027*sin(t*2)
        ang=.11*sin(t) if idle else .042*sin(t*2)
        gape=.025
        turn=.205*sin(t) if idle or rest else .022*sin(t)
        if dead:
            ang,bend,turn=-.83,-.25,-.11
        elif alert:
            ang,bend,turn=.39,.17,.061*sin(t)
        elif held:
            ang,bend,turn=-.48+.134*sin(t),-.42+.27*cos(t),.19*sin(t*2)
            gape=.17+.14*cos(t)
        elif eat:
            ang=-(2.53-slope)+.065*sin(t*2)
            bend=-.86+.087*cos(t*2)
            gape=.13+.102*cos(t*5)
            # Auf die Höhe der Schnauze absenken.
            low=pole[1]+neck*cos(slope-ang)+sin(bend)*snout-hw*.46*cos(bend)
            shift[1]=.093-low+.015*sin(2*t)
        elif rest:
            ang=-.46
            bend=-.17
        elif howl:
            ang=.64+.08*sin(t)
            bend=1.53+.053*cos(4*t)
            gape=.418+.07*sin(3*t)
        elif snap:
            ang=-.35*pounce
            bend=.09-.3*pounce
            gape=.042+.563*max(0,sin(t+.12))**3
        elif run:
            ang=-.41+.101*sin(t)
            bend=.01+.128*sin(t)
            gape=.3 if pawed else .035
        neckq=quat(ang,turn)
        newhead=pole+shift+rotate(neckq,skull-pole)
        headq=quat(bend,turn,.071*sin(t) if idle else 0)
        if deer or wolf:
            for side in (-1,1):
                key="ear"+str(side)
                # Ohren zum Geräusch drehen, abwechselnd zucken lassen.
                tilt=.46 if alert else -.44 if held or dead else .105*max(0,sin(t*2+side))**8
                pose[key]=(newhead+rotate(headq,m.bind[key]-skull),quat(bend-tilt*.72,turn+side*tilt,side*tilt))
        pose['neck']=(pole+shift,neckq)
        pose['head']=(newhead,headq)
        pose['jaw']=(newhead+rotate(headq,jaw-skull),quat(bend-gape,turn))
        pose['tail']=(tail+shift,quat(.1*sin(t*2)-(.84 if rest else 0.),(.64 if pet else .31)*sin(t*(3 if move else 1))))
        for tag,side,fore,hip,knee,foot in legs:
            top=hip+shift
            base=foot.copy()
            if held:
                swing=t*2+side*1.61+(1.24 if fore else 0)
                base[2]+=.24*sin(swing)
                base[1]+=.092+.057*cos(swing)+.065*sin(t+side)
            elif dead:
                base[1]+=.13+.072*side
                base[2]+=.18*side+(-.19 if fore else .04)
            elif move:
                phase0=(phase+(0 if fore else .47 if run else .245)+(.132 if run else .5)*(side==1))%1
                stance=.354 if run else .62
                if phase0<stance:
                    reach=phase0/stance-.5
                else:
                    swing=(phase0-stance)/(1-stance)
                    reach=.5-swing*swing*(3-2*swing)
                    base[1]+=(.233 if run else .117)*sin(pi*swing)**1.4
                base[2]+=reach*(.869 if run else .577)
            elif rest:
                base[2]+=-.276 if fore else -.31
                base[0]+=side*.105
            elif eat and fore:
                base[2]+=.172*side
            elif snap and fore:
                base[2]-=.21*pounce
                base[1]+=.092*sin(t)**2
            # Zwei Glieder zum Huf. Die hintere Ferse zeigt nach hinten.
            B=np.linalg.norm(knee-hip)
            C=np.linalg.norm(foot-knee)
            dir0=base-top
            D=np.linalg.norm(dir0)
            along=min(D*.58,(D*D+B*B-C*C)/(2*max(D,.001)))
            sideway=sqrt(max(0,B*B-along*along))
            normal=unit(V(0,dir0[2],-dir0[1]))
            mid=top+unit(dir0)*along+normal*sideway
            for key,origin,d0,d1 in [(tag,top,knee-hip,mid-top),(tag+'shin',mid,foot-knee,base-mid)]:
                q=quat(atan2(-d1[2],-d1[1])-atan2(-d0[2],-d0[1]),0,atan2(d1[0],max(.02,-d1[1])))
                pose[key]=(origin,q)
            pose[tag+'foot']=(base,quat(0.))
        if dead:
            # Feste Seitenlage um den Brustkorb, auch die Gelenkachsen mitdrehen.
            r=quat(0,0,1.51)
            for tag,(p,q) in pose.items():
                xyz=r[3]*q[:3]+q[3]*r[:3]+np.cross(r[:3],q[:3])
                pose[tag]=(V(0,w,0)+rotate(r,p-m.bind["body"]),V(*xyz,r[3]*q[3]-np.dot(r[:3],q[:3])))
        return pose

    times={'idle':3.2,'walk':1.02,'run':.59,'eat':2.8,'lie':3.6}
    if wolf: times.update(howl=2.3,snap=.64)
    if wolf or deer: times.update(dead=1.,alert=1.,held=.86)
    for clip,duration in times.items():
        frames=[frame(clip,k/32) for k in range(33)]
        m.clips[clip]=(duration,frames)
    m.export(name,scale)

if __name__ == '__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    import sys
    for species in sys.argv[1:] or KINDS: animal(species)
