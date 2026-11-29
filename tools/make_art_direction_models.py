"""Build P01.2 weathering variants through the original recovery Blender pipeline."""
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import make_recovery_models as recovery
import bpy

OUTPUT = Path("assets/art_direction").resolve()
OUTPUT.mkdir(parents=True, exist_ok=True)
recovery.OUTPUT = OUTPUT

WEATHERING = {
    "fresh": {
        "thatch": [(0.31,.23,.12),(.37,.28,.15),(.43,.33,.18),(.47,.37,.21)],
        "bark": [(.13,.10,.064),(.19,.15,.10),(.233,.186,.128)],
        "plaster": [(.44,.367,.270),(.51,.435,.33),(.59,.508,.39)],
        "stone": [(.15,.15,.13),(.21,.216,.18),(.26,.27,.229),(.32,.329,.28)],
    },
    "aged": {
        "thatch": [(.18,.153,.098),(.22,.188,.126),(.26,.221,.149),(.28,.243,.170)],
        "bark": [(.09,.072,.053),(.14,.11,.079),(.17,.132,.095)],
        "plaster": [(.39,.329,.241),(.46,.393,.304),(.51,.439,.346)],
        "stone": [(.13,.14,.12),(.18,.19,.16),(.23,.245,.206),(.28,.292,.249)],
    },
    "dark": {
        "thatch": [(.10,.087,.065),(.126,.104,.073),(.143,.119,.087),(.171,.141,.103)],
        "bark": [(.067,.056,.041),(.101,.082,.061),(.131,.101,.073)],
        "plaster": [(.321,.265,.191),(.39,.328,.239),(.465,.384,.289)],
        "stone": [(.12,.118,.101),(.17,.166,.14),(.23,.222,.176),(.26,.25,.21)],
    },
}

BUILDINGS = [
    ("jhupro",3.1,3.5,1.5,.33),("kuti",4.2,4.5,1.95,.42),("chhapro",3.75,4.2,1.66,.30),
    ("goth",4.55,5.0,1.83,.33),("granary",2.9,3.1,1.29,.26),("workshop",4.4,4.8,1.89,.37),
]


def arrange_master():
    for obj in bpy.context.scene.objects:
        obj.hide_set(False)
        building = obj.name.rsplit("_", 1)
        if building[-1] in WEATHERING:
            column = next(i for i, spec in enumerate(BUILDINGS) if spec[0] == building[0])
            row = list(WEATHERING).index(building[-1])
            obj.location = (column * 7, row * 7, 0)
        else:
            obj.location = (0 if obj.name == "green_crop" else 7, -7, 0)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("Weathered surfaces and crop vertex colours")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .92
    colors = nodes.new("ShaderNodeVertexColor")
    colors.layer_name = "Color"
    material.node_tree.links.new(colors.outputs["Color"], shader.inputs["Base Color"])
    initial_palettes = dict(recovery.PALETTES)
    for weather, palette in WEATHERING.items():
        recovery.PALETTES.update(palette)
        for index, (name, width, depth, height, footings) in enumerate(BUILDINGS):
            model = recovery.Model(f"{name}_{weather}")
            recovery.architecture(model, random.Random(316+index), width, depth, height, footings, name)
            recovery.export(model, material)
    recovery.PALETTES.update(initial_palettes)
    for name, palette in (
        ("green_crop",[(.083,.182,.048),(.115,.236,.063),(.15,.285,.088)]),
        ("gold_crop",[(.26,.19,.076),(.39,.303,.129),(.52,.417,.202)]),
    ):
        recovery.PALETTES["gold"] = palette
        model = recovery.Model(name, detail=0)
        recovery.plant(model, random.Random(189), "millet")
        recovery.export(model, material)
    arrange_master()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT.parent/"source"/"art_direction.blend"), compress=True)

if __name__ == "__main__":
    main()
