"""Author the original P01.1 meshes in Blender. No third-party mesh inputs."""
import math
from pathlib import Path
import random

import bpy
from mathutils import Vector

OUTPUT = Path("assets/recovery").resolve()
OUTPUT.mkdir(parents=True, exist_ok=True)
PALETTES = {
    "bark": [(0.115, 0.076, 0.040), (0.17, 0.112, 0.055), (0.21, 0.14, 0.073)],
    "leaf": [(0.071, 0.132, 0.037), (0.105, 0.185, 0.050), (0.144, 0.239, 0.066), (0.190, 0.29, 0.085)],
    "olive": [(0.095, 0.145, 0.036), (0.135, 0.192, 0.050), (0.181, 0.245, 0.060), (0.225, 0.291, 0.075)],
    "shade": [(0.050, 0.115, 0.044), (0.074, 0.158, 0.059), (0.105, 0.208, 0.077), (0.142, 0.253, 0.094)],
    "stone": [(0.145, 0.143, 0.11), (0.21, 0.205, 0.16), (0.265, 0.255, 0.185), (0.32, 0.305, 0.235)],
    "plaster": [(0.47, 0.322, 0.176), (0.57, 0.406, 0.245), (0.66, 0.49, 0.312)],
    "thatch": [(0.255, 0.146, 0.060), (0.355, 0.226, 0.087), (0.414, 0.277, 0.111), (0.48, 0.333, 0.141)],
    "woven": [(0.234, 0.149, 0.070), (0.299, 0.198, 0.095), (0.379, 0.255, 0.128)],
    "dark": [(0.042, 0.024, 0.013)],
    "clay": [(0.27, 0.11, 0.057), (0.42, 0.18, 0.097)],
    "gold": [(0.34, 0.24, 0.082), (0.49, 0.36, 0.131), (0.62, 0.48, 0.188)],
    "cow": [(0.33, 0.187, 0.107), (0.55, 0.45, 0.33), (0.18, 0.119, 0.075)],
}

class Model:
    def __init__(self, name, detail=1):
        self.name = name
        self.detail = detail
        self.vertices = []
        self.faces = []
        self.colors = []

    def mesh(self, points, faces, color):
        start = len(self.vertices)
        self.vertices.extend(points)
        self.faces.extend(tuple(start + index for index in face) for face in faces)
        self.colors.extend([(*color, 1.0)] * len(faces))

    def timber(self, start, end, a, b, color, sides=7):
        start, end = Vector(start), Vector(end)
        direction = (end - start).normalized()
        right = direction.cross(Vector((0, 0, 1)))
        if right.length < 0.001:
            right = direction.cross(Vector((0, 1, 0)))
        right.normalize()
        up = direction.cross(right)
        rings = [point + radius * (right * math.cos(i*math.tau/sides) + up * math.sin(i*math.tau/sides))
                 for point, radius in ((start, a), (end, b)) for i in range(sides)]
        faces = [(i, (i+1)%sides, (i+1)%sides+sides, i+sides) for i in range(sides)]
        self.mesh(rings, faces + [tuple(reversed(range(sides))), tuple(range(sides, sides*2))], color)

    def box(self, at, size, color, angle=0):
        x, y, z = at
        w, d, h = (value/2 for value in size)
        s, c = math.sin(angle), math.cos(angle)
        vertices = [(x + xx*c - yy*s, y + xx*s + yy*c, z + zz)
                    for zz in (-h, h) for xx, yy in ((-w,-d),(w,-d),(w,d),(-w,d))]
        self.mesh(vertices, ((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)), color)

    def stone(self, at, size, color, rng):
        x, y, z = at
        sx, sy, sz = size
        points = [(x+math.cos(i*math.tau/7)*sx*rng.uniform(.77,1.1),
                   y+math.sin(i*math.tau/7)*sy*rng.uniform(.76,1.05),
                   z+sz*rng.uniform(-.12,.12)) for i in range(7)]
        peak = [(x+sx*.16,y-sy*.17,z+sz)]
        self.mesh(points+peak, [(i,(i+1)%7,7) for i in range(7)], color)

    def blade(self, at, length, width, angle, lean, color):
        root = Vector(at)
        side = Vector((math.cos(angle), math.sin(angle), 0))*width
        axis = Vector((-math.sin(angle), math.cos(angle), 0))*lean
        peak = root + axis + Vector((0, 0, length))
        mid = root.lerp(peak, .55)
        self.mesh([root-side*.34, root+side*.34, mid+side, peak, mid-side, mid+Vector((0,0,width*.35))],
                  [(0,1,5),(1,2,5),(2,3,5),(3,4,5),(4,0,5)], color)

    def finish(self, material):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        color_attribute = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        for polygon, color in zip(mesh.polygons, self.colors):
            for index in polygon.loop_indices:
                color_attribute.data[index].color = color
        mesh.materials.append(material)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj

