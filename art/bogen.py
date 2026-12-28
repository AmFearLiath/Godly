"""Blender -b -P art/bogen.py -- game/assets/models/decor
Fahrbahn auf Null, schmales Gesims über drei gemauerten Gewölben.
"""
import os
import sys
import math
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape


def bridge():
    s = Shape()
    honey, limestone, old = (.89, .732, .483), (.78, .726, .632), (.48, .43, .345)

    def course(x, y, z, w, d, h, col, bevel=.036):
        s.box((x,y,z), (w,d,h), "cut", bevel=bevel, shade=col, seed=len(s.v)%47)
    for x in (-12., -4., 4., 12.):
        width = 2 if abs(x)==12 else 1.54
        course(x,0,-3.38,width,4.68,5.24,old)
        course(x,0,-5.58,min(2,width+.42),5,.84,old)
        for z in (-4.12,-3.57,-1.23):
            course(x,0,z,min(2,width+.19),4.97,.195,honey)
        course(x,0,-.8,width,4.69,.75,limestone)
    for mid in (-8., 0., 8.):
        for i in range(17):
            a, b = [v*math.pi/17 for v in (i, i+1)]
            for front in (False, True):
                # Gewölbesteine hinter der Archivolte reichen bis unter das Deck.
                r = 3.18 if front else 3.226
                depth = 2.466 if front else 2.336
                z0 = -3.64
                corners = [(mid+r*math.cos(u), z0+2.55*math.sin(u)) for u in (b,a)]
                if front:
                    corners += [(mid+(r+.454)*math.cos(u),z0+3.023*math.sin(u)) for u in (a,b)]
                else:
                    corners += [(corners[1][0],-.39),(corners[0][0],-.39)]
                pts = [Vector((x,y,z)) for y in (-depth,depth) for x,z in corners]
                tone = tuple(v*(.84+.16*(i%3)*.5) for v in (honey if front else limestone))
                for face in [(0,1,2,3),(7,6,5,4),(1,0,4,5),(2,1,5,6),(3,2,6,7),(0,3,7,4)]:
                    quad = [pts[j] for j in face]
                    s.face(quad, "cut", [Vector(((v.x+v.y)*.45,(v.z+v.y)*.45)) for v in quad],tone,.82)
    course(0,0,-.313,26.,5.,.275,honey)
    for row in range(5):
        for i in range(18):
            course(-13+(i+.5)*26/18,row-2,-.091,26/18-.003,.998,.182,limestone if (i+row)%3 else old,.019)
    for side in (-1,1):
        for i in range(26):
            x = i-12.5
            course(x,side*2.235,.322,.996,.397,.756,limestone)
            course(x,side*2.235,.753,.994,.486,.134,honey,.026)
        for x in (-12.66,-8,-4,0,4,8,12.66):
            course(x,side*2.169,.398,.58,.553,.93,old)
            course(x,side*2.169,.905,.667,.63,.168,honey)
            s.box((x,side*2.457,.373),(.213,.065,.213),"brass",
                  bevel=.026,turn=Matrix.Rotation(math.pi/4,3,'Y'))
    for i,ends in enumerate(((-13,13),(-2.5,2.5),(-6.,.989))):
        values = [v[i] for v in s.v]
        assert abs(min(values)-ends[0])<.001 and abs(max(values)-ends[1])<.001
    s.save("bridge_stone")


if __name__=="__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bridge()
