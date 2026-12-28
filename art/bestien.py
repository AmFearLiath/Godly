"""Kreaturenhöfe. Blender -b -P art/bestien.py -- game/assets/models/decor [den ...]
Blender +Z nach oben, die Stirnseite -Y schaut im Spiel nach +Z.
Der Plan enthält nur die jeweils neuen Bauteile einer Stufe, Winkel in Grad.
"""
import json, math, random, sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector
sys.path.insert(0, str(Path(__file__).parent))
from form import Shape

PI = math.pi
L, R = PI / 2, -PI / 2
S = (-1, 1)
X = lambda a: Matrix.Rotation(a, 3, 'X')
Y = lambda a: Matrix.Rotation(a, 3, 'Y')
Z = lambda a: Matrix.Rotation(a, 3, 'Z')
P = lambda r, a, h: Vector((r * math.cos(a), r * math.sin(a), h))
snow, gold, red, blue, leaf = (1,.94,.78), (1,.64,.12), (.91,.16,.09), (.06,.44,.74), (.24,.65,.12)
def pair(k, x, z, turn=0, h=0):
    return [(k,-x,z,turn,h),(k,x,z,-turn,h)]

# Die flachen Böden bleiben bodenbündig. Die Ausstattung steht außerhalb der Mitte.
plans = {
'den': [
    [('bed',0,-.8),('coffer',-4.45,1.3,L),('hay',4.6,-1.7,R),('bone',4.3,3.8,-.4)],
    [('awning',0,-4.47),('bench',-4.55,-1.93,L),*pair('lamp',3,4.7)],
    [*pair('round',4.52,-4.33,.79),('shelf',4.66,1.35,R),('crest',0,-4.47,0,4.3),('fur',-4.55,3.94,.37)]],
'playground': [
    [('ball',-5.1,2.4),('seesaw',.6,-5.7),('stump',5.55,-1),('hoop',-5.33,-2.36,.74)],
    [('pond',-5.63,-5.72),('hide',5.68,-5.56,-.6),('slide',5.58,4.54,R),('kite',-6.49,5.72,.45)],
    [*pair('bower',2.24,-7.41),('swing',-7.37,.27,L),('basket',3.31,7.36),('perch',7.46,-1.2,R)]],
'beastbath': [
    [('pool',0,-.66),('brush',-4.45,-1.64,L),('duck',4.41,1.43,R),('ladder',-4.75,2.46,L),('tap',0,-4.47)],
    [*pair('herbs',4.68,-4.63,.66),('bedstead',4.75,-1.67,R),('towels',-3.41,4.8,.24)],
    [('steam',0,-4.62,0,1.5),('gazebo',4.21,4.27,-.48),*pair('brazier',2.52,-3.72)]],
'feeder': [
    [('trough',0,-3.61),('hay',-4.09,-2.44,L),('fodder',4.09,-2.51,R),('carrot',-3.8,2.91)],
    [('pot',4.1,.26,R),('cook',-4.1,.23,L),*pair('rack',3.2,-3.72)],
    [('smoker',4.,2.83,R),('honey',-4.15,1.73,L),('hood',0,-3.6,0,1.22),('hive',-4.09,-2.44,0,1.85)]],
'training': [
    [('rocks',-5.56,1.35),('logs',5.58,1.55,R),('dummy',0,-4.66),('weights',-4.56,-4,.4)],
    [*pair('target',2.55,-4.8),('hurdle',4.78,-2.05,R),('rope',-4.77,-1.84,L)],
    [('wall',5.86,-4.87),('beam',-6.97,-2.11,L),('sled',4.62,4.85,R),('climb',-4.9,4.37)]],
'beastschool': [
    [('desk',-4.55,-1.67,L),('board',0,-4.77),('tools',4.51,-1.64,R),('chalk',-3.91,4.3,.37)],
    [('dial',0,0),*pair('orb',3.91,1.39),*pair('torch',4.42,-4.57)],
    [*pair('tome',2.95,-3.78,.42),('puzzle',4.33,4.3,-.48),('scroll',-5.42,1.51,L),('arch',0,-4.77,0,3.06)]],
'geneshrine': [
    [('nest',0,-.55),*pair('warm',4.47,-1.46),('egg',0,-4.45)],
    [('helix',-4.62,-4.37,.4),('lineage',4.58,-4.49,-.55),*pair('orb',4.54,1.48)],
    [('cradle',-4.11,4.11,.58),('dance',4.03,4.02,-.58),*pair('archpost',1.98,-4.67,.31),('silk',0,-4.6,0,3.24)]],
'arena': [
    [('ring',0,-7.19),*pair('ring',7.19,0,L),*pair('tiers',5.51,-5.54,.785),*pair('tiers',5.51,5.54,2.356)],
    [*pair('flag',7.66,3.42),*pair('flag',7.66,-3.42),('box',0,-7.19,0,1.56),('gong',3.31,7.4)],
    [*pair('hall',7.19,0,L,1.56),*pair('plinth',3.23,-7.27),('trophy',-3.25,7.3),('crown',0,-7.18,0,5.18)]]}

