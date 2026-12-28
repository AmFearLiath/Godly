"""Festplatz, sechs Denkmäler und der Himmelsthron, in Blender im Hintergrund erzeugt.
blender -b -P art/fest.py -- game/assets/models/decor
"""
import sys, math, random
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).parent))
from bestien import Shape, P, X, Y, Z, PI, S, gold, snow, blue, red, leaf, sculpt

bpy.ops.wm.read_factory_settings(use_empty=True)
def flower(s,p,a,c):
    for i in range(5): s.ball(Vector(p)+P(a*.69,i*1.257,0),a*.47,"cloth",6,4,c)
    s.ball(p,a*.45,"brass",7,4)

def folk(mist):
    wood="bark" if mist else "wood"
    wall="slate" if mist else "cut"
    dye=(.07,.26,.56) if mist else red
    def save(name): s.save(name+("_mist" if mist else ""))
    def eye(p,a):
        x,y,z=p
        if mist:
            for i in S:
                s.ball((x+i*a*.46,y,z),a*.56,"brass",8,5)
                s.ball((x+i*a*.46,y-a*.32,z),a*.3,"metal",7,5)
                s.rod((x+i*.26*a,y+.1*a,z+.18*a),(x+i*.89*a,y,z+a),a*.29,wood,sides=5,r2=.01)
            s.lathe((x,y-a*.32,z-.51*a),[(0,-.52*a),(.33*a,.08*a),(.13*a,.19*a)],"brass",5)
        else:
            s.spiral((x,y,z),a,"brass",w=a*.18,steps=17)
    for j in range(1,4):
        s=Shape()
        r=.45+j*.54
        h=.46+.52*j
        s.lathe((0,0,0),[(r,0),(r,.19),(r*.86,.26),(.79*r,h*.81),(r,h*.87),(r,h),(0,h)],wall,8 if mist else 16)
        for z in (.14,h*.86): s.lathe((0,0,z),[(r,.0),(r*1.02,.08)],"brass",16)
        for n in range(8):
            a=n*PI/4+PI/8
            s.rod(P(.81*r,a,.22),P(.81*r,a,h*.89),.053,wood,sides=6)
        eye((0,-r*.87,h*.5),.216*h)
        save("plinth_"+str(j))
    s=Shape()
    for j in range(23):
        a=j*PI*2/23
        s.ball(P(.8,a,.14),.19,"moss",7,4)
        if j%2: flower(s,P(.8,a,.31),.14,snow if j%3 else dye)
    save("wreath")
    s=Shape()
    for j in range(5):
        h=.26+j*.063
        p=P(.34,j*1.257,0)
        s.lathe(p,[(.12,0),(.09,h),(.0,h)],"cloth",7,snow)
        s.ball(p+Vector((0,0,h+.075)),.06,"ember",6,4,snow,1.9)
    save("candles")
    s=Shape()
    s.lathe((0,0,0),[(.38,0),(.42,.09),(.22,.24),(.64,.42),(.74,.67),(.6,.64),(.49,.42),(0,.31)],"brass",16)
    for j in range(6): s.ball(P(.38,j*1.047,.62),.19,"cloth",8,5,dye if j%2 else gold)
    save("offering")
    s=Shape()
    s.rod((0,0,0),(0,0,2.1),.061,wood,wood)
    s.ball((0,0,2.14),.118,"brass")
    for j in range(5):
        pt=lambda u,h: (u,math.sin(5*u)*.12,h-.14*u)
        a=j*.26
        s.cloth([[pt(a,1.23),pt(a+.26,1.23),pt(a+.26,1.99),pt(a,1.99)]],dye if j<4 else gold)
    eye((.49,-.037,1.55),.18)
    save("pennant")
    s=Shape()
    s.box((0,0,.33),(1.6,.24,.63),wood,bevel=.082)
    s.box((0,-.135,.33),(1.47,.05,.51),"brass")
    for i in range(4): s.box((-.12,-.17,.17+i*.103),(1.12-.07*i,.03,.032),wall)
    eye((.51,-.188,.31),.133)
    save("tablet")


