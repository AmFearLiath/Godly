"""Individuelle Formen und Beschläge der Funde. Wird von staetten.py aufgerufen."""
import math
from mathutils import Vector, Matrix

BOTH = (-1, 1)
RUBY = (.78,.039,.018)
TEAL = (.045,.255,.262)
BONE = (.94,.816,.607)
GILT = (1.,.616,.121)
BLACK = (.052,.029,.019)


def ring(n, radius, z, offset=0):
    for k in range(n):
        a = math.tau*(k+offset)/n
        yield Vector((radius*math.cos(a),radius*math.sin(a),z))


def vine(s, line, sprout=.12):
    s.line(line, sprout*.245, "bark", 5, sprout*.114)
    for k,p in enumerate(line):
        pt = Vector(p)
        d = (-1)**k
        leaf = Vector((d*.87,-.16,-.63))*sprout
        s.cloth([[pt,pt+leaf+Vector((0,-.071,.48*sprout)),pt+leaf*1.76,pt+leaf+Vector((0,.051,-.54*sprout))]],
                (.43,.71,.16) if d==1 else (.76,.91,.36),"moss",.006)


def settler(s):
    # Vernähte Bordwand unter den Klinkerplanken und eine geschlossene Bilge.
    def plank(side,i,t):
        y = (i-5)*.72
        w = 1.24*math.sqrt(max(0.,1-abs(y/3.6)**2.4))+.034
        z = .75+.5*abs(y/3.6)**3
        return (side*w*math.cos(t),y,z-(z+.42)*math.sin(t))

    for d in BOTH:
        for i in range(10):
            for j in range(5):
                a,b = j*math.pi/10,(j+1)*math.pi/10
                s.cloth([[plank(d,i,a),plank(d,i+1,a),plank(d,i+1,b),plank(d,i,b)]],(.54,.329,.218),"wood",.01)
        s.line([plank(d,i,.107) for i in range(11)],.06,"brass",6)
        for i in (0,2,8,10):
            s.line([plank(d,i,0),(d*.71,(i-5)*.378,2.25),(0,-.39,4.6)],.024,"leather",5)
        for i in [3,4,5,6,7]:
            p = Vector(plank(d,i,.19))
            q = Vector((d*.213,0,0))
            s.rod(p-q*.43,p+q*.5,.266,"brass","brass",14)
            s.rod(p+q*.5,p+q*.624,.217,"wood","wood",14)
            s.ball(p+q*.591,.092,"brass",8,5)
    s.line([(0,-3.491,.65),(0,-3.839,1.81),(0,-3.63,2.12),(0,-3.97,2.36)],.088,"wood",8,.043)
    for d in BOTH:
        s.line([(0,-3.8,1.84),(.206*d,-3.727,2.13),(.092*d,-3.783,2.27)],.054,"brass",7,.009)
        s.ball((d*.093,-3.951,1.891),.047,"crystal",8,5,TEAL)
    # Der Wirbel liegt auf der bauchigen Leinwand.
    def sail(x,z):
        return Vector((x,-.572-.55*math.sin((4.25-z)*math.pi/3)*(1-(x/2.2)**2),z))
    s.line([sail(.041*j*math.cos(j*.35),2.77+.041*j*math.sin(j*.35)) for j in range(1,28)],.068,"brass",6)
    for d in BOTH:
        s.line([sail(1.649*d,1.25+.3*j) for j in range(11)],.039,"leather",5)
    s.rod((0,-.399,4.61),(0,-.399,5.117),.055,"brass","brass",7)
    s.cloth([[(0,-.404,5.07),(.65,-.55,5.0),(1.34,-.42,4.94),(.31,-.5,4.71)]],RUBY)
    for i in range(7):
        x = (i-3)*.233
        s.box((x,.31,.169),(.23,4.57,.063),"wood",bevel=.012,seed=i)
    s.rod((0,3.55,.97),(0,3.82,-.24),.055,"wood")
    s.box((0,3.8,.118),(.13,.41,.706),"wood",Matrix.Rotation(.25,3,"X"),.02)