# Breite, Tiefe und Höhe in Metern. Die drei Varianten teilen exakt denselben Umriss im Tragwerk.
sizes = dict(bed=(5.86,5.86,.09),coffer=(2.66,1.9,1.56),hay=(2.26,1.7,1.85),bone=(2.33,1.46,1),
    awning=(5.6,2.49,4.3),bench=(2.95,1.9,1.3),lamp=(.66,.66,2.78),round=(2.85,1.26,4.7),
    shelf=(2.76,1.98,2.96),crest=(2.34,1.18,1.78),fur=(2.31,1.69,1.28),
    ball=(2.25,2.25,2.25),seesaw=(5.78,1.6,2.46),stump=(2.5,2.5,1.7),hoop=(3.31,1.6,3.8),
    pond=(4.72,4.68,.56),hide=(3.87,3.55,3.73),slide=(3.45,5.67,3.83),kite=(2.76,2.07,5.07),
    bower=(4.36,2.11,4.97),swing=(4.22,1.96,4.),basket=(1.74,1.84,1.42),perch=(1.86,1.82,3.47),
    pool=(5.86,5.86,.09),brush=(2,1.9,2.77),duck=(1.91,2.02,2.1),ladder=(1.42,1.32,2.25),tap=(3.2,2.01,1.5),
    herbs=(2.01,1.63,1.24),bedstead=(3.41,2.,1.4),towels=(1.62,1.81,1.4),steam=(4.61,2.45,3.43),
    gazebo=(2.51,2.48,4.77),brazier=(.9,.9,1.83),trough=(4.8,.74,1.22),fodder=(2.34,1.62,1.99),carrot=(1.69,1.59,2.2),
    pot=(1.81,1.72,2.42),cook=(1.98,1.71,2.03),rack=(1.55,.5,2.37),smoker=(2.23,1.94,4.4),honey=(.94,1.4,1.57),
    hood=(5.92,.8,2.59),hive=(1.37,1.44,1.2),rocks=(3.16,2.9,2.43),logs=(3.17,2.33,2),dummy=(2.89,1.34,3.6),
    weights=(2.9,1.94,1.4),target=(1.8,1.06,2.83),hurdle=(2.67,1.92,1.22),rope=(2.45,1.49,2.77),
    wall=(4.,1.8,5.43),beam=(5.88,1.31,1.58),sled=(2.13,3.55,1.69),climb=(3.17,2.92,3.27),
    desk=(2.67,2.22,2.42),board=(4,1.35,3.06),tools=(2.92,2.29,1.87),chalk=(1.81,1.89,1.35),
    dial=(5.93,5.93,.041),orb=(1.33,1.33,2.39),torch=(1.,1.,2.74),tome=(1.23,2.08,4.03),
    puzzle=(2.38,2.1,1.62),scroll=(2.38,1.08,3.18),arch=(5,1.63,1.87),
    nest=(5.94,5.94,.09),warm=(1.96,2.16,1.84),egg=(1.69,1.69,2.58),helix=(1.92,1.9,5.56),lineage=(2.3,1.43,3.46),
    cradle=(2.71,2.49,2.8),dance=(2.48,2.52,2.71),archpost=(1.17,1.53,3.24),silk=(5.6,2.4,2.04),
    ring=(5.6,2.25,1.56),tiers=(5.46,1.98,2.31),flag=(1.51,1.62,4.89),box=(5.72,2.22,3.62),gong=(2.06,2.07,3.19),
    hall=(5.85,2.36,3.55),plinth=(1.52,1.52,2.8),trophy=(1.68,1.62,2.62),crown=(2.45,1.62,1.87))