def statue(ape,pose):
    s=Shape()
    stone="marble" if ape else "cut"
    asleep=pose=="sleep"
    flop=pose=="oops"
    z=.64 if asleep or flop else 1.35
    y=-1.24 if asleep else -.73
    head=z+(.02 if asleep else .28 if flop else .95)
    def ball(x,y,z,a,t=1,m=stone):
        s.ball((x,y,z),a,m,13,8,snow,t)
    ball(0,.27,z,.89,.76 if asleep else 1.14)
    ball(0,-.28,z+.14,.77)
    for i in S:
        arm=[(i*.64,-.26,z+.18),(i*.96,-.63,z*.74),(i*.82,-1.34,.32)]
        if not asleep and not flop and i==1: arm=[arm[0],(1.,-.51,z+.87),(.98,-.87,z+1.74)]
        if flop: arm=[arm[0],(i*1.12,-.68,.37),(i*.96,-1.13,.24)]
        s.line(arm,.29,stone,10,.19)
        p=arm[-1]
        ball(*p,.31)
        for j in range(3): ball(p[0]+(j-1)*.17,p[1]-.23,p[2]-.07,.097,1.19,"brass")
        ball(i*.65,.69,z*.63,.49,.73 if asleep else 1.16)
        ball(i*.6,.37,.22,.37,.72)
    ball(0,y,head,.69)
    for i in S:
        if ape:
            ball(i*.66,y,head,.27,.95,"brass")
            ball(i*.3,y-.29,head-.17,.46)
        else:
            s.rod((i*.41,y,head+.32),(i*.69,y+.13,head+1.04),.311,stone,sides=7,r2=.041)
            for j in range(4): s.rod((i*.48,y+.11*j,head+.12),(i*.79,y+.04*j,head-.5-.12*j),.28,stone,sides=7,r2=.02)
        ball(i*.279,y-.61,head+.085,.103,.25 if asleep else 1.12,"metal")
        s.rod((i*.14,y-.58,head+.2),(i*.51,y-.59,head+(.32 if not flop else .14)),.058,"brass","brass")
    ball(0,y-.61,head-.196,.35 if ape else .42,.71)
    ball(0,y-(.9 if ape else 1.),head-.071,.18,.71,"metal")
    if ape:
        knots=[(0,1.02,z),(.78,1.58,z+.16)]
        for j in range(19):
            a=j*.45-PI/2
            rad=1.-j*.037
            knots.append((1.16+rad*math.cos(a),1.69,z+1.14+rad*math.sin(a)))
        s.line(knots,.186,stone,9,.087)
    else:
        s.line([(0,.84,z),(-.78,1.38,z+.1),(-1.27,1.44,z+.72),(-1.49,1.24,z+.88)],.37,stone,8,.084)
    if flop:
        # Der glorreiche Augenblick, in dem der Eimer auf den Kopf fiel.
        s.lathe((0,y,head+.16),[(.83,0),(.87,.1),(.67,1.),(0,1.)],"brass",16)
        s.ball((0,y-.88,head-.46),.16,"brass",8,5,snow,.52)
    if pose=="hero":
        for j in range(9): s.ball(P(.54,j*PI*2/9,0)+Vector((0,y,head+.56)),.136,"brass",7,4)
    for v in range(len(s.v)): s.v[v]=Vector(s.v[v])
    low=min(v.z for v in s.v)
    for v in s.v: v.z-=low
    s.save("statue_"+("ringel" if ape else "brumm")+"_"+pose)


def throne(mood):
    s=Shape()
    goldwork="metal" if mood==2 else "brass"
    mat=["cut","marble","slate"][mood]
    gem=["glass","glowing","ember"][mood]
    cloth=[blue,gold,red][mood]
    for j in range(5):
        s.lathe((0,0,.32*j),[(5.-.49*j,0),(4.9-.49*j,.34),(0,.34)],mat,16)
        s.lathe((0,0,.32*j+.26),[(5.-.49*j,0),(4.99-.49*j,.067)],goldwork,16)
    s.box((0,.42,2.3),(4.68,3.8,1.42),mat,bevel=.16)
    s.box((0,.21,3.18),(4.34,3.08,.41),"cloth",bevel=.18,shade=cloth)
    s.box((0,1.79,5.1),(4.38,.68,5.88),mat,X(-.08),.24)
    s.box((0,1.31,5.17),(3.4,.51,5.04),"cloth",X(-.08),.17,shade=cloth)
    for i in S:
        s.box((i*2.08,.0,3.49),(.59,3.51,1.17),goldwork,bevel=.21)
        s.ball((i*2.07,-1.45,4.14),.51,gem)
        for j in range(6):
            a=.21+j*.169
            s.rod((i*1.71,1.94,3.56+j*.36),(i*(2.+math.sin(a)*(3.1-j*.24)),2.07,8.35-j*.14),.42,goldwork,sides=7,r2=.026)
        if mood==1:
            for j in range(13): flower(s,(i*2.17,1.04,j*.38+3.13),.24,snow if j%2 else red)
        if mood==2:
            s.line([(i*1.52,1.1,7.23),(i*2.67,1.29,8.61),(i*2.44,1.03,9.79)],.56,mat,9,.03)
    for j in range(24):
        p=lambda r,n: P(r,(j+n)*PI/12,0).xzy+Vector((0,1.,7.14))
        s.rod(p(1.74,0),p(1.74,1),.119,goldwork,sides=8)
        s.rod(p(1.81,0),p(2.49 if j%2 else 2.92,0),.16,goldwork,sides=5,r2=.01)
    s.spiral((0,.74,7.13),1.39,gem,w=.142,steps=45)
    s.save("godsthrone"+["","_light","_dark"][mood])

