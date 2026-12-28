"""Fischfang am Hafen. Blender +Y liegt hinten, Einheiten in Metern.
blender -b -P art/fischmarkt.py -- game/assets/models/decor
"""
import bpy
import sys
import os
from math import sin, cos, tau, pi
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape

bpy.ops.wm.read_factory_settings(use_empty=True)


def catch(s, pos, a=0, size=1):
    """Silberbauch mit grünem Rücken, Flosse und Auge. Kopf auf der +X-Seite."""
    start = len(s.v)
    s.lathe((0,0,0),[(0,-.24),(.08,-.176),(.107,-.048),(.086,.064),(.023,.203),
            (.076,.289),(.0,.279)],"cloth",8,(.52,.83,.88),squash=.59)
    for sign in (-1,1):
        s.ball((.018,.041*sign,-.174),.017,"cloth",6,4,(.019,.008,.006))
        s.box((.063,.055*sign,-.025),(.061,.007,.117),"cloth",
              Matrix.Rotation(.47,3,'Y'),.001,shade=(.94,.39,.066))
    for j in range(start,len(s.v)):
        p=s.v[j]
        if p.x<-.012 and p.z<.196:
            s.c[j]=(.022,.258,.313,1)
        if p.z>.21:
            s.c[j]=(.035,.448,.467,1)
        s.v[j]=Matrix.Rotation(a,3,'Y') @ (p*size)+Vector(pos)


def rack(s):
    for x in (-1.13,1.13):
        s.rod((x,0,.0),(x,0,2.053),.092,"wood","wood",7,.072)
        s.rod((x,-.38,.04),(x,.38,.04),.064,"wood","wood",6)
        if x<0:
            for z in (.85,1.82):
                s.rod((-1.29,-.063,z),(1.29,-.063,z+.032),.058,"wood","wood",7)
                for i in range(-3,4):
                    t=i*.298+.045*sin(i+z)
                    level=z-.465+.054*cos(i*17+z)
                    s.rod((t,-.136,z+.04),(t,-.136,level+.185),.014,"cloth",sides=4)
                    catch(s,(t,-.14,level),.141*sin(i*31),1+.174*sin(i*23+z))
        for z in (.85,1.82):
            s.rod((x,0,z-.051),(x,0,z+.061),.106,"cloth","cloth")
    s.save("fishrack")


def net(s):
    for x in (-1.22,1.22):
        s.rod((x,0,0),(x,0,1.87),.087,"wood","wood",7,.074)
        s.rod((x,0,1.63),(x,0,1.73),.095,"cloth","cloth")
    def point(i,j):
        f=1-(i/10.)**2
        return (i*.123,-.033-.187*f*sin(j*.47),1.68-.108*j-.32*f)
    for side in (-1,1):
        for i in range(-22,23,2):
            pts=[point(i+side*j,j) for j in range(12) if abs(i+side*j)<=10]
            if len(pts)>1:
                s.line(pts,.012,"cloth",4)
    for j in (0,11):
        s.line([point(i,j) for i in range(-10,11,2)],.028,"cloth",5)
    for i in range(-8,9,4):
        s.ball(point(i,0),.087,"cloth",7,4,(.99,.224,.017))
    for i in range(-5,7,5):
        catch(s,Vector(point(i,5))+Vector((0,-.085,.0)),i*.54+.67)
    s.save("fishnet")


def basket(s):
    s.lathe((0,0,0),[(.263,.0),(.40,.427),(.348,.428),(.28,.158),(0,.155)],"wood",14,(.98,.7,.352),squash=.83)
    for j in range(6):
        z=.045+j*.072
        r=.291+j*.023
        s.lathe((0,0,z),[(r-.017,-.022),(r,.0),(r,.018),(r-.018,.035)],"wood",14,(.7,.422,.182),squash=.83)
    s.line([(.364*cos(i*pi/10),0,.38+.449*sin(i*pi/10)) for i in range(11)],.024,"wood",6)
    for i in range(-1,2):
        catch(s,(i*.046,i*.144,.413+.024*cos(i)),pi*(.48+i*.069),1.21)
    s.save("fishbasket")


rack(Shape())
net(Shape())
basket(Shape())
