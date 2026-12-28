"""Abgetretene Kalksteinstufe und Wegpfosten. Nullpunkt vorn oben, +Y führt bergauf.
blender -b -P art/treppe.py -- game/assets/models/decor
"""
import bpy
import os
import sys
from math import exp, sin, pi
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape


def step(s):
    # Die durchgehende dunkle Lagerfuge schließt auch bei Schrägsicht die Platten ab.
    s.box((0,.275,-.139),(2.954,.509,.162),"cut",bevel=.014,shade=(.39,.328,.277))
    x = -1.5
    for i, (w,c) in enumerate(((.542,.69),(.713,.88),(.599,.82),(.677,.91),(.469,.73))):
        start = len(s.v)
        s.box((x+w/2,.275,-.099),(w-.011,.55,.198),"cut",bevel=.036 if i in (0,4) else .049,
              scale=.71,shade=(c,.954*c,.823*c),seed=7+i)
        # Breitere, glattgelaufene Vorderlippe in der Mitte. Tritte zu beiden Seiten
        # der Wegachse haben ungleiche Mulden aus dem Stein gewaschen.
        for j in range(start,len(s.v)):
            v = s.v[j]
            a,b,z = v
            if abs(a)>1.49:
                v.x = 1.5 if a>0 else -1.5
            wear = exp(-((a+.41)/.46)**2)+.77*exp(-((a-.34)/.37)**2)
            v.y += (.009+sin(7*a)*.008+.017*wear)*(1-b/.55)
            if a< -1.4 or a>1.4: v.y = b
            v.z -= (.025*wear+.008*(.5+.5*sin(a*13+2*b)))*max(0.,1-b/.5)*max(0.,1+z*6)
            r,g,blue,_ = s.c[j]
            moss = min(1.,max(0.,(abs(a)-.86)*1.46))*(.52+.44*sin(11*a-5*b))
            s.c[j] = (r*(1-.53*moss),g*(1-.19*moss),blue*(1-.64*moss),.94+z*1.94)
        x += w
    for k,target in enumerate(((-1.5,1.5),(0.,.55),(-.22,0.))):
        axis = [v[k] for v in s.v]
        print(k,min(axis),max(axis),target,flush=True)
        assert max(abs(min(axis)-target[0]),abs(max(axis)-target[1]))<1e-5
    s.save("step")


def post(s):
    # Eingelassener Sockel, heller Schlussstein und Messingrauten tal- und bergseits.
    s.box((0,0,-.074),(.354,.357,.564),"cut",bevel=.046,rough=.016,shade=(.43,.46,.31),seed=5)
    s.box((0,0,.343),(.284,.288,.43),"cut",bevel=.038,rough=.013,shade=(.77,.703,.581),seed=3)
    s.box((0,0,.523),(.313,.316,.056),"brass",bevel=.013)
    s.box((0,0,.604),(.377,.379,.138),"cut",bevel=.037,rough=.009,shade=(.97,.91,.81),seed=4)
    for side in (-1,1):
        s.box((0,.144*side,.36),(.121,.026,.121),"brass",Matrix.Rotation(pi/4,3,'Y'),.009)
    s.save("step_post")


if __name__=="__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    step(Shape())
    post(Shape())