def pick(rng, name):
    return rng.choice(PALETTES[name])

def architecture(model, rng, width, depth, height, foundation, kind):
    w, d = width/2, depth/2
    open_wall = kind in ("chhapro", "workshop")
    plank_wall = kind in ("goth", "granary")
    wall = "woven" if plank_wall else "plaster"
    base = foundation
    eave = height + base
    roof_rise = width * (.30 if kind == "goth" else .40)
    overhang = .44 if kind != "granary" else .30
    for side in (-1, 1):
        for i in range(math.ceil(width/.25)):
            x = -w+(i+.5)*width/math.ceil(width/.25)
            model.stone((x,side*d,0),(.17,.18,base*.61),pick(rng,"stone"),rng)
            model.stone((x+.04,side*(d-.027),base*.40),(.15,.15,base*.58),pick(rng,"stone"),rng)
        for i in range(math.ceil(depth/.28)):
            y = -d+(i+.5)*depth/math.ceil(depth/.28)
            model.stone((side*w,y,0),(.15,.19,base*.97),pick(rng,"stone"),rng)
    if kind == "granary":
        for x in (-w*.78,w*.78):
            for y in (-d*.78,d*.78):
                model.timber((x,y,.17),(x,y,.94),.14,.10,pick(rng,"bark"))
                model.box((x,y,.70),(.46,.42,.12),pick(rng,"stone"))
        base += .58
        eave += .58
    model.box((0,0,base+.015),(width+.06,depth+.07,.12),pick(rng,"bark"))
    for x in (-w,w):
        for y in (-d,0,d):
            model.timber((x,y,base),(x+rng.uniform(-.04,.04),y,eave+.04),.13,.105,pick(rng,"bark"),5)
        model.box((x,0,eave),(.19,depth+.29,.22),pick(rng,"bark"))
        if not open_wall or x < 0:
            for i in range(7):
                model.box((x,-d+(i+.5)*depth/7,(base+eave)*.5),(.13,depth/7+.015,eave-base),
                          pick(rng,wall))
            model.box((x+.023,0,base+(eave-base)*.48),(.17,depth+.02,.095),pick(rng,"bark"))
            for side in (-1,1):
                model.timber((x,side*d,base+.13),(x,side*.50,eave-.14),.067,.055,pick(rng,"bark"),5)
    for y in (-d,d):
        if not open_wall or y > 0:
            for i in range(9):
                center = -w+(i+.5)*width/9
                door = abs(center) < .48 and y < 0
                opening = center > .65 and center < 1.25 and y < 0 and width > 3.3
                lower = base + (1.38 if door else .97 if opening else 0)
                model.box((center,y,(eave+lower)*.5),(width/9+.013,.13,eave-lower),pick(rng,wall))
                if opening:
                    model.box((center,y,base+.30),(width/9,.14,.60),pick(rng,wall))
            for center, depth_open, opening_width, sill in [(0,1.43,.99,0),(.96,.48,.59,.61)]:
                if center and width <= 3.3:
                    continue
                front = y - .09
                for sign in (-1,1):
                    model.box((center+sign*opening_width*.5,front,base+sill+depth_open/2),
                              (.11,.13,depth_open+.12),pick(rng,"bark"))
                model.box((center,front,base+sill+depth_open),(opening_width+.15,.16,.12),pick(rng,"bark"))
                model.box((center,y+.13,base+sill+depth_open/2),(opening_width,.09,depth_open),pick(rng,"dark"))
            model.box((0,y-.061,base+.13),(width+.08,.15,.11),pick(rng,"bark"))
        model.mesh([(-w,y,eave),(w,y,eave),(0,y,eave+roof_rise)], [(0,1,2),(2,1,0)], pick(rng,wall))
        face = y + math.copysign(.081, y)
        model.box((0,face,eave+.08),(width+.08,.12,.13),pick(rng,"bark"))
        model.timber((0,face,eave+.07),(0,face,eave+roof_rise-.075),.097,.071,pick(rng,"bark"),5)
        for side in (-1,1):
            x = side*w*.45
            model.timber((x,face,eave+.08),(0,face,eave+roof_rise*.74),.063,.046,pick(rng,"bark"),5)
    span = w+overhang
    for side in (-1,1):
        for row in range(7):
            a = row/7
            b = min(1.04,(row+1.3)/7)
            for j in range(math.ceil((depth+.92)/.16)):
                step = (depth+.92)/math.ceil((depth+.92)/.16)
                y = -d-.47 + j*step
                wobble = rng.uniform(-.034,.034)
                tile = [(side*span*t, yy, eave + roof_rise*(1-t)+wobble+offset)
                        for t, yy, offset in [(a,y,.07),(b,y-.027,.035),(b,y+step+.025,.043),(a,y+step,.075),
                                              (b,y-.027,-.08),(b,y+step+.025,-.08)]]
                color = pick(rng,"thatch")
                roll = {"goth": .82, "workshop": .89, "granary":1.10}.get(kind,1.0)
                model.mesh(tile, [(0,1,2,3),(3,2,1,0),(1,4,5,2),(2,5,4,1)],
                           tuple(value*roll for value in color))
        for y in (-d-.3,-d,0,d,d+.3):
            model.timber((0,y,eave+roof_rise-.10),(side*span,y,eave-.10),.088,.061,pick(rng,"bark"))
    for j in range(math.ceil((depth+1)/.30)):
        y = -d-.46+j*.30
        model.timber((0,y,eave+roof_rise+.06),(0,y+.33,eave+roof_rise+.05),.144,.132,pick(rng,"thatch"))
    for i in range(4):
        x = .61+i*.26
        model.stone((x,-d-.44,.01),(.20,.25,.17),pick(rng,"stone"),rng)
    model.timber((-w+.25,-d-.34,.04),(-w+.25,-d-.34,.46),.235,.19,pick(rng,"clay"),10)

