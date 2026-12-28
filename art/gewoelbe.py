"""Reliefbilder, Kultgegenstände und Bauphasen des Göttersaals.
blender -b -P art/gewoelbe.py -- game/assets/models/hall
"""
import sys, math, random, bpy
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).parent))
from bestien import Shape,P,PI,X,Y,Z,S
bpy.ops.wm.read_factory_settings(use_empty=True)
M,G,B,F="marble","brass","glowing","ember"
def ball(p,r,m=G,h=1,n=9): s.ball(p,r,m,n,5,(1,1,1),h)
def rod(p,q,r,m=G,t=None,n=7): s.rod(p,q,r,m,m,n,t)
def slab(p,size,m=M,q=None):
    if q is None: s.box(p,size,m,bevel=.024)
    else: s.box(p,size,m,q,.024)
def ring(p,r,w,m=G,vertical=False,n=28):
    a=Vector(p)
    pts=[a+(X(PI/2)@P(r,i*PI*2/n,0) if vertical else P(r,i*PI*2/n,0)) for i in range(n+1)]
    s.line(pts,w,m,5)
def fit(w,d,h):
    s.v=[Vector(v) for v in s.v]
    for i,edge in enumerate((w,d,h)):
        low=min(v[i] for v in s.v)
        scale=edge/(max(v[i] for v in s.v)-low)
        for v in s.v: v[i]=(v[i]-low)*scale-(edge*.5 if i!=2 else 0)

def relief(k):
    slab((0,0,.4),(1.2,.055,.8))
    def dot(x,y,r=.035,m=G): ball((x,-.069,y),r,m)
    def line(*points,w=.025,m=G):
        s.line([(x,-.071,y) for x,y in points],w,m,7)
        for p in points: dot(*p,w,m)
    def human(x,y,dx=0,ang=0):
        v=lambda a,b:(x+a*math.cos(ang)-b*math.sin(ang),y+b*math.cos(ang)+a*math.sin(ang))
        dot(*v(0,.35),.061)
        line(v(0,.27),v(0,.12),w=.05)
        for i in S:
            line(v(0,.23),v(.13*i,.29+dx*i))
            line(v(0,.12),v(.119*i,0))
    def star(x,y,r=.13):
        for j in range(4): line((x,y),(x+r*math.cos(j*PI/2),y+r*math.sin(j*PI/2)),w=.018)
        dot(x,y,r*.464)
    def house(x=0,z=.13,fire=False):
        for i in S: line((x+i*.23,z),(x+i*.23,z+.24),(x,z+.43))
        line((x-.1,z),(x-.1,z+.13),(x+.1,z+.13),(x+.1,z))
        if fire:
            for j in range(3):
                a=x-.1+j*.13
                line((a,z+.2),(a+.067,z+.36),(a-.02,z+.47),(a+.06,z+.54),m=F)
    for i in S:
        line((i*.566,.04),(i*.566,.76),w=.013)
        line((-.566,.4+.36*i),(.566,.4+.36*i),w=.013)
        for j in S: dot(.531*i,.4+.317*j,.029)
    if k=="miracle":
        s.spiral((0,-.077,.4),.266,w=.027)
        for i in S: star(i*.393,.4+i*.12,.079)
    if k=="storm":
        for j in range(5): dot((j-2)*.13,.53+.07*math.sin(j*.73),.107)
        line((0,.51),(-.11,.29),(.076,.29),(-.036,.112),m=F)
        for i in S: line((i*.27,.33),(i*.3,.2))
    if k=="build":
        house(-.06)
        line((.33,.16),(.33,.638),(-.36,.638),(-.36,.49))
        line((.22,.37),(.33,.57))
    if k=="rescue":
        human(-.27,.22,.036)
        human(.22,.094,.13,-.033)
        line((-.148,.54),(.09,.265))
        for j in range(4): line((.11*j,.17),(.11*j+.054,.213),(.11*j+.104,.17),m=B,w=.018)
    if k=="destruction": house(fire=True)
    if k=="birth":
        dot(.06,.431,.135)
        line((-.37,.378),(-.24,.19),(.17,.19),(.38,.41),(-.37,.378))
        for i in S: line((i*.12,.19),(i*.23,.11))
        star(-.25,.573,.073)
    if k=="wedding":
        for i in S: ring((.136*i,-.063,.35),.19,.039,G,True,16)
        star(0,.59,.08)
    if k=="contest":
        line((-.196,.64),(-.138,.39),(0,.31),(.138,.39),(.196,.64),(-.196,.64))
        line((0,.31),(0,.16))
        line((-.14,.16),(.14,.16))
        for i in S: line((i*.16,.53),(i*.3,.59),(i*.27,.43),(i*.139,.39))
    if k=="dispute":
        for i in S:
            human(.326*i,.18,.04)
            line((i*.26,.31),(-i*.096,.66))
        star(0,.566,.078)
    if k=="conversion":
        human(.24,.14,.08)
        line((-.47,.17),(-.19,.17))
        line((-.36,.16),(-.36,.48),(-.26,.56))
        star(-.18,.56,.14)
    if k=="feast":
        for i in S: human(.274*i,.114,0,i*.15)
        line((0,.15),(0,.63))
        for j in range(7): dot((j-3)*.14,.63-.02*(j-3)**2,.039)
    if k=="find":
        line((-.23,.35),(0,.12),(.23,.35),(.138,.49),(-.14,.49),(-.23,.35),(.23,.35))
        star(.24,.563,.08)
        star(-.34,.33,.06)
    if k=="chance":
        human(-.18,.227,.13,-.92)
        dot(.232,.211,.096)
        dot(.327,.322,.058)
        line((.33,.38),(.376,.43),m=F)
        line((.11,.21),(.02,.34))
        for i in S: line((.24+i*.04,.17),(.24+i*.05,.104),w=.012)
    if k=="disgrace":
        human(-.23,.14,.067,-.136)
        dot(.21,.29,.151)
        line((.144,.49),(.28,.49))
        line((-.42,.62),(-.09,.61),(-.19,.69),(-.31,.61))
    if k=="next": star(0,.4,.081)
    if k=="legend":
        for j in range(5): line((-.41,.19+.1*j),(.23+.09*math.sin(j*2.6),.19+.1*j),w=.013)
        dot(.35,.22,.088,F)
    fit(1.2,.114,.8)
    s.save("fries_"+k)