def prop(k):
    s=Shape()
    def rod(p,q,a,m="wood",t=None):
        s.rod(p,q,a,m,m,8,t)
    if k in ("fiddle","hurdy"):
        for j in S:
            s.ball((0,j*.088,0),.139 if k=="fiddle" else .19,"wood",12,6,(.9,.46,.24),.4)
        rod((0,.1,0),(0,.57,0),.044)
        for j in S:
            rod((.04*j,-.19,.066),(.02*j,.48,.06),.006,"brass")
            rod((0,.47+j*.03,0),(.108*j,.47+j*.03,0),.018,"brass")
        if k=="hurdy":
            rod((0,-.17,0),(0,-.33,0),.025,"metal")
            rod((0,-.33,0),(.1,-.33,.07),.022,"brass")
            for j in range(7): s.box((.13,-.09+j*.044,.04),(.13,.027,.039),"paper")
    if k=="bow": rod((-.36,0,0),(.36,0,.0),.013)
    if k in ("drum","bucket"):
        a=.205 if k=="drum" else .142
        s.lathe((0,0,0),[(a*.91,0),(a,.29),(0,.29)],"leather" if k=="drum" else "wood",16)
        for h in [.036,.26]: rod((0,0,h),(0,0,h+.029),a*1.04,"brass")
        if k=="drum":
            rod((0,0,.285),(0,0,.306),a,"paper")
            for j in range(8):
                rod(P(a,j*PI/4,.24),P(a,j*PI/4+.34,.07),.01,"brass")
        else:
            s.line([(.14,0,.26),(.106,0,.43),(0,0,.49),(-.106,0,.43),(-.14,0,.26)],.011,"metal")
            s.ball((0,0,.3),a*.93,"glass",10,5,blue,.12)
    if k in ("claves","stick"):
        rod((0,-.102,0),(0,.25,0),.024)
        if k=="stick": s.ball((0,.26,0),.044,"leather")
    if k=="flute":
        rod((0,0,0),(0,-.61,0),.023,"thatch",.047)
        for j in range(5): s.ball((0,-.16-j*.069,.035),.012,"metal",6,4)
        for j in S: rod((0,-.38+j*.19,0),(0,-.4+j*.19,0),.049,"brass")
    if k=="horn":
        s.line([(0,0,0),(0,-.26,-.04),(0,-.47,-.02),(0,-.62,.08),(0,-.74,.22)],.034,"brass",10,.163)
        rod((0,-.73,.21),(0,-.76,.25),.172,"metal")
    if k=="apron":
        s.cloth([[(-.138,-.18,1.36),(.138,-.18,1.36),(.236,-.2,.72),(-.236,-.2,.72)]],(.67,.35,.17),"leather")
        for j in S:
            s.line([(j*.114,-.18,1.28),(j*.146,-.045,1.45),(j*.15,.097,1.33)],.026,"leather")
            s.ball((j*.097,-.22,1.3),.023,"brass")
        s.box((0,-.216,.91),(.26,.06,.18),"leather",bevel=.021)
        s.spiral((0,-.25,.95),.063,w=.008,steps=13)
    if k=="brush":
        s.box((0,0,0),(.18,.32,.073),"wood")
        for j in range(7): s.box((0,-.13+.044*j,-.067),(.16,.032,.066),"thatch")
        rod((0,.11,0),(0,.41,0),.032)
    if k=="garland":
        for i in S: rod((i*2.7,0,0),(i*2.7,0,3.8),.07)
        point=lambda x:(x,0,3.06+x*x*.078)
        for j in range(12):
            x=-2.7+.45*j
            rod(point(x),point(x+.45),.026)
            t=point(x)[2]
            s.cloth([[(x,0,t),(x+.37,0,t),(x+.235,-.05,t-.5),(x+.134,-.05,t-.5)]],[red,blue,snow,gold][j%4])
    if k=="straw":
        rod((0,0,0),(0,0,1.95),.079)
        for j in range(18):
            a=j*PI/9
            rod(P(.51,a,.12),P(.18,a,1.61),.077,"thatch")
        s.ball((0,0,1.64),.33,"thatch")
        rod((-.7,0,1.32),(.7,0,1.32),.127,"thatch")
        rod((0,0,1.89),(0,0,1.95),.51,"thatch")
        rod((0,0,1.94),(0,0,2.13),.24,"thatch")
        for j in S: s.ball((j*.104,-.31,1.69),.04,"metal",7,5)
    if k=="owlmask":
        s.ball((0,0,0),.21,"bark",9,6,snow,1.03)
        for i in S:
            s.rod((i*.108,0,.07),(i*.217,0,.27),.093,"bark",sides=6,r2=.005)
            s.ball((i*.089,-.171,.04),.084,"brass")
            s.ball((i*.089,-.224,.04),.049,"metal")
        s.rod((0,-.203,.01),(0,-.24,-.116),.046,"brass",sides=5,r2=.003)
    s.save("fest_"+k)

for m in [False,True]:
    folk(m)
    for name in ["sleep","oops","hero"]: statue(m,name)
for n in range(3): throne(n)
for k in "fiddle hurdy bow drum bucket claves stick flute horn apron brush garland straw owlmask".split(): prop(k)
sculpt("lamp",0).save("fest_lantern")
sculpt("ladder",0).save("fest_ladder")