def shipwreck(s):
    # Leeres Steuerrad, Seepocken, angerosteter Anker und gebrochene Wanten.
    hub = Vector((-2.69,-2.015,.818))
    path = [hub+Vector((math.sin(t*.314),.0,math.cos(t*.314)))*.624 for t in range(21)]
    s.line(path,.079,"wood",7)
    for t in range(8):
        s.rod(hub,hub+Vector((math.sin(t*.785),.0,math.cos(t*.785)))*.81,.052,"wood","brass",6)
    s.rod(hub-Vector((0,.132,0)),hub+Vector((0,.27,0)),.15,"brass","brass",8)
    s.rod(hub,(-2.74,-2,.06),.11,"bark")
    for d in BOTH:
        s.line([(2.56,1.58,4.5),(1.65,d*1.95,2.37),(1.28,d*5.28,1.479)],.041,"leather",5)
        s.line([(3.04,-.42,.206),(3.04+d*.68,-.58,.2),(3.04+d*.89,-.79,.413)],.082,"metal",6)
        for k in range(7):
            y = -4.5+k*1.38
            x = d*1.88*(1.-(y/6.4)**2)**.5+.45
            for j in range(k%4+1):
                s.ball((x+.056*j,y+.111*j,0.061+.018*j),.102,"cut",6,4,BONE)
    s.rod((3.04,-.43,.197),(3.04,1.08,.165),.112,"metal","metal")
    s.rod((2.61,.777,.173),(3.47,.777,.173),.066,"metal","metal")
    for i in range(4):
        s.box((-.501+i*.297,-4.76,.92+.111*i),(.231,1.88,.087),"wood",Matrix.Rotation(.14*i,3,"Z"),.02,seed=i)


def shrine(s):
    # Zerbrochener Sonnenring vor einer Säulenruine.
    for j,p in enumerate(ring(7,3.4,.25)):
        h = (3.6,1.3,2.7,.7,3.6,1.9,3.2)[j]
        s.lathe(p,[(.375,.235),(.453,.265),(.453,.392),(.352,.436)],"brass",10)
        if h>2:
            s.lathe(p,[(.355,h-.21),(.401,h-.151),(.408,h-.076),(.35,h)],"brass",10)
            vine(s,[p+Vector((.21*math.cos(.85*t),-.327,h-.164*t)) for t in range(9)],.151)
    for k in range(13):
        if k in (3,4): continue
        a = k/13*math.tau
        s.box((1.608*math.cos(a),.73,2.018+1.605*math.sin(a)),(.27,.44,.74),"cut",
              Matrix.Rotation(-a,3,'Y'),.041,.042,shade=(.58,.65,.59),seed=k)
        q = Vector((1.61*math.cos(a),.496,2.018+1.605*math.sin(a)))
        s.box(q,(.12,.044,.177),"brass",Matrix.Rotation(-a+.785,3,'Y'),.009)
    for k,p in enumerate(ring(12,2.166,.275)):
        s.box(p,(.491,.306,.054),"brass",Matrix.Rotation(k*math.pi/6,3,'Z'),.012)
    s.lathe((0,0,.2),[(.95,.01),(1.,.165),(.63,.196)],"cut",14)
    s.lathe((0,0,1.372),[(.896,.0),(.938,.031),(.911,.126)],"brass",16)
    for p in ring(7,.71,1.388):
        s.ball(p,.114,"crystal",6,4,(.08,.72,.74),1.6)


def idol(s):
    # Die Augen liegen im Schatten gestufter Brauen. Efeu folgt Kopf und Hörnern.
    turn = Matrix.Rotation(.12,3,'Z')
    def at(x,y,z):
        return turn @ Vector((x,y,z))
    for d in BOTH:
        s.line([at(.212*d,-1.597,3.978),at(.68*d,-1.537,4.21),at(1.134*d,-.99,4.059)],.175,"stone",8,.098)
        s.line([at(.271*d,-1.555,3.828),at(.571*d,-1.535,3.742),at(.843*d,-1.411,3.91)],.071,"soil",6)
        for k in range(4):
            s.ball(at(d*(1.39+k*.21),-2.486,1.152),.152,"cut",7,4,(.75,.71,.52),1.32)
        s.line([at(d*.31,-2.208,.97),at(d*.71,-2.318,.51),at(d*1.6,-1.764,.238)],.102,"bark",6)
        vine(s,[at(d*(.98+.23*math.sin(k*.468)),-.596-.031*k,5.627-k*.179) for k in range(15)],.262)
    s.lathe((0,0,4.434),[(.98,0),(1.142,.131),(1.083,.298),(.68,.511)],"brass",16)
    for p in ring(8,.846,4.921):
        s.lathe(p,[(.154,.0),(.12,.19),(0.,.464)],"brass",6)
    s.line([at(1.49*math.sin(j*.151),-1.752+.541*abs(j)/7,2.182+.654*abs(j)/7) for j in range(-7,8)],.127,"brass",8)
    s.ball(at(0,-1.834,1.973),.396,"brass",8,5)
    s.ball(at(0,-2.118,1.977),.27,"crystal",7,5,TEAL)