def tree(model,rng,height,crown,palette):
    trunk=[Vector((0,0,-.05))]
    for i in range(1,6):
        trunk.append(Vector((rng.uniform(-.17,.17)*i/3,rng.uniform(-.18,.18)*i/3,height*i/5)))
        model.timber(trunk[i-1],trunk[i],height*(.042-.006*(i-1)),height*(.042-.006*i),pick(rng,"bark"))
    for i in range(5):
        angle=i*2.4
        model.timber((math.cos(angle)*.47, math.sin(angle)*.47, -.03),trunk[0]+Vector((0,0,.27)),
                     .057,height*.029,pick(rng,"bark"),5)
    for i in range(10):
        angle=i*2.39996+rng.uniform(-.24,.24)
        ratio=(i+2)/12
        reach=crown*(.58+.53*math.sin(ratio*math.pi))*rng.uniform(.78,1.08)
        node=trunk[min(4,2+i//3)]
        elbow=node+Vector((math.cos(angle)*reach*.54,math.sin(angle)*reach*.54,height*.10))
        tip=Vector((math.cos(angle)*reach,math.sin(angle)*reach,height*(.66+.29*ratio)))
        model.timber(node,elbow,.072,.047,pick(rng,"bark"),5)
        model.timber(elbow,tip,.049,.014,pick(rng,"bark"),5)
        for j in range(3):
            center=tip.lerp(elbow,j*.19)+Vector((rng.uniform(-.24,.24),rng.uniform(-.24,.24),j*.19))
            model.stone(center-Vector((0,0,crown*.28)),(crown*.40,crown*.36,crown*.47),pick(rng,palette),rng)
            for _ in range(12 if model.detail else 4):
                orientation=rng.random()*math.tau
                distance=crown*rng.uniform(.11,.51)
                start=center+Vector((math.cos(orientation)*distance,math.sin(orientation)*distance,
                                    rng.uniform(-.31,.37)*crown))
                model.blade(start,crown*rng.uniform(.14,.43),crown*rng.uniform(.095,.20),
                            orientation,crown*rng.uniform(.12,.33),pick(rng,palette))

def bush(model,rng,species):
    palette=("shade","leaf","olive")[species%3]
    for i in range(11):
        angle=i*2.39996
        distance=rng.uniform(.24,.75)
        tip=(math.cos(angle)*distance,math.sin(angle)*distance,rng.uniform(.19,.57))
        model.timber((0,0,.01),tip,.024,.010,pick(rng,"bark"),4)
        for _ in range(9 if model.detail else 3):
            p=(tip[0]+rng.uniform(-.23,.23),tip[1]+rng.uniform(-.21,.21),tip[2]+rng.uniform(-.11,.18))
            model.blade(p,rng.uniform(.09,.27),rng.uniform(.06,.14),rng.random()*math.tau,.11,pick(rng,palette))

def plant(model,rng,kind):
    height={"tuft":.32,"fern":.42,"reeds":.80,"seedling":.20,"millet":.77,"stubble":.15}[kind]
    for i in range(11 if model.detail else 5):
        theta=i*2.39996
        at=(rng.uniform(-.20,.20),rng.uniform(-.20,.20),.005)
        length=height*rng.uniform(.57,1.08)
        palette="gold" if kind in ("millet","stubble") else "leaf"
        model.blade(at,length,.039 if kind!="fern" else .058,theta,rng.uniform(.05,.22),pick(rng,palette))
        if kind=="millet":
            model.timber((at[0],at[1],.03),(at[0]-.03,at[1],length+.12),.011,.006,pick(rng,"olive"),4)
            model.timber((at[0]-.03,at[1],length),(at[0]-.04,at[1],length+.15),.038,.023,pick(rng,"gold"),5)

def livestock(model,rng):
    model.timber((0,-.56,.86),(0,.53,.88),.43,.38,pick(rng,"cow"),10)
    for x in (-.24,.24):
        for y in (-.43,.41):
            model.timber((x,y,.045),(x*.84,y,.69),.074,.097,pick(rng,"cow"),6)
    model.timber((0,-.46,.96),(0,-.81,1.06),.28,.19,pick(rng,"cow"),8)
    model.timber((0,-.79,1.11),(0,-1.13,.79),.19,.15,pick(rng,"cow"),8)
    for x in (-1,1):
        model.timber((x*.095,-.84,1.18),(x*.34,-.81,1.37),.050,.011,pick(rng,"stone"),6)
    model.timber((0,.49,1.0),(.19,.82,.55),.036,.021,pick(rng,"dark"),5)

def furnishings(model,rng,kind):
    if kind == "wood_stack":
        for level, count in enumerate((5,4,3)):
            for index in range(count):
                x = (index-(count-1)*.5)*.18
                z = .11+level*.155
                end = rng.uniform(.32,.50)
                model.timber((x,-end,z),(x,end,z+.02),.103,.077,pick(rng,"bark"),7)
                model.timber((x,-end-.010,z),(x,-end-.013,z),.071,.072,pick(rng,"woven"),7)
    elif kind == "basket":
        for row in range(5):
            half = .16+row*.035
            for i in range(12):
                angle = i*math.tau/12
                model.box((math.cos(angle)*half,math.sin(angle)*half,.06+row*.070),
                          (.08,.147,.077),pick(rng,"woven"),angle)
        model.timber((0,0,.02),(0,0,.12),.19,.20,pick(rng,"woven"),12)
    else:
        for i,size in enumerate((.24,.17,.135)):
            x = (i-1)*.38
            model.timber((x,0,.02),(x,0,.24),size*.67,size,pick(rng,"clay"),10)
            model.timber((x,0,.24),(x,0,.42),size,size*.71,pick(rng,"clay"),10)
            model.timber((x,0,.42),(x,0,.47),size*.85,size*.85,pick(rng,"clay"),10)

def export(model, material):
    obj=model.finish(material)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT/f"{model.name}.glb"),export_format="GLB",
                              use_selection=True, export_all_vertex_colors=True)
    obj.hide_set(True)
    obj.select_set(False)

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material=bpy.data.materials.new("Shared opaque vertex palette")
    material.use_nodes=True
    material.use_backface_culling=False
    nodes=material.node_tree.nodes
    shader=nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value=.91
    colors=nodes.new("ShaderNodeVertexColor")
    colors.layer_name="Color"
    material.node_tree.links.new(colors.outputs["Color"],shader.inputs["Base Color"])
    specs=[("jhupro",3.1,3.5,1.5,.33),("kuti",4.2,4.5,1.95,.42),("chhapro",3.75,4.2,1.66,.30),
           ("goth",4.55,5.0,1.83,.33),("granary",2.9,3.1,1.29,.26),("workshop",4.4,4.8,1.89,.37)]
    for i,(name,w,d,h,f) in enumerate(specs):
        model=Model(name)
        architecture(model,random.Random(316+i),w,d,h,f,name)
        export(model,material)
    for i in range(8):
        for detail in (1,0):
            model=Model(f"tree{i}"+("" if detail else "_lod"), detail)
            tree(model,random.Random(291+i),[4.5,5.8,5.3,4.2,5.2,2.1,2.65,3.05][i],
                 [1.44,1.52,1.68,1.31,1.62,.65,.81,.93][i],("leaf","shade","olive")[i%3])
            export(model,material)
    for i in range(4):
        model=Model(f"bush{i}")
        bush(model,random.Random(531+i),i)
        export(model,material)
    for i,kind in enumerate(("tuft","fern","reeds","seedling","millet","stubble")):
        model=Model(kind)
        plant(model,random.Random(185+i),kind)
        export(model,material)
    model=Model("cattle")
    livestock(model,random.Random(22))
    export(model,material)
    for i,kind in enumerate(("wood_stack","basket","pottery")):
        model=Model(kind)
        furnishings(model,random.Random(946+i),kind)
        export(model,material)
    model=Model("bank_stone")
    for i in range(6):
        rng=random.Random(78+i)
        model.stone((rng.uniform(-.44,.44),rng.uniform(-.37,.37),-.03),(.32,.28,.21),pick(rng,"stone"),rng)
    export(model,material)
    for obj in bpy.context.scene.objects:
        obj.hide_set(False)
    source = OUTPUT.parent / "source" / "recovery.blend"
    source.parent.mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=True)

if __name__=="__main__":
    main()

