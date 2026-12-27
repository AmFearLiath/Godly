"""Handelskarren, Esel und Ladungen. Deichsel und Drehpunkte im lokalen Raum.
blender -b -P art/handel.py -- game/assets/models/decor"""
import bpy
import math
import os
import sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape

bpy.ops.wm.read_factory_settings(use_empty=True)
S = (-1, 1)
HIDE, COOL, MILK = (.30, .179, .121), (.08, .045, .032), (.98, .83, .61)
INK, RED, BLUE = (.023, .013, .018), (.74, .051, .012), (.033, .229, .33)


def blob(s, at, size, tint, axis="X", angle=0, n=10):
    start = len(s.v)
    s.ball(at, 1., "paper", n, max(4, n//2), tint)
    tilt = Matrix.Rotation(angle, 3, axis)
    for i in range(start,len(s.v)):
        s.v[i] = Vector(at) + tilt @ ((s.v[i] - Vector(at)) * Vector(size))


def cart(s):
    # Grüner Kasten, rot lackierte Längsleisten, geschmiedete Beschläge
    for j in range(6):
        s.box(((j-2.5)*.212,0,.68),(.205,1.94,.127),"wood",bevel=.014,seed=j)
    s.rod((-.85,0,.502),(.85,0,.502),.096,"wood","wood")
    for d in S:
        s.rod((.55*d,.78,.529),(.36*d,-2.62,.965),.074,"wood","brass",7,.045)
        for i in range(3):
            s.box((d*(.603+i*.025),0,.81+i*.16),(.079,1.94,.149),"paper",bevel=.013,shade=BLUE)
            s.box((0,d*.912,.81+i*.16),(1.2,.087,.149),"wood",bevel=.01)
        s.box((d*.66,0,1.225),(.116,2.1,.084),"paper",bevel=.018,shade=RED)
        for i in [-.88,0,.88]:
            s.box((d*.664,i,1.01),(.091,.097,.632),"wood",Matrix.Rotation(d*.11,3,'Y'),.015)
            for z in (.808,1.181):
                s.ball((d*(.70+.127*(z-.8)),i,z),.037,"brass",7,4)
        s.rod((d*.65,.98,.778),(d*.65,.98,1.531),.029,"wood","brass")
        s.ball((d*.65,.98,1.543),.059,"brass",7,4)
    s.spiral((0,-.979,1.),.155,w=.019)
    s.save("trade_wagon")


def wheel(s):
    # Rad und Nabe drehen sich gemeinsam um die X-Achse.
    for i in range(10):
        a = i * math.tau/10
        s.rod((0,0,0),(0,.44*math.cos(a),.44*math.sin(a)),.044,"wood",sides=6,r2=.031)
    for mat,r,w in [("wood",.441,.062),("metal",.488,.018)]:
        path = [(0,r*math.cos(j*math.tau/22),r*math.sin(j*math.tau/22)) for j in range(23)]
        s.line(path,w,mat,7)
    s.rod((-.116,0,0),(.116,0,0),.123,"wood","metal",10)
    s.rod((-.135,0,0),(.135,0,0),.081,"brass","brass",9)
    s.save("trade_wheel")


def donkey(s):
    # Halfter, Blesse und schlappe Ohren. Die Beine haben eigene Hüftgelenke.
    blob(s,(0,0,.889),(.309,.658,.347),HIDE,n=16)
    blob(s,(0,-.445,1.091),(.233,.261,.421),HIDE,angle=.414,n=14)
    blob(s,(0,-.37,1.228),(.08,.106,.315),COOL,angle=.42)
    blob(s,(0,-.663,1.427),(.24,.316,.257),HIDE,angle=.29,n=16)
    blob(s,(0,-.902,1.301),(.193,.212,.153),MILK,angle=.31,n=14)
    blob(s,(0,-.915,1.472),(.064,.061,.137),MILK,angle=.48)
    s.line([(-.112,-1.052,1.24),(0,-1.082,1.209),(.108,-1.055,1.245)],.013,"leather",5)
    for d in S:
        blob(s,(d*.164,-.564,1.804),(.087,.072,.264),COOL,'Y',d*.303,n=12)
        blob(s,(d*.172,-.612,1.814),(.05,.037,.197),(.674,.242,.191),'Y',d*.303)
        blob(s,(d*.089,-1.079,1.352),(.035,.024,.021),COOL)
        blob(s,(d*.199,-.816,1.492),(.05,.064,.071),MILK)
        blob(s,(d*.217,-.85,1.493),(.035,.041,.052),INK)
        blob(s,(d*.236,-.878,1.519),(.013,.012,.014),(1,1,1),n=7)
        blob(s,(d*.211,-.802,1.581),(.031,.084,.023),COOL,angle=d*.27)
        s.line([(d*.16,-.503,1.564),(d*.22,-.734,1.401),(d*.184,-.93,1.321)],.022,"leather",6)
        s.line([(d*.342,-.433,.912),(d*.287,-.259,1.107),(d*.09,-.242,1.264)],.036,"leather",7)
        s.ball((d*.326,-.436,.91),.067,"brass",8,5)
    s.line([(-.18,-.935,1.313),(0,-.98,1.439),(.18,-.935,1.313)],.023,"leather",6)
    for i in range(5):
        blob(s,((i-2)*.049,-.673,1.665),(.037,.129,.072),COOL,angle=i*.129)
    s.line([(0,.549,1.005),(.05,.737,.932),(.09,.836,.583)],.037,"leather",7)
    blob(s,(.09,.84,.519),(.06,.069,.132),COOL)
    blob(s,(0,-.12,1.187),(.242,.269,.094),RED,n=12)
    for d in S:
        s.line([(d*.36,-.43,.93),(d*.316,.15,.915),(d*.19,.563,.9)],.032,"leather",6)
    s.save("trade_donkey")
    leg = Shape()
    blob(leg,(0,0,-.119),(.121,.143,.235),HIDE,angle=.12)
    blob(leg,(0,.015,-.407),(.066,.075,.22),HIDE,angle=-.12)
    blob(leg,(0,-.017,-.606),(.067,.07,.111),MILK)
    blob(leg,(0,-.04,-.704),(.079,.111,.075),INK)
    leg.save("trade_hoof")


def cargo():
    s = Shape()
    for d in S:
        for i in range(3):
            s.rod((d*.273,-.91,1.+i*.242),(d*.273,.93,1.+i*.242),.146,"bark","wood",9)
    for y in [-.57,.57]:
        s.line([(-.506,y,.84),(-.39,y,1.582),(0,y,1.648),(.393,y,1.582),(.506,y,.84)],.031,"leather",6)
    s.save("trade_timber")
    s = Shape()
    for i in range(3):
        for d in S:
            for j in range(2):
                k = i*5+j*3+d
                s.box((.261*d,(i-1)*.517,.902+.329*j),(.5,.501,.335),"cut",Matrix.Rotation(.08*k,3,'Z'),.062,.037,shade=(.72,.69,.66),seed=k)
    s.save("trade_quarry")
    s = Shape()
    for d in S:
        s.lathe((d*.26,.491,.78),[(.174,0),(.274,.268),(.215,.551),(.081,.626),(.14,.74),(.0,.721)],"cloth",10,MILK)
        s.lathe((d*.26,.491,1.371),[(.12,0),(.122,.056)],"leather",10)
    for i in range(4):
        for j in range(3):
            blob(s,((i-1.5)*.24,-.742+.285*j,1.137),(.144,.144,.139),[RED,(.45,.661,.086),(1,.403,.029)][(i+j)%3])
    for i in range(3):
        for j in range(2):
            x,y = (i-1)*.263,-.59+.295*j
            blob(s,(x,y,1.353),(.148,.149,.143),[RED,(.672,.798,.126)][(i+j)%2])
            blob(s,(x+.031,y,1.491),(.091,.027,.039),(.12,.433,.049),'Y',-.36,n=7)
    s.save("trade_harvest")


cart(Shape())
wheel(Shape())
donkey(Shape())
cargo()