def skeleton(s):
    # Verbindung von Schädel, Halswirbeln, Rippen und Schwanz.
    line = [(-.08,-3.18,1.091),(0,-2.699,1.536)]
    line += [(math.sin(k*.5)*.25,-2.2+k*.82,1.9-.024*(k-3)**2) for k in range(11)]
    s.line(line,.229,"paper",8,.112)
    for d in BOTH:
        p = Vector((-.1,-3.8,.95))
        s.line([p+Vector((d*.04,-.89,.34)),p+Vector((d*.503,-.831,.486)),p+Vector((d*.867,-.389,.217))],.106,"paper",6)
        s.ball(p+Vector((.191*d,-1.454,-.151)),.117,"soil",7,4,BLACK,1.39)
        s.line([p+Vector((.414*d,-1.126,-.293)),p+Vector((.547*d,-1.31,-.639)),p+Vector((.56*d,-1.712,-.701))],.114,"paper",7,.012)
        for a,b in [((2.02*d,-1.49,.21),(2.612*d,-2.736,.19)),((1.354*d,2.924,.22),(2.5*d,3.989,.142))]:
            s.rod(a,b,.136,"paper",sides=7)
            for x in (a,b):
                s.ball(x,.213,"paper",7,5,BONE,.79)
        for j in range(3):
            s.rod((d*(2.49+.12*j),-2.755,.128),(d*(2.318+.242*j),-3.231,.04),.079,"paper",sides=6,r2=.021)


def camp(s):
    # Wachposten und über dem Feuer aufgehängter Kochtopf.
    for d in BOTH:
        s.rod((.863-d*.42,3.408,3.664),(.863+d*.42,3.408,4.308),.036,"paper",sides=5)
        s.ball((.85+.092*d,3.266,4.03),.058,"soil",6,4,BLACK,1.29)
        for j in range(6):
            a = .71+j*.27 if d==1 else 2.337+j*.27
            pos = lambda t: (math.cos(t)*5,math.sin(t)*4.5,1.146)
            s.rod(pos(a),pos(a+.27),.091,"bark",sides=6)
        # Eingang mit aufgeschlagenen roten Zeltbahnen
        mat = Matrix.Rotation(.5*d,3,'Z')
        def p(x,y,z):
            return Vector((-2.6 if d==1 else 2.5,1.4 if d==1 else 1.7,0))+mat @ Vector((x,y,z))
        for m in BOTH:
            s.cloth([[p(m*1.529,-1.815,.04),p(m*.681,-1.848,.031),p(.044*m,-1.827,1.57),p(0,-1.813,2.22)]],RUBY)
            s.rod(p(0,-1.819,2.19),p(m*1.84,-2.31,.0),.029,"leather",sides=5)
            s.rod(p(.049*m,-1.995,2.231),p(.049*m,1.97,2.089),.04,"leather",sides=5)
        s.box(p(.53,-.42,.14),(.544,1.581,.17),"cloth",mat,.072,shade=TEAL)
    for a in ring(3,.8,.0): s.rod(a,(0,0,1.466),.051,"wood",sides=6)
    s.rod((0,0,.883),(0,0,1.492),.013,"metal",sides=5)
    s.lathe((0,0,.503),[(0,0),(.239,.041),(.296,.138),(.258,.311),(.309,.338),(.302,.392)],"metal",12)
    s.lathe((0,0,.85),[(0,0),(.266,0)],"soil",12)
    for k in range(6):
        s.ball((.34*math.sin(k*1.06),.32*math.cos(k*1.06),.33),.086,"ember",6,4,GILT,1.97)