for key in "miracle storm build rescue destruction birth wedding contest dispute conversion feast find chance disgrace next legend frame".split():
    s=Shape()
    relief(key)

def sculptor():
    global s
    s=Shape()
    for i in S:
        for j in range(3): rod((i*(1.55+.41*j),-.34,.51),(i*(1.55+.41*j),-.34,3.2),.043,G)
        for k in range(7):
            a=k*PI/6
            ball((i*(2.45+.22*math.sin(a)),-.24,3.41+math.cos(a)*.35),.069)
        for j in range(8):
            z=.72+.31*j
            slab((i*2.39,-.37,z),(.124,.12,.124),G,Y(PI/4))
    for j in range(25):
        a=j*PI/24
        at=lambda r,h,d=-.36:(r*math.cos(h),d,3.2+r*math.sin(h))
        rod(at(2.28,a),at(2.48,a),.086,G,.013)
        ball(at(2.41,a),.047,B)
        if j==24: continue
        for radius in (1.58,2.29,2.38):
            rod(at(radius,a),at(radius,a+PI/24),.036)
    for i in S:
        s.line([(i*2.78,-.31,.42),(i*2.51,-.31,.73),(i*2.51,-.31,1.52)],.11,G,7,.037)
        for j in range(6):
            a=.57+j*.091
            rod((i*.43,-.29,5.1),(i*(1.91-.17*j),-.29,5.16+j*.156),.103,G,.02)
    ring((0,-.31,5.42),.59,.08,G,True)
    s.spiral((0,-.39,5.42),.47,B,w=.041)
    s.save("tracery")
    s=Shape()
    for j in range(12):
        a=j*PI/6
        for i in S:
            root=P(2.91,a+.123*i,1.19)
            for k in range(5): rod(root,P(3.14+k*.049,a+i*(.083-.021*k),1.205),.034,G,.008)
        ball(P(2.9,a,1.21),.085,B)
    for r in (2.59,2.87,3.08): ring((0,0,1.16),r,.034,G,n=64)
    s.save("astrolabe")
    for j in range(16):
        s=Shape()
        n=4+j%5
        for a,b,h,g in [(1,.69,0,.079),(.69,.46,.079,.157),(.46,0,.157,.157)]:
            p=lambda r,i,z: Vector((math.cos(i*2*PI/n+j*.42)*r*(.18+.012*(j%3)), -z,math.sin(i*2*PI/n+j*.42)*r*(.185+.018*(j//5))))
            for k in range(n):
                pts=[p(a,k,h),p(a,k+1,h),p(b,k+1,g),p(b,k,g)]
                if not b: pts=pts[:3]
                s.face(pts,B,[(0,0),(1,0),(1,1),(0,1)][:len(pts)])
        s.save("cut_%02d"%j)
    s=Shape()
    for i in S:
        for j in range(4):
            x=i*(2.28+j*.349)
            rod((x,1.14,0),(x,1.14,3.2-.17*j),.132,M)
            ball((x,1.14,3.2-.17*j),.17,G)
            slab((x,1.14,.29),(.36,.44,.58))
    for j in range(5):
        a=-1.24+j*.62
        q=P(2.46,a-PI/2,.22)
        s.lathe(q,[(.36,0),(.38,.08),(.29,.21),(.28,.29),(0,.31)],G,14)
        ring(q+Vector((0,.21,.46)),.269,.051,G,True,16)
        ball(q+Vector((0,.22,.46)),.245,M)
    for j in range(11):
        a=-PI*.5+j*.571
        v=P(1.69,a,.515)
        ball(v,.102,G,.14)
        for t in range(3): ball(v+P(.139,a+.45+t*.715,.005),.047,G,.26)
    ring((2.61,-.87,.112),.39,.086,G)
    ball((2.66,-1.34,.138),.14,B)
    ball((-2.64,-.83,.38),.384,G)
    ring((-2.64,-.83,.38),.391,.028,B,True)
    rod((-3.28,-1.5,.13),(-2.51,-1.81,.13),.089,M)
    for i in S:
        for x,y in [(-3.28,-1.5),(-2.51,-1.81)]: ball((x,y+.116*i,.122),.126,M)
    s.save("reliquary")
    for i in range(6):
        s=Shape()
        rad=.737
        for j in range(8+i*2):
            a=j*PI/(4+i)
            rod(P(rad,a,0),P(rad,a,.26+.068*i),.071,G,.033)
            if j%2==0: ball(P(rad,a,.274+.068*i),.058,B)
        ring((0,0,.06),.78,.057)
        if i==0: s.lathe((0,0,0),[(.11,0),(.34,.21),(.38,.25)],G)
        elif i==1:
            for j in range(5):
                s.lathe(P(.42,j*PI*.4,0),[(0,.0),(.12,.25),(0,.4+.06*j)],B,5)
        elif i==2:
            for j in S:
                for t in range(4): rod((0,.22,.14),(j*(.82-.1*t),.23,.51+.19*t),.109,G,.014)
        elif i in (3,4):
            for j in S:
                rod((.62*j,.39,0),(.62*j,.39,.87),.105,M)
                ball((.62*j,.39,.87),.139,G)
            ring((0,.43,.98),.59,.062,G,True)
            if i==4:
                for j in range(14): rod(P(.59,j*PI/7,0).xzy+Vector((0,.43,.98)),P(.82,j*PI/7,0).xzy+Vector((0,.43,.98)),.084,G,.009)
        else:
            slab((0,0,.26),(1,.78,.41))
            slab((0,.34,.96),(1.07,.2,1.59),M)
            for j in S: slab((.48*j,0,.57),(.14,.81,.39),G)
            ring((0,.38,1.51),.64,.072,G,True)
            for j in range(22):
                rod(P(.65,PI*j/11,0).xzy+Vector((0,.39,1.51)),P(.96+(j%2)*.12,PI*j/11,0).xzy+Vector((0,.39,1.51)),.064,G,.007)
        s.save("altar%d"%i)
    s=Shape()
    for j in range(8):
        a=j*PI/8
        q=lambda t:(5.36*math.cos(t),3.7,3.47+2.72*math.sin(t))
        rod(q(a),q(a+PI/8),.25,M)
        for k in S:
            rod((q(a)[0],3.71+k*.19,q(a)[2]),(q(a+PI/8)[0],3.71+k*.19,q(a+PI/8)[2]),.088)
        for i in range(3):
            off=a+PI*i/24
            ball(q(off),.27,G,.72)
    s.save("arcade")
    s=Shape()
    for j in range(15):
        a=j*PI/14
        s.line([(5.12*math.cos(a)*math.cos(t*.157),4+1.6*math.sin(a),3.42+3.71*math.sin(t*.157)) for t in range(11)],.071,G,6,.041)
    for j in range(9):
        x=j-4
        rod((x,4.12,1),(x,4.12,2.17+.55*(4-abs(x))),.167,M)
        for i in S: rod((x+i*.21,4.12,1),(x+i*.21,4.12,1.87+.55*(4-abs(x))),.079)
    s.save("choir")
sculptor()

def places():
    global s
    for dark in (True,False):
        s=Shape()
        for side in S:
            x=4.37*side
            if dark:
                for j in range(13):
                    p=Vector((x+.087*math.sin(j*.5),2.88,5.25-.288*j))
                    n=len(s.v)
                    ring(p,.167,.037,G,True,9)
                    if j%2: s.v[n:]=[p+Z(1.17)@(v-p) for v in s.v[n:]]
                s.lathe((x,2.88,1.02),[(.15,0),(.38,.23),(.61,.33),(.71,.61),(.62,.67),(.49,.51),(0,.48)],G)
                for j in range(12):
                    p=P(.42,j*PI/6,1.62)+Vector((x,2.88,0))
                    rod(p,p+Vector((.12*side,0,.39+.26*math.sin(j*2.35))),.122,F,.006)
            else:
                s.lathe((x,2.88,0),[(.88,0),(.86,.42),(.76,.56),(.16,.56),(.106,1.67),(.52,1.84),(.58,2.),(.12,2.)],M)
                for j in range(7):
                    q=P(.69,j*PI/3.5,0)
                    s.line([Vector((x,2.88,2.12+.6*t-2.16*t*t))+q*t for t in (0,.25,.5,.75,1.)],.026,B,5,.014)
                for j in range(25):
                    a=j*.78
                    center=Vector((x+.48*math.sin(a*.41),3.29+.17*math.sin(a),j*.22))
                    if j: rod(last,center,.043,G,.026,5)
                    last=center
                    if j%2==0:
                        for k in range(5): ball(center+P(.13,k*1.257,0).xzy,.098,M,n=6)
                        ball(center+Vector((0,-.076,0)),.068,G,n=6)
        s.save("iron" if dark else "spring")
        s=Shape()
        for side in S:
            for j in range(16):
                for i in range(6):
                    def pt(a,b):
                        x=a/16
                        y=b/6
                        cut=abs(math.sin(a*7.7))**5 if dark else .22*math.sin(x*6.)
                        return (side*(3.52+x*1.81+.28*math.sin(y*PI)),3.16+.159*math.cos(28*x+y),5.79-y*(4.42-cut))
                    s.cloth([[pt(j,i),pt(j+1,i),pt(j+1,i+1),pt(j,i+1)]],(1,1,1),M,.015)
        s.save("torn" if dark else "drape")
    s=Shape()
    for j in range(7):
        a=j*PI*2/7
        ball(P(.24,a,0),.125,M,.88)
    s.lathe((0,0,.13),[(.32,0),(.22,.37),(.32,.44),(0,1.39)],M,6)
    s.save("peak")
    s=Shape()
    rod((0,0,0),(0,0,.44),.063)
    for i in range(3): rod((0,0,.19+.22*i),(0,0,.81+.21*i),.39-i*.066,M,.004)
    s.save("pine")
    for mist in (False,True):
        s=Shape()
        slab((0,0,.36),(1,.81,.72))
        for i in S:
            slab((i*.34,0,1.11 if mist else .89),(.99,1.24,.17),G,Y(i*(1.07 if mist else .63)))
            if mist: ball((i*.136,-.41,.7),.132,B)
        slab((0,-.44,.25),(.29,.12,.52),G)
        s.save("mist_village" if mist else "valley")
    s=Shape()
    ball((0,0,0),.082,M)
    for side in S:
        rod((0,0,0),(side*.23,0,.18),.088,M,.004)
        rod((side*.17,0,.144),(side*.41,0,.11),.041,M,.002)
    s.save("dove")
places()
