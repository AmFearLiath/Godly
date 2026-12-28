"""Treppenstufe und Randpfosten für steile Wege. Platzhalter, bis Astras Modelle da sind.
Vorderkante oben liegt im Nullpunkt, die Stufe reicht in Blender nach +Y, im Spiel also nach -Z bergauf.
blender -b -P art/treppe.py -- game/assets/models/decor"""
import bpy
import os
import random
import sys
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from form import Shape

bpy.ops.wm.read_factory_settings(use_empty=True)
r = random.Random(5)


def step(s):
    # Vier ausgetretene Platten nebeneinander, darunter Unterbau, damit am Hang nichts schwebt
    x = -1.5
    for i, w in enumerate((.66, .84, .7, .8)):
        l = .9 + r.uniform(-.05, .05)
        s.box((x + w / 2, .275 + r.uniform(-.015, .025), -.11 - r.uniform(0, .018)), (w - .018, .55, .22), "cut", Matrix.Rotation(r.uniform(-.03, .03), 3, 'Z'), .045, .035, shade=(l, l * .97, l * .9), seed=i + 2)
        x += w
    s.box((0, .3, -.42), (2.9, .46, .5), "rock", bevel=.05, rough=.05, shade=(.62, .58, .52), seed=9)
    s.save("step")


def post(s):
    s.box((0, 0, .2), (.26, .26, .8), "cut", bevel=.05, rough=.05, shade=(.86, .82, .75), seed=3)
    s.box((0, 0, .63), (.34, .34, .12), "cut", bevel=.04, rough=.04, shade=(.98, .95, .88), seed=4)
    s.save("step_post")


step(Shape())
post(Shape())