def coffer(s, opened):
    # Die Beschläge sind auf beiden Truhenhälften gleich ausgerichtet.
    turn = Matrix.Rotation(.1,3,'Z')
    def point(x,y,z):
        return turn @ Vector((x,y,z))
    for z in (.401,1.078):
        s.box(point(0,-.489,z),(1.562,.073,.092),"brass",turn,.018)
        s.box(point(0,.477,z),(1.562,.074,.092),"brass",turn,.018)
    for d in BOTH:
        hinge = point(0,.46,1.12)
        lid = turn @ Matrix.Rotation(-1.15 if opened else .0,3,"X")
        for j in range(6):
            a = (j+.5)*math.pi/6
            center = Vector((.727*d,-.47+.465*math.cos(a),.34*math.sin(a)/2))
            s.box(hinge+lid @ center,(.062,.251,.34*math.sin(a)+.012),"wood",lid,.012,shade=(.463,.194,.097),seed=j)
        s.box(point(.751*d,0,.734),(.085,1.,.75),"wood",turn,.022,shade=(.4,.23,.106))
        s.rod(point(.79*d,-.21,.771),point(.79*d,.21,.771),.052,"brass","brass",8)
        for j in range(4):
            s.ball(point(d*.63,-.52,.451+.18*j),.035,"brass",7,4)
        for z in (.68,.954):
            s.box(point(.335*d,-.48,z),(.277,.042,.063),"brass",turn,.016)
    s.box(point(0,-.537,.849),(.353,.11,.342),"brass",turn @ Matrix.Rotation(.785,3,'Y'),.044)
    s.ball(point(0,-.604,.88),.074,"soil",8,5,BLACK)
    s.box(point(0,-.609,.79),(.062,.04,.108),"soil",turn,.016,shade=BLACK)
    if opened:
        for i in range(9):
            x = -.536+.065*i
            for j in range(3+i%3):
                s.lathe((.194+x,-.884,.3+j*.029),[(.066,.0),(.077,.024),(.0,.024)],"brass",8)
        for k in range(15):
            s.ball(point(.26+.115*math.sin(.58*k),-.281-.035*k,1.219-max(k-6,0)*.058),.045,"paper",6,4,BONE)
    else:
        s.ball(point(0,-.49,1.17),.161,"brass",8,5)
        s.ball(point(0,-.581,1.17),.115,"crystal",7,5,TEAL)
    for d in BOTH:
        vine(s,[(d*(.961-.04*k),-.316+.079*math.sin(k),.194+.037*k) for k in range(7)],.105)


DETAILS = {"boat":settler, "wreck":shipwreck, "ruin_shrine":shrine, "ancient":idol,
           "bandits":camp, "bones":skeleton, "hoard":lambda s: coffer(s,False),
           "hoard_open":lambda s: coffer(s,True)}

# finds.gd übernimmt die Maße für die Zielauswahl. Der unveränderte
# Hüllquader kommt vom Rohmodell in 8af548b, hier in Blender-Achsen.
ENVELOPE = {
    "well": ((-0.800000011920929, -0.7523139119148254, 2.38418573772492e-09), (0.8999999761581421, 0.7523138523101807, 2.4200000762939453)),
    "stall": ((-1.100000023841858, -0.7599999904632568, 2.3841858265427618e-08), (1.100000023841858, 0.5, 2.2696094512939453)),
    "oven": ((-1.7300000190734863, -1.1449272632598877, -0.15000000596046448), (2.325000047683716, 1.3512300252914429, 2.573216676712036)),
    "forge": ((-2.370000123977661, -1, -0.014350339770317078), (2.130000114440918, 1.5, 3.950000047683716)),
    "altar": ((-1.696136474609375, -1.1888418197631836, -0.022616617381572723), (1.6892061233520508, 1.195448398590088, 1.7519999742507935)),
    "sails": ((-3.834141969680786, -0.6363538503646851, -3.8341426849365234), (3.8341422080993652, 0.5000000596046448, 3.8341424465179443)),
    "beastfount": ((-3.299999952316284, -3.299999952316284, 0), (3.299999952316284, 3.299999952316284, 3.7547719478607178)),
    "monument": ((-2.199309825897217, -2.197889804840088, -0.017501987516880035), (2.196899890899658, 2.194685935974121, 7.440000057220459)),
    "wreck": ((-3.8873252868652344, -6.32321834564209, 0), (4.433806896209717, 6.32321834564209, 6.18556022644043)),
    "bones": ((-2.947293996810913, -5.348580360412598, -0.4227094054222107), (3.041743278503418, 6.17119026184082, 2.8841779232025146)),
    "hoard": ((-1.4470701217651367, -1.4265847206115723, -0.550000011920929), (1.5485678911209106, 1.4265847206115723, 1.5360558032989502)),
    "hoard_open": ((-1.6049139499664307, -1.4265847206115723, -0.550000011920929), (1.615475058555603, 1.4265847206115723, 2.114588975906372)),
}


def keep_bounds(s, name):
    if name not in ENVELOPE:
        return
    lo, hi = ENVELOPE[name]
    for axis in range(3):
        a,b = min(v[axis] for v in s.v), max(v[axis] for v in s.v)
        if abs(a-lo[axis])<1e-6 and abs(b-hi[axis])<1e-6:
            continue
        for i,p in enumerate(s.v):
            # Die Bauformen teilen sich mitunter einen Eckpunkt.
            q = Vector(p)
            q[axis] = lo[axis]+(p[axis]-a)/(b-a)*(hi[axis]-lo[axis])
            s.v[i] = q
