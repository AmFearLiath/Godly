"""Werkstätten und Kultstätten. Maße wie vor dem Ausbau, neue Schnitte und Fassungen."""
from math import sin, cos, pi, tau
from mathutils import Vector, Matrix
from inseln import BOTH, ring, GILT, TEAL, RUBY, BONE, BLACK

def rot(a,axis='Z'):
    return Matrix.Rotation(a,3,axis)


def well(s):
    # Versetzter Verband und eigener oberer Brunnenkranz.
    for j in range(3):
        for k,p in enumerate(ring(11,.603,.127+j*.235,.5*(j%2))):
            a = (k+.5*(j%2))*tau/11
            s.box(p,(.219,.349,.244),"cut",rot(a),.024,.012,seed=k+11*j)
    s.lathe((0,0,.662),[(.724,.0),(.754,.076),(.733,.145),(.526,.145),(.507,-.044)],"cut",16)
    s.lathe((0,0,.531),[(.53,.0),(0.,.0)],"glass",16)
    for d in BOTH:
        s.box((d*.618,0,1.399),(.118,.148,1.516),"wood",bevel=.014)
        for h in (.891,1.72,1.886):
            s.box((d*.618,0,h),(.139,.17,.047),"metal",bevel=.008)
        s.box((0,d*.338,2.184),(1.6,.854,.083),"wood",rot(-d*.578,'X'),.018)
        s.rod((d*.617,0,1.649),(d*.614,.489,2.013),.036,"wood",sides=6)
    s.rod((-.787,0,1.729),(.771,0,1.729),.066,"wood","brass",10)
    s.rod((.773,0,1.729),(.773,0,1.474),.026,"metal")
    s.rod((.773,0,1.474),(.902,0,1.474),.031,"wood","brass")
    for j in range(8):
        x = -.177+.04*j
        s.rod((x,0,1.729),(x+.036,0,1.729),.092,"leather","leather",10)
    s.rod((.026,-.074,1.713),(.026,-.152,1.081),.017,"leather",sides=5)
    s.lathe((.026,-.153,.829),[(.104,.0),(.127,.219),(.109,.219),(.08,.071)],"wood",10)
    for z in (.841,1.019): s.lathe((.026,-.153,z),[(.126,.0),(.131,.027)],"metal",10)


def stall(s):
    # Markise aus durchhängenden Bahnen mit gezacktem Saum.
    for d in BOTH:
        for q in BOTH:
            top = 1.99 if q<0 else 2.19
            s.box((d*.942,.373*q,top/2),(.091,.088,top),"wood",bevel=.013)
    for j in range(6):
        s.box((0,-.372,.092+.147*j),(1.993,.092,.147),"wood",bevel=.011,seed=j)
    s.box((0,0,.929),(2.073,.963,.097),"wood",bevel=.023)
    for i in range(12):
        def at(x,t):
            return (-1.1+x*2.2/12,.49-1.228*t,2.253-.235*t-.091*sin(t*pi))
        c = BONE if i%2 else RUBY
        s.cloth([[at(i,j/5),at(i+1,j/5),at(i+1,(j+1)/5),at(i,(j+1)/5)] for j in range(5)],c)
        a,b = Vector(at(i,1)),Vector(at(i+1,1))
        s.cloth([[a,b,b-Vector((0,.001,.131)),a-Vector((0,.001,.131))]],c)
        s.ball((a+b)*.5-Vector((0,.003,.121)),.092,"cloth",8,5,c,.89)
    for i,c in enumerate([(.43,.012,.015),(.99,.4,.014),(.382,.613,.061),(.197,.058,.259)]):
        x = (i-1.5)*.443
        for d in BOTH:
            s.box((x,-.021+.261*d,1.025),(.43,.044,.143),"wood",bevel=.011)
            s.box((x+.207*d,-.021,1.025),(.039,.541,.145),"wood",bevel=.011)
        for j in range(12):
            t = j*2.3999
            r = .181*(j/12)**.5
            s.ball((x+r*cos(t),r*sin(t)*1.24,1.204-.011*j),.081,"paper",7,4,c,1.12)


