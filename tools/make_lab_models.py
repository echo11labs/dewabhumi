"""Run with Blender in background mode from the repository root."""
from pathlib import Path
import math
import random
import bpy
from mathutils import Vector

OUTPUT = Path("assets/generated").resolve()
OUTPUT.mkdir(parents=True, exist_ok=True)

def material(name, color):
    existing = bpy.data.materials.get(name)
    if existing:
        return existing
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    return mat

WOOD = material("Sal-inspired timber", (.16, .09, .045))
MUD = material("Earthen plaster", (.52, .37, .21))
STONE = material("River stone", (.21, .21, .17))
DOOR = material("Recessed opening", (.042, .025, .014))
THATCH = [material(f"Thatch {i}", (.37 + i*.035, .24 + i*.025, .11 + i*.015)) for i in range(5)]

def finish(obj, mat):
    obj.data.materials.append(mat)
    return obj

def box(pos, size, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    obj = bpy.context.object
    obj.scale = size
    return finish(obj, mat)

def beam(start, end, radius, mat, sides=6):
    a, b = Vector(start), Vector(end)
    delta = b-a
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius*.72,
                                   depth=delta.length, location=(a+b)/2)
    obj = bpy.context.object
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return finish(obj, mat)

def blob(pos, scale, mat, detail=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1, location=pos)
    obj = bpy.context.object
    obj.scale = scale
    return finish(obj, mat)

def dwelling(width, length, eave, rise, open_sided, rng):
    box((0,0,.13),(width+.14,length+.16,.27),STONE)
    if not open_sided:
        box((0,0,eave/2),(width,length,eave),MUD)
        box((.35,-length/2-.012,.74),(.66,.045,1.34),DOOR)
        box((-.7,-length/2-.025,1.05),(.43,.06,.39),DOOR)
        box((width/2+.025,.2,1.04),(.045,.40,.38),DOOR)
        box((0,-length/2-.31,.09),(1.1,.63,.18),STONE)
    for x in (-width/2,width/2):
        for y in (-length/2,0,length/2):
            box((x,y,eave/2),(.13,.13,eave),WOOD)
        beam((x,-length/2-.2,eave),(x,length/2+.2,eave),.085,WOOD)
    span = width/2+.42
    angle = math.atan2(rise,span)
    roof_length = math.hypot(span,rise)
    for side in (-1,1):
        for row in range(4):
            t = (row+.5)/4
            for strip in range(math.ceil((length+.78)/.22)):
                y = -(length+.58)/2+strip*.22
                tuft = box((side*span*t,y,eave+rise*(1-t)+rng.uniform(-.025,.025)),
                           (roof_length*.29,.24,.10+rng.uniform(0,.04)),rng.choice(THATCH))
                tuft.rotation_euler.y = side*angle
    beam((0,-length/2-.54,eave+rise),(0,length/2+.54,eave+rise),.14,THATCH[2])
    for y in (-length/2-.06,length/2+.06):
        for side in (-1,1):
            beam((0,y,eave+rise-.10),(side*span,y,eave-.09),.07,WOOD)
        if not open_sided:
            for i in range(-5,6):
                x = i*width/12
                height = rise*(1-abs(x)/span)-.15
                box((x,y,eave+height/2),(.27,.11,height),WOOD if i%3==0 else MUD)
    if open_sided:
        for x in (-.7,.1,.85):
            blob((x,-.1,.55),(.45,.52,.32),THATCH[1])

def tree(index, rng):
    h = [4.5, 5.9, 4.2, 5.2, 3.1][index]
    spread = [1.7, 1.95, 1.35, 1.5, 1.27][index]
    beam((0,0,0),(.18,.06,h*.83),.18 if index != 4 else .12,WOOD)
    greens = [material(f"Canopy {index}-{i}",(.07+i*.018+index*.004,.128+i*.027+index*.006,.043+i*.009))
              for i in range(5)]
    for n in range(12):
        angle = n*2.39996
        radius = rng.uniform(.25,1)*spread
        x, y = math.cos(angle)*radius, math.sin(angle)*radius
        z = h*(.70+rng.uniform(-.08,.20)) - radius*.19
        if n%2 == 0:
            beam((0,0,h*.45),(x,y,z),.072,WOOD)
        s = rng.uniform(.38,.71)*spread
        blob((x,y,z),(s,s*.9,s*rng.uniform(.55,.94)),rng.choice(greens),2)

def worker(index):
    cloth = material(f"Worker cloth {index}",[(.32,.13,.065),(.13,.22,.23),(.35,.27,.11),
                     (.24,.15,.19),(.17,.22,.10)][index])
    skin = material("Worker skin",(.43,.25,.15))
    for x in (-.12,.12):
        beam((x,0,.11),(x,.04,.78),.087,WOOD)
        blob((x,-.055,.08),(.095,.15,.08),DOOR)
    blob((0,0,.96),(.26,.19,.38),cloth,2)
    blob((0,-.025,1.43),(.15,.145,.19),skin,2)
    blob((0,.006,1.54),(.16,.15,.11),WOOD,2)
    for side in (-1,1):
        beam((side*.19,0,1.19),(side*.32,-.12,.83),.08,cloth)
        blob((side*.32,-.12,.82),(.085,.08,.10),skin,2)
    if index%2 == 0:
        blob((0,.22,1.02),(.22,.17,.22),THATCH[1],2)

def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.convert(target="MESH")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), export_format="GLB")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

# Clear default objects while retaining authored materials.


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for index, (name, dimensions) in enumerate([
    ("jhupro",(3.2,3.6,1.65,1.12,False)),
    ("kuti",(4.1,4.4,2.05,1.32,False)),
    ("chhapro",(3.6,4.5,1.85,1.04,True)),
]):
    dwelling(*dimensions, random.Random(15+index))
    export(name)
for index in range(5):
    tree(index, random.Random(80+index))
    export(f"tree{index}")
    worker(index)
    export(f"worker{index}")