def sculpt(k, mode):
    s = Shape()
    r = random.Random(350)
    dark, bright = mode == 2, mode == 1
    wood = ('wood','wood','slate')[mode]
    wall = ('cut','marble','slate')[mode]
    brass = 'metal' if dark else 'brass'
    gem = ('glass','glowing','ember')[mode]
    textile = (blue,(1,.56,.14),(.48,.018,.055))[mode]
    pale = ((.99,.84,.71),(1,.99,.97),(.22,.15,.23))[mode]
    def b(x,y,z,w,d,h,m=wood,c=None,q=Matrix(),v=.053):
        s.box((x,y,z),(w,d,h),m,q,v,shade=c or (pale if m==wood else snow))
    def o(x,y,z,a,m=brass,c=snow,t=1,n=9):
        s.ball((x,y,z),a,m,n,5,c,t)
    def rod(p,q,a,m=wood,t=None,n=7):
        s.rod(p,q,a,m,m,n,t)
    def lat(x,y,z,profile,m=wood,c=snow,n=12):
        s.lathe((x,y,z),profile,m,n,c)
    def post(x,y,h,a=.13):
        b(x,y,h*.5,a*2,a*2,h)
        for z in [.13,h-.24]:
            b(x,y,z,a*2.7,a*2.7,.18,brass)
        b(x,y,.115,a*3.4,a*3.4,.23,wall)
    def motif(x,y,z,h=.42):
        if dark:
            for i in S:
                s.line([(x,y,z),(x+i*.89*h,y,z+.7*h),(x+i*.67*h,y,z+1.5*h)],h*.285,'metal',6,.008)
            lat(x,y-.07,z,[(0,-h*.43),(h*.4,0),(0,h*.72)],gem,n=4)
        elif bright:
            for j in range(5):
                a=j*PI*.4
                o(x+h*.72*math.sin(a),y,z+h*.72*math.cos(a),.44*h,'cloth',(1,.34,.31) if j%2 else snow,1,6)
            o(x,y-.21*h,z,.48*h,'brass')
        else:
            o(x,y,z,.56*h,'brass')
            for j in range(3): o(x+(j-1)*.59*h,y,z+(.84-.19*abs(j-1))*h,.26*h,'brass')
    def fabric(x,y,h,w,d,c= textile):
        # Gewölbtes Dach aus zwei Lagen, mit Fransen und Walm.
        for j in range(6):
            a,bx=-w*.5+w*j/6,-w*.5+w*(j+1)/6
            peak=lambda u: h+.81*(1-abs(u)*2/w)
            for i in S:
                s.cloth([[(a,.05,peak(a)+.21),(bx,.05,peak(bx)+.21),(bx,i*d*.54,peak(bx)-.12),(a,i*d*.54,peak(a)-.12)]],c,'cloth',.046)
            mid=(a+bx)*.5
            b(mid,-d*.54,peak(mid)-.28,w*.17,.1,.36,'cloth',snow if j in (0,5) else c,Y(.45 if j>=3 else -.45))
            o(mid,-d*.54,peak(mid)-.52,.08)
        for i in S:
            rod((0,-d*.59,h+.76),(i*w*.51,-d*.59,h-.12),.07,brass)
        rod((0,-d*.66,h+.97),(0,d*.66,h+.97),.09,brass)
        motif(0,-d*.64,h+.39,.34)
    def bowl(x,y,z,m):
        lat(x,y,z,[(.45,0),(.28,.22),(.19,.88),(.53,1.13),(.65,1.46),(.57,1.53),(.47,1.32),(0,1.22)],m)
        o(x,y,z+1.47,.38,gem,textile,1.35)
    def tub(x,y,z,a=1):
        lat(x,y,z,[(.61*a,0),(.74*a,.61*a),(.61*a,1.36*a),(0,1.36*a)],wood)
        for j in [.17,.98]:
            rod((x,y,z+j*a),(x,y,z+(j+.1)*a),.69*a,brass,n=12)
    def book(x,y,z,w,d,h,c):
        b(x,y,z,w*.94,d,h,'paper')
        for i in S: b(x,y,z+i*h*.5,w,d*1.1,.07,'cloth',c)
        b(x,y-d*.5,z,w,.16,h,'cloth',c)
        for i in S: b(x+i*w*.37,y-d*.56,z,.066,.12,h*1.08,brass)
    def cushion(x,y,z,w,d,h,c):
        b(x,y,z,w,d,h,'cloth',c,v=h*.44)
        for j in S:
            b(x+j*w*.34,y,z,.13,d+.034,h+.045,'cloth',snow)
    if k in ('bed','pool','nest','dial'):
        core = {'bed':'fur','pool':'glass','nest':'thatch','dial':wall}[k]
        lat(0,0,0,[(2.97,0),(2.93,.21),(2.45,.29),(0,.31)],core, (.23,.82,1) if k=='pool' else snow,32)
        for j in range(21):
            a=(j+.5)*math.tau/21+PI/2
            p=P(2.72,a,.31)
            if p.y < -1.78 and k!='dial': continue
            b(*p,.85,.58,.32,wall if k in ('dial','pool') else 'thatch',None,Z(a+PI/2))
            if j%3==0: o(p.x,p.y,.58,.16,gem if k=='dial' else brass)
        if k=='dial':
            for j in range(8):
                rod(P(2.23,j*PI/4,.43),P(2.23,(j+3)*PI/4,.43),.047,gem)
            s.spiral((0,0,.47),.61,brass,face='z')
        elif k=='pool':
            for j in range(25):
                p=P(r.uniform(1.5,2.42),r.random()*PI,.37)
                o(*p,r.uniform(.055,.16),'paper',snow,.4,6)
        else:
            for j in range(72):
                a=r.uniform(-.45,PI+.45)
                rod(P(2.2,a,.35),P(2.9,a+.23,.68),.044,'thatch',.016,4)
            if k=='bed': cushion(0,1.58,.65,2.89,1,.6,textile)
    elif k in ('awning','bower','box','gazebo','hall','steam','hood','silk','arch'):
        for i in S:
            for j in S:
                if k not in ('arch','silk'): post(i*1.86,j*.78,2.84,.15)
            if k not in ('arch','silk'):
                rod((i*1.86,-.78,1.9),(i*.98,-.78,2.75),.11)
                if k!='hood': b(i*1.77,0,2.08,.22,1.67,1.3,'cloth',textile)
        fabric(0,0,2.86,4.53,2.21)
        if k not in ('arch','silk'):
            b(0,0,.13,4.38,2.23,.26,wall)
            b(0,.84,1.14,3.8,.24,.21)
            if k in ('box','hall','bower','gazebo'):
                b(0,.26,.56,3.54,.9,.42)
                cushion(0,.26,.83,3.51,.91,.2,textile)
                for j in [-1,0,1]: b(j,.59,1.26,.71,.18,1.34,'cloth',textile)
            if k=='steam':
                for i in S: tub(i,0,.22)
                rod((0,0,2.2),(0,0,4.49),.25,wall)
    elif k=='round':
        for j in range(7):
            a=(j-3)*.204
            p=P(3,a+PI/2,1.4)
            b(*p,.66,.23,2.8,'fur',pale,Z(a))
            b(p.x,p.y,3.06,.76,1.3,.19,wood,None,Z(a)@X(-.36))
            if j%3==0: post(p.x,p.y-.18,3.46)
        motif(0,2.57,2.24)
    elif k in ('lamp','torch','archpost','flag','kite','perch'):
        post(0,0,3.1)
        if k in ('flag','kite'):
            rod((-1,0,3.15),(1,0,3.15),.075,brass)
            if k=='kite':
                s.cloth([[(0,0,1.23),(1,-.04,3.13),(0,0,4.22),(-1,-.04,3.13)]],textile)
                s.line([(0,0,1.24),(.69,0,.8),(.42,-.45,.44),(1,-.6,.24)],.04,'cloth')
            else:
                for j in range(4): b(-.61+j*.41,-.09,.0+2.35,.42,.12,1.84-.26*abs(j-1.5),'cloth',textile,Z(.16*math.cos(j)))
        elif k=='perch':
            b(0,0,2.84,1.44,1.37,1.4,'wood')
            o(0,-.7,2.97,.34,'cloth',(.026,.019,.012))
            fabric(0,0,3.47,1.88,1.7)
        else:
            lat(0,0,3,[(.42,0),(.49,.26),(.37,1),(.26,1.19)],gem)
            lat(0,0,3.93,[(.62,0),(.52,.14),(0,.6)],brass)
        motif(0,-.22,2.47 if k in ('flag','kite') else 1.63,.37)

    elif k in ('coffer','shelf','trough','hay','fodder','basket','cook','honey','towels','herbs','cradle'):
        if k=='honey':
            tub(0,0,0)
            lat(0,0,1.35,[(.62,0),(.46,.13),(0,.14)],'brass')
            for j in range(4): o(.23*j-.36,-.57,1.2,.116,'brass',gold,1.3+.33*j)
        else:
            h=2.2 if k=='shelf' else .86
            b(0,0,.1,3,1.5,.2)
            for i in S:
                b(i*1.39,0,h*.5,.23,1.46,h)
                b(i*1.38,0,h,.28,1.51,.13,brass)
            b(0,.64,h*.5,2.67,.24,h)
            b(0,-.67,.43,2.74,.19,.68,wood)
            if k in ('coffer','shelf'):
                b(0,.05,h,3.04,1.61,.19)
                if k=='coffer': b(0,.03,1.17,2.87,1.22,.55,'leather',textile,v=.22)
                if k=='shelf': b(0,0,1.22,2.92,1.52,.12)
                for j in range(6):
                    x=-.94+j%3*.96
                    z=(.44 if j<3 else 1.53) if k=='shelf' else 1.55
                    if j>=3 and k=='coffer': break
                    if j%3==0: lat(x,-.34,z,[(0,-.24),(.36,.03),(0,.55)],gem,n=6)
                    else: o(x,-.32,z,.29,brass if j%2 else 'fur',gold,1.12)
            if k in ('hay','trough','fodder','basket'):
                for j in range(16):
                    x,y=r.uniform(-1.06,1.06),r.uniform(-.45,.45)
                    o(x,y,r.uniform(.8,1.24),r.uniform(.21,.38),'thatch' if k=='hay' else 'cloth',gold if k=='hay' else [red,gold,leaf][j%3],1,6)
                if k=='hay': s.straw(r,58,lambda j:((r.uniform(-1.25,1.25),r.uniform(-.6,.6),1),(r.uniform(-1,1),-.25,1)))
            if k in ('towels','cook','cradle'):
                for j in range(1 if k=='cradle' else 3): cushion(0,-.17,.71+j*.27,2.33,1.12,.35,textile if j!=1 else snow)
                if k=='cradle':
                    for i in S: post(i*1.39,0,2.4,.09)
                    fabric(0,0,2.33,3.21,1.63)
                    o(0,-.25,1.33,.47,'paper',snow,1.13)
                if k=='cook':
                    rod((-1,-.28,1.62),(1.2,-.28,1.62),.1)
                    rod((-.7,-.28,1.62),(.7,-.28,1.62),.33)
            if k=='herbs':
                for i in range(16):
                    x,y=r.uniform(-1.18,1.18),r.uniform(-.4,.4)
                    rod((x,y,.45),(x*.95,y-.16,1.39),.045,'moss')
                    o(x,y-.16,1.4,.17,'cloth',[gold,red,snow][i%3],1.,6)
                    o(x,y,1,.28,'moss')
            motif(0,-.84,.49,.3)
    elif k in ('bone','bench','fur','bedstead','seesaw','sled','hurdle','beam','desk','tools','puzzle','chalk'):
        if k=='bone':
            rod((-1,0,.41),(1,0,.41),.31,'paper')
            for i in S:
                for j in S: o(i*1.18,j*.33,.42,.46,'paper')
            b(0,0,.4,.48,.68,.69,'cloth',textile)
        elif k=='seesaw':
            for i in S: b(0,i*.53,.55,.81,.24,1.11,wall)
            rod((0,-.96,1),(0,.96,1),.18,brass)
            b(0,0,1.21,5.5,1.17,.2,wood,None,Y(.34))
            for i in S:
                b(i*2,0,1.39-i*.72,1.1,1.21,.17,'cloth',textile,Y(.34))
                rod((i*1.36,0,1.31-i*.47),(i*1.4,0,1.9-i*.47),.1)
                rod((i*1.4,-.54,1.9-i*.47),(i*1.4,.54,1.9-i*.47),.08,brass)
        else:
            for i in S:
                for j in S: post(i*1.23,j*.52,.91,.11)
                if k=='sled':
                    s.line([(i*1.21,1,.08),(i*1.21,-.94,.08),(i*1.21,-1.47,.56)],.1,wood)
            b(0,0,.94,3.06,1.54,.22)
            if k in ('bench','fur','bedstead','hurdle'):
                if k!='hurdle': cushion(0,0,1.11,3.1,1.5,.28,textile)
                if k=='fur': o(0,0,1.22,1.1,'fur',pale,.29)
                if k=='bench': b(0,.64,1.57,3.14,.28,.96,wood,None,X(-.17))
                if k=='bedstead':
                    cushion(1.11,0,1.4,.71,1.41,.4,snow)
                    for i in S:
                        # Gepolsterte Armstützen oder schwere Eisenbügel.
                        s.line([(i*.75,-.72,1.12),(i*.75,-.4,1.55),(i*.75,.4,1.55),(i*.75,.72,1.12)],.08,brass)
                if k=='hurdle':
                    for i in range(5): b(i*.62-1.25,0,1,.31,1.57,.22,'cloth',textile)
            if k in ('desk','chalk'):
                for j in range(3): book(-.45+j*.11,.05,1.2+j*.25,1.36,1.02,.24,[red,blue,textile][j])
                o(1,0,1.3,.24,'metal')
                rod((1,0,1.25),(1.4,0,2.4),.075,'paper',.17)
            if k=='tools':
                for j in range(3):
                    x=j*.92-1
                    rod((x,-.56,1.19),(x+.35,.54,1.19),.08)
                    b(x+.31,.34,1.28,.6,.34,.47,'metal')
            if k=='sled':
                for j in range(3): o((j-1)*.84,0,1.24,.42,wall)
            if k=='puzzle':
                for j in range(6):
                    b((j%3-1)*.79,(j//3-.5)*.7,1.27,.68,.64,.56,'cloth',[red,blue,gold][(j+j//3)%3],Z(.17*j))
                    o((j%3-1)*.79,(j//3-.5)*.7,1.55,.14,gem)
            motif(0,-.83,.92,.21)
    elif k in ('ball','duck','carrot','egg','orb','brazier','trophy','plinth','hive'):
        if k=='ball':
            o(0,0,1,1,'cloth',textile,n=16)
            for a in range(3):
                for i in range(16): rod(Z(a*PI/3)@X(PI/2)@P(1,i*PI/8,0)+Vector((0,0,1)), Z(a*PI/3)@X(PI/2)@P(1,(i+1)*PI/8,0)+Vector((0,0,1)),.034,brass,n=4)
            motif(0,-.99,1,.46)
        if k=='duck':
            o(0,0,.66,1,'cloth',gold,.69,15)
            o(0,-.47,1.56,.66,'cloth',gold,1,14)
            o(0,-1.09,1.41,.43,'cloth',red,.39)
            for i in S:
                o(i*.296,-1.012,1.68,.083,'cloth',(.02,.01,.01))
                o(i*.86,-.02,.75,.41,'cloth',(1,.41,.035),.64)
                if dark: s.line([(i*.33,-.4,1.99),(i*.55,-.39,2.26),(i*.5,-.4,2.59)],.158,'metal',7,.006)
            if bright: motif(.44,-.73,2.04,.24)
            if not dark: o(0,.84,.96,.29,'cloth',gold,1.4)
        if k=='carrot':
            lat(0,0,0,[(.1,0),(.58,1.27),(.51,1.6),(0,1.7)],'cloth',(1,.31,.05))
            for i in range(7): rod((0,0,1.41),P(.76,i*.9,2.6),.21,'moss',.04)
        if k in ('egg','orb'):
            lat(0,0,0,[(.73,0),(.65,.24),(.39,.49),(.7,.74)],wall)
            o(0,0,1.52,.71,gem if k=='orb' else 'paper',snow if k=='egg' else textile,1.33 if k=='egg' else 1,16)
            motif(0,-.64,1.61)
        if k in ('brazier','plinth','trophy'):
            lat(0,0,0,[(.85,0),(.85,.21),(.68,.26),(.49,.41),(.49,1.25),(.71,1.3),(.77,1.58),(0,1.58)],wall)
            motif(0,-.58,.81,.28)
            if k!='plinth':
                bowl(0,0,1.56,brass)
                if k=='trophy':
                    for i in S: s.line([(i*.4,0,2.44),(i*.98,0,2.77),(i*1.07,0,3.18),(i*.55,0,2.98)],.11,brass)
        if k=='hive':
            for j in range(6): o(0,0,j*.22,.95-.12*j,'thatch',snow,.4)
            o(0,-.74,.31,.21,'cloth',(.06,.03,.01))
    elif k in ('stump','logs','weights','rocks','warm'):
        if k=='stump':
            rod((0,0,.06),(0,0,1.42),1.1,'bark',.73,12)
            rod((0,0,1.41),(0,0,1.47),.67,'wood',n=12)
            for j in range(7): rod(P(1.29,j*.9,.09),P(.66,j*.9,.78),.2,'bark',.29)
            s.spiral((0,0,1.48),.43,face='z')
        if k=='logs':
            for j in range(3):
                y,z=(j-.5)*.88 if j<2 else 0,.49 if j<2 else 1.24
                s.rod((-1.5,y,z),(1.5,y,z),.47,'bark','wood',10)
            for i in S: b(i*1.02,0,.78,.1,1.86,1.45,'leather')
        if k=='weights':
            rod((-1.48,0,.68),(1.48,0,.68),.14,brass)
            for i in S:
                for j in range(3):
                    rod((i*(.84+j*.23),0,.68),(i*(1.06+j*.23),0,.68),.68-j*.08,wall,n=10)
        if k in ('rocks','warm'):
            for j in range(6):
                p=P(.72,j*1.26,.59) if j<5 else (0,0,1.41)
                o(*p,.71,'rock' if j<5 else wall,pale,1.06,7)
                if k=='warm': o(p[0],p[1],p[2]+.57,.23,gem)
            motif(0,-.77,1.43,.34)
    elif k in ('hoop','target','gong','swing','rope','ladder','wall','board','lineage','rack','brush','scroll'):
        for i in S: post(i*1.51,0,3.14)
        rod((-1.78,0,3.09),(1.78,0,3.09),.11,brass)
        if k=='ladder':
            for j in range(7): rod((-1.53,0,.37+.37*j),(1.53,0,.37+.37*j),.11)
        if k in ('target','gong','hoop'):
            if k=='hoop':
                for j in range(16): rod(P(1.35,j*PI/8,0).xzy+Vector((0,0,1.55)),P(1.35,(j+1)*PI/8,0).xzy+Vector((0,0,1.55)),.17,brass,n=6)
            else:
                for j in range(5):
                    a=len(s.v)
                    lat(0,0,.08*j,[(1.28-.24*j,0),(1.28-.24*j,.08),(0,.08)],('cloth' if k=='target' else brass),red if j%2==0 else snow,20)
                    s.v[a:] = [X(PI*.5)@v+Vector((0,0,1.61)) for v in s.v[a:]]
                if k=='gong': rod((1.45,-.5,.61),(.04,-.66,1.58),.09);o(.04,-.66,1.58,.23,'leather')
        if k in ('rope','swing'):
            for i in S:
                rod((i,0,3.07),(i,-.41,.57),.048,'thatch')
                if k=='rope':
                    for j in range(5): o(i,-.31+.054*j,.96+.38*j,.12,'thatch')
            if k=='swing': b(0,-.39,.51,2.24,1.04,.18)
        if k in ('wall','board','lineage'):
            b(0,0,1.59,2.98,.17,2.85,wall if k=='wall' else 'cloth',pale if k=='wall' else (.038,.095,.135))
            if k=='wall':
                for j in range(15): b((j%3-1)*.81+r.random()*.32,-.22,.4+j//3*.55,.39,.39,.24,'cloth',[red,textile,gold][j%3],Y(r.uniform(-.45,.45)))
            elif k=='board':
                s.spiral((-.41,-.16,1.88),.79,'paper',w=.042)
                for j in range(3): rod((.49,-.16,.85+j*.46),(1.2,-.16,.89+j*.46),.04,'paper')
            else:
                for j in range(7):
                    p=((j%4-1.5)*.66 if j>2 else 0 if j==0 else (j-1.5)*1.21,-.18,.71 if j==0 else 1.53 if j<3 else 2.45)
                    o(*p,.22,gem)
                    if j: rod(p,(0 if j<3 else -.59 if p[0]<0 else .59,-.19,.71 if j<3 else 1.53),.048,brass)
        if k in ('rack','brush','scroll'):
            for j in range(3):
                x=j-1
                rod((x,-.1,.2),(x,-.1,3.02),.11)
                if k=='rack': o(x,-.14,2,.34,'leather',red,2.11)
                if k=='brush':
                    b(x,-.15,1.02,.77,.39,1.46)
                    for m in range(6): b(x,-.52,.47+m*.21,.65,.56,.14,'thatch')
                if k=='scroll':
                    rod((x,-.13,.37),(x,-.13,2.81),.39,'paper')
                    b(x,-.13,1.6,.82,.82,.29,'cloth',textile)
        motif(0,-.19,3.13,.33)

    elif k in ('ring','tiers'):
        for j in range(3):
            y=(j-1)*.71
            h=.42+.48*j
            for i in range(-2,3):
                b(i, y-.028*i*i, h*.5, .99,.74,h,wall,pale,Z(-.054*i))
                b(i,y-.028*i*i,h,.99,.77,.13,wood if k=='ring' else 'cloth',pale if k=='ring' else textile,Z(-.054*i))
        if k=='tiers':
            for i in S: post(i*2.35,.8,2.4,.11)
            rod((-2.34,.83,2.3),(2.34,.83,2.3),.084,brass)
            for i in range(-2,3):
                b(i,.78,1.97,.91,.09,.63,'cloth',textile if i%2 else snow)
        else:
            for i in S: b(i*1.63,-.39,.51,.73,1.44,.15,'cloth',textile,X(.51))
    elif k=='slide':
        for i in S:
            post(i*.91,1.77,3.01)
            s.line([(i,-2.36,.41),(i,-1.23,.57),(i,1.26,3.11),(i,2.1,3.36)],.14,brass)
        for j in range(11):
            a=j/10
            b(0,1.8-3.73*a,1.58+1.39*math.cos(PI*a),2,.59,.19,'cloth',textile,X(math.atan(1.02*math.sin(PI*a))))
        for j in range(7): b(0,1.81,.38*j+.25,2,.34,.15)
        fabric(0,1.67,3.84,2.39,1)
    elif k=='hide':
        for i in range(11):
            a=i*PI/10
            b(1.6*math.cos(a),0,1.54*math.sin(a)+.11,.58,2.92,.56,wood,None,Y(-a))
        b(0,1.43,.66,2.6,.18,1.33,'cloth',textile)
        motif(0,-1.51,1.71)
    elif k=='pond':
        lat(0,0,0,[(1.94,0),(2,.4),(0,.44)],'glass',(.11,.68,1),20)
        for j in range(18):
            p=P(2,j*PI/9,.4)
            o(*p,.42,wall,pale,.82,7)
            if j in (3,4,8): o(*P(1.42,j*PI/9,.48),.43,'moss',leaf,.18)
    elif k in ('pot','smoker','tap'):
        if k=='pot':
            for j in range(8):
                rod(P(.77,j*PI/4,0),P(.96,j*PI/4,.34),.2,wood)
                o(*P(.53,j*PI/4,.49),.22,'ember')
            lat(0,0,.49,[(.42,0),(1,.57),(.89,1.09),(1,1.24),(.89,1.24),(.83,1.11)],'metal')
            lat(0,0,1.63,[(.87,0),(0,0)],'cloth',gold)
            rod((.27,0,1.61),(.89,0,2.45),.09)
        if k=='smoker':
            b(0,0,1.11,1.88,1.33,2.22,wall)
            b(0,-.7,1.01,1.37,.1,1.76,'metal')
            for j in range(5): b(0,-.77,.44+j*.29,.97,.05,.1,gem)
            fabric(0,0,2.27,2.48,1.62)
            lat(0,0,2.75,[(.5,0),(.38,.72),(.43,1.29),(.54,1.42),(.41,1.47),(.37,1.28)],wall)
        if k=='tap':
            b(0,0,.55,2.62,1.1,1.1,wall)
            for i in (-1,0,1):
                s.line([(i,0,.78),(i,0,1.81),(i,-.79,1.81),(i,-.96,1.62)],.128,brass)
                rod((i,-.96,1.62),(i,-.96,.14),.078,'glass')
        motif(0,-.91,1.22 if k!='tap' else .79,.28)
    elif k in ('dummy','dance','crest','crown'):
        if k=='dummy':
            post(0,0,3.12)
            rod((-1.66,0,2.07),(1.66,0,2.07),.13)
            o(0,0,1.72,.72,'thatch',snow,1.3)
            for i in S: o(i*1.35,0,2.09,.44,'thatch')
        if k in ('dance','crown'):
            lat(0,0,0,[(1.3,0),(1.3,.16),(1.18,.34),(0,.34)],wall)
            for j in range(9):
                a=j*PI*2/9
                rod(P(1.08,a,.32),P(1.3,a,1.47 if k=='crown' else .71),.35,brass,.02)
                o(*P(1.29,a,1.49 if k=='crown' else .72),.12,gem)
            if k=='dance':
                for i in S:
                    s.line([(i*.77,0,.34),(i*.98,0,1.5),(i*.55,0,2.43),(0,0,1.74)],.12,brass)
                    o(i*.44,0,1.73,.28,gem)
        else:
            h=2.92 if k=='dummy' else .71
            o(0,0,h,.73,'fur' if k=='crest' else 'thatch',pale)
            for i in S:
                rod((i*.43,0,h+.25),(i*.71,0,h+1.04),.27,brass,.02)
                o(i*.32,-.61,h+.1,.098,'metal')
            o(0,-.69,h-.14,.22,'metal')
            motif(0,-.65,h-.78,.37)
    elif k=='climb':
        for j in range(4):
            p=P(1,j*PI/2,0)
            post(p.x,p.y,1+j*.72,.57)
            o(p.x,p.y,1+j*.72,.69,'cloth',textile,.26)
    elif k=='tome':
        b(0,0,1.32,1,1.92,2.64,'paper')
        b(0,-1,1.32,1.23,.32,2.76,'cloth',textile)
        for i in range(2):
            b(.58*(i*2-1),0,1.32,.16,2.13,2.76,'cloth',textile)
            b(0,-1,.37+1.89*i,1.22,.42,.13,brass)
        motif(0,-1.24,1.29,.49)
    elif k=='helix':
        lat(0,0,0,[(1.1,0),(1.05,.27),(.94,.4),(0,.4)],wall)
        for j in range(24):
            for i in S:
                a=P(.8*i,j*.46,.43+j*.2)
                rod(a,P(.8*i,(j+1)*.46,.63+j*.2),.114,brass if i==1 else gem)
            if j%2==0: rod(a,P(-.8,j*.46,.43+j*.2),.067,'glass')
        o(0,0,5.38,.35,gem)
    else:
        raise ValueError(k)
    # Aus Zinn gegossene Glutrune oder Blumenschnitzerei an der Stirnseite.
    if mode and k in ('stump','ball','pond','ladder','pot','carrot','logs','egg','hive','weights','climb','honey','bone','ring','helix','slide','silk','tiers','bench','brazier','trophy'):
        base=min(p[2] for p in s.v)
        mid=(max(p[2] for p in s.v)-base)*.49
        motif(0,min(p[1] for p in s.v)+.09,base+mid,min(.35,mid*.45))
    # Gleiches Tragwerk trotz Schmuck, kein Versatz beim Wechsel.
    s.v = [Vector(v) for v in s.v]
    for axis, length in enumerate(sizes[k]):
        a=min(v[axis] for v in s.v)
        span=max(v[axis] for v in s.v)-a
        for v in s.v: v[axis]=((v[axis]-a)/span-(.5 if axis<2 else 0))*length
    if mode:
        for i,col in enumerate(s.c):
            tone = (1.21,1.08,.91) if bright else (.65,.47,.51)
            s.c[i] = (*(min(1.,col[j]*tone[j]) for j in range(3)),col[3])
    return s


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    only=sys.argv[sys.argv.index('--')+2:]
    data={}
    for name,stages in plans.items():
        done=set()
        data[name]={}
        for level,parts in enumerate(stages,1):
            batch=[]
            for row in parts:
                k,x,z,a,h=(row+(0,0))[:5]
                label='beast_'+name+'_'+k
                batch.append([label,x,h,z,round(math.degrees(a),3)])
                if k in done or (only and name not in only): continue
                done.add(k)
                for mode,end in enumerate(['','_light','_dark']):
                    sculpt(k,mode).save(label+end)
            data[name][str(level)]=batch
    path=Path(__file__).resolve().parents[1]/'game/modules/works/stages.json'
    path.write_text('{\n'+',\n'.join('  "' + n + '": {\n'+',\n'.join('    "' + l + '": '+json.dumps(v) for l,v in d.items())+'\n  }' for n,d in data.items())+'\n}\n',encoding='utf-8')

if __name__=='__main__': build()