def oven(s):
    # Ziegelbogen und dunkle Ofenöffnung hinter einem glühenden Rost.
    s.box((0,-.992,.766),(.568,.101,.462),"paper",bevel=.058,shade=BLACK)
    for j in range(11):
        a = (j+.5)*pi/11
        s.box((.374*cos(a),-.971,.837+.334*sin(a)),(.171,.258,.108),"paper",
              rot(-a,"Y"),.013,.009,shade=(.393+.086*cos(j*4.),.089,.034),seed=j)
    for k in range(4):
        s.rod((-.229,-1.053,.56+.064*k),(.229,-1.053,.56+.064*k),.029,"ember",sides=6)
    for i in range(5):
        h = 1.74+.163*i
        s.box((0,.754,h),(.437,.439,.157),"paper",rot(i*pi/2),.016,.009,shade=(.501,.158,.046),seed=i)
    for i in range(6):
        x,y = 1.8+.3*(i%2),-.9+.46*(i//2)
        for j in BOTH: s.rod((x-.086,y+.057*j-.024,.934),(x+.086,y+.057*j+.024,.934),.016,"paper",sides=5)
    for j in range(7):
        a = .3+j*.405
        s.rod((1.02*cos(a),.221+1.02*sin(a),.632),(.623*cos(a),.196+.623*sin(a),1.566),.035,"cut",sides=5)


def forge(s):
    # Genieteter Abzug und Amboss mit Horn, Zange und Löschfass.
    for h,r in [(1.812,1.189),(2.512,.566),(2.769,.333),(3.616,.305),(3.844,.34)]:
        s.lathe((0,.25,h),[(r,.0),(r+.032,.031),(r-.012,.079)],"brass",4)
        for p in ring(8,r*.8,h+.044):
            p.y+=.25
            s.ball(p,.041,"metal",6,4)
    for d in BOTH:
        s.rod((.792*d,-.487,.742),(.792*d,-.487,1.848),.075,"metal",sides=7)
        s.rod((.792*d,-.487,1.36),(.332*d,-.791,1.764),.046,"metal",sides=6)
        for j in range(4):
            s.ball((.179*d,-.383+.217*j,1.066),.064,"ember",7,4,GILT,.86)
    for z in (.136,.533): s.lathe((1.75,-.3,z),[(.373,0),(.383,.079)],"metal",12)
    s.lathe((1.75,-.3,.651),[(.277,0),(.0,0)],"glass",12)
    s.lathe((-1.471,-.523,.0),[(.284,.0),(.311,.469),(.265,.584),(.0,.584)],"bark",9)
    s.lathe((-1.471,-.523,.571),[(.24,0),(.137,.157),(.169,.294)],"metal",6)
    s.box((-1.471,-.523,.911),(.551,.261,.118),"metal",bevel=.022)
    s.rod((-1.743,-.523,.902),(-2.083,-.523,.939),.111,"metal",sides=8,r2=.011)
    s.rod((-1.476,-.519,.989),(-1.296,-.739,1.041),.026,"wood",sides=5)
    s.box((-1.513,-.494,1.025),(.094,.214,.102),"metal",rot(.537),.012)


def altar(s):
    for d in BOTH:
        for z in (.357,.877):
            s.box((d*.782,0,z),(.63,.98,.097),"brass",bevel=.021)
        s.box((d*.741,0,1.122),(.968,1.288,.057),"brass",bevel=.012)
        s.box((d*.39,-.684,.852),(.043,.029,.677),"brass",bevel=.006)
        for k in range(4):
            x = d*(.024+k*.098)
            s.rod((x,-.678,.512),(x,-.679,.426+.018*k),.013,"brass",sides=5)
        for y in (-.39,.38):
            s.lathe((d*1.059,y,1.178),[(.119,0),(.087,.034),(.068,.082)],"brass",9)
    for k,p in enumerate(ring(8,.33,1.539)):
        s.ball(p,.046,"crystal",6,4,TEAL)


def mill(s):
    s.rod((0,-.373,0),(0,-.467,0),.349,"wood","wood",14)
    s.rod((0,-.472,0),(0,-.498,0),.284,"brass","brass",14)
    for k in range(4):
        q = rot(k*pi*.5+.3,"Y")
        for j in range(5):
            z = 1.+j*.56
            s.rod(q@Vector((.051,-.292,z)),q@Vector((.812,-.224,z+.527)),.023,"wood",sides=5)
        for d in (.063,.794):
            s.rod(q@Vector((d,-.286,1.)),q@Vector((d,-.214,3.8)),.042,"wood",sides=6)
        s.cloth([[q@Vector((x,y,z)) for x,y,z in [(.053,-.296,3.391),(.82,-.219,3.391),(.82,-.219,3.769),(.051,-.296,3.769)]]],RUBY)
        s.rod(q@Vector((0,-.21,.794)),q@Vector((.881,-.216,0)),.033,"wood",sides=5)


def fountain(s):
    for z,r in [(.282,2.674),(.813,2.655),(.866,2.753),(1.224,1.053)]:
        s.lathe((0,0,z),[(r,.0),(r+.009,.031)],"brass",8 if r>2 else 12)
    for j,p in enumerate(ring(8,2.421,.551,.5)):
        a = (j+.5)*pi/4
        s.box(p,(.069,.251,.251),"brass",rot(a)@rot(.785,"X"),.016)
        s.ball(p+Vector((.039*cos(a),.039*sin(a),0)),.104,"glass",8,5,TEAL)


def spire(s):
    for k in range(6):
        z = 1.15+.98*k-.03*k*(k-1)
        w = (1.42*.885**k)+.047
        s.box((0,0,z),(w,w,.092),"brass",bevel=.018)
        for d in BOTH:
            s.box((0,d*w*.5,z+.33),(.133,.093,.132),"crystal",rot(pi*.25,"Y"),.016,shade=TEAL)
            s.box((d*w*.5,0,z+.33),(.093,.131,.132),"crystal",rot(pi*.25,"X"),.016,shade=TEAL)


WORKSHOPS = {"oven":oven,"forge":forge,"altar":altar,"sails":mill,"beastfount":fountain,"monument":spire}
