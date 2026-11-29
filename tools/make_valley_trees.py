"""Create the stylized Sal, Peepal and Khair visual variants and woodland debris from project geometry.

Run with --factory-startup so Blender does not load user extensions whose bundled numpy
shadows the engine copy (that aborts the glTF exporter with "No module named 'numpy.ma'").
"""
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
import make_recovery_models as shared

ROOT = Path("assets/production/valley").resolve()

# height, crown radius, crown base fraction, canopy palette
SPECS = {
    "sal": (6.2, 1.36, .58, "valley_leaf"),
    "peepal": (5.4, 2.24, .48, "valley_shade"),
    "khair": (4.6, 1.62, .52, "valley_olive"),
}

# Deeper, more saturated foliage than the P01 recovery palette so the valley canopy does
# not read as dusty sage under this scene's ambient fill.
shared.PALETTES["valley_leaf"] = [(.040, .112, .020), (.058, .150, .028), (.078, .188, .038), (.100, .222, .048)]
shared.PALETTES["valley_shade"] = [(.030, .094, .026), (.045, .128, .034), (.062, .162, .044), (.082, .196, .055)]
shared.PALETTES["valley_olive"] = [(.058, .116, .028), (.078, .146, .036), (.100, .178, .046), (.124, .210, .056)]
shared.PALETTES["valley_reed"] = [(.062, .090, .032), (.086, .118, .042), (.112, .146, .054)]
shared.PALETTES["valley_seedhead"] = [(.128, .104, .052), (.158, .130, .068)]
shared.PALETTES["deadwood"] = [(.175, .139, .112), (.222, .181, .146), (.268, .222, .18)]


def trunk(model, rng, height, crown_base, base_radius):
    bark = shared.pick(rng, "bark")
    middle = Vector((.09, -.03, height * crown_base))
    upper = Vector((.18, .05, height * .95))
    model.timber((0, 0, -.06), middle, base_radius, base_radius * .52, bark)
    model.timber(middle, upper, base_radius * .52, base_radius * .19, bark, 6)
    # Root flare so the stem does not read as a floating pole.
    for i in range(4):
        angle = i * math.tau / 4 + .38
        reach = base_radius * 2.2
        model.timber((0, 0, 0), (math.cos(angle) * reach, math.sin(angle) * reach, -.03),
                     base_radius * .42, .022, shared.pick(rng, "bark"), 5)


def build_tree(name, height, radius, crown_base, palette, detail):
    rng = random.Random(271 + list(SPECS).index(name))
    model = shared.Model(name if detail else name + "_lod", detail)
    trunk(model, rng, height, crown_base, .31 if detail else .27)
    low = height * crown_base
    high = height * .99
    # A filled inner crown keeps the canopy attached to the stem at every angle.
    core = Vector((.13, .02, low + (high - low) * .50))
    spread = radius * .74
    model.stone(core, (spread, spread * (.74 if name == "khair" else .88),
                       (high - low) * .50), shared.pick(rng, palette), rng)
    tiers = 3 if detail else 2
    per_tier = 6 if detail else 5
    blobs = 3 if detail else 2
    for tier in range(tiers):
        t = (tier + .55) / tiers
        attach_z = low + (high - low) * t * .84
        ring = radius * (1.06 - .40 * t)
        for branch in range(per_tier):
            theta = branch * math.tau / per_tier + tier * .54
            axis = Vector((math.cos(theta), math.sin(theta), 0))
            root = Vector((.10, .03, attach_z))
            reach = ring * (.58 + rng.uniform(0, .44))
            elbow = root + axis * reach * .48 + Vector((0, 0, .18))
            tip = root + axis * reach + Vector((0, 0, .34 + .30 * (1 - t)))
            model.timber(root, elbow, .088, .055, shared.pick(rng, "bark"), 5)
            model.timber(elbow, tip, .055, .017, shared.pick(rng, "bark"), 5)
            for k in range(blobs):
                f = (k + 1) / blobs
                at = elbow.lerp(tip, f)
                span = radius * .56 * (.92 + .18 * (1 - t)) * rng.uniform(.88, 1.12)
                model.stone(at, (span, span * (.74 if name == "khair" else .88),
                                 span * (.54 if name == "khair" else .74)),
                            shared.pick(rng, palette), rng)
                if detail:
                    for _ in range(3):
                        offset = Vector((rng.uniform(-.8, .8) * span, rng.uniform(-.8, .8) * span,
                                         rng.uniform(.10, .34) * span))
                        model.blade(at + offset, .30, .10 if name == "peepal" else .08,
                                    rng.random() * math.tau, .18, shared.pick(rng, palette))
    return model


def build_sapling(detail):
    rng = random.Random(733)
    model = shared.Model("sapling" if detail else "sapling_lod", detail)
    bark = shared.pick(rng, "bark")
    low = Vector((.02, 0, 1.34))
    top = Vector((.06, .02, 2.32))
    model.timber((0, 0, -.04), low, .062, .034, bark, 5)
    model.timber(low, top, .034, .012, bark, 5)
    for i in range(5 if detail else 3):
        theta = i * math.tau / (5 if detail else 3) + .3
        axis = Vector((math.cos(theta), math.sin(theta), 0))
        at = low.lerp(top, .18 + i * .16) + axis * (.30 + .05 * i)
        model.timber(at - axis * .18, at + axis * .10, .026, .012, bark, 5)
        span = .40 * rng.uniform(.85, 1.15)
        model.stone(at, (span, span * .86, span * .70), shared.pick(rng, "valley_leaf"), rng)
        if detail:
            for _ in range(3):
                model.blade(at + Vector((rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(.05, .3))),
                            .22, .07, rng.random() * math.tau, .14, shared.pick(rng, "valley_leaf"))
    return model


def build_dead_tree(detail):
    rng = random.Random(911)
    model = shared.Model("dead_tree" if detail else "dead_tree_lod", detail)
    bark = shared.pick(rng, "deadwood")
    middle = Vector((.10, -.04, 2.9))
    top = Vector((.22, .08, 5.25))
    model.timber((0, 0, -.05), middle, .28, .15, bark)
    model.timber(middle, top, .15, .035, bark, 6)
    for i in range(4):
        angle = i * math.tau / 4 + .45
        reach = .55
        model.timber((0, 0, 0), (math.cos(angle) * reach, math.sin(angle) * reach, -.03),
                     .12, .025, bark, 5)
    branches = 6 if detail else 4
    for i in range(branches):
        t = .30 + i * (.62 / branches)
        root = Vector((.10, -.02, 5.25 * t))
        theta = i * 2.39996 + .7
        axis = Vector((math.cos(theta), math.sin(theta), 0))
        length = (1.05 - .55 * t) * rng.uniform(.85, 1.15)
        tip = root + axis * length + Vector((0, 0, length * .42))
        elbow = root.lerp(tip, .55) - Vector((0, 0, .07))
        model.timber(root, elbow, .072, .044, bark, 5)
        model.timber(elbow, tip, .044, .012, bark, 5)
        if detail:
            model.timber(elbow, elbow + axis * .22 + Vector((0, 0, .18)), .026, .008, bark, 4)
    return model


def build_stump(detail):
    rng = random.Random(1217)
    model = shared.Model("stump" if detail else "stump_lod", detail)
    bark = shared.pick(rng, "bark")
    core = shared.pick(rng, "deadwood")
    model.timber((0, 0, -.07), (0, 0, .40), .235, .205, bark, 9)
    model.timber((0, 0, .40), (0, 0, .44), .205, .195, core, 9)
    for i in range(5):
        angle = i * math.tau / 5 + .21
        model.timber((0, 0, 0), (math.cos(angle) * .40, math.sin(angle) * .40, -.02),
                     .085, .015, bark, 4)
    if detail:
        for i in range(3):
            angle = i * 2.39996
            model.box((math.cos(angle) * .13, math.sin(angle) * .13, .45),
                      (.05, .28, .015), core, angle)
    return model


def build_fallen_branch(detail):
    rng = random.Random(1601)
    model = shared.Model("fallen_branch" if detail else "fallen_branch_lod", detail)
    bark = shared.pick(rng, "deadwood")
    start = Vector((-.95, 0, .13))
    finish = Vector((.92, .08, .10))
    middle = start.lerp(finish, .55) + Vector((0, .04, .02))
    model.timber(start, middle, .145, .10, bark, 6)
    model.timber(middle, finish, .10, .035, bark, 6)
    for i in range(3):
        root = start.lerp(finish, .30 + i * .22)
        theta = rng.uniform(0, math.tau)
        axis = Vector((math.cos(theta), math.sin(theta), 0))
        tip = root + axis * (.55 + rng.uniform(0, .3)) + Vector((0, 0, .16))
        model.timber(root, tip, .036, .009, bark, 4)
        if detail:
            model.timber(root, root + axis * .30 + Vector((0, 0, .05)), .022, .007, bark, 4)
    return model


def _blade(model, base, across, direction, tall, colour, rng):
    tip = base + direction * tall * .30 + Vector((0, 0, tall))
    mid = base.lerp(tip, .55)
    model.mesh([base - across * .022, base + across * .022, mid + across * .013, mid - across * .013],
               [(0, 1, 2), (0, 2, 3)], colour)
    model.mesh([mid - across * .013, mid + across * .013, tip + across * .004, tip - across * .004],
               [(0, 1, 2), (0, 2, 3)], tuple(min(1.0, c * 1.14) for c in colour))
    return tip


def build_grass_tuft(detail):
    """Green meadow tuft replacing the straw-coloured recovery asset behind the tuft ID."""
    rng = random.Random(2027)
    model = shared.Model("grass_tuft" if detail else "grass_tuft_lod", detail)
    for i in range(13 if detail else 8):
        yaw = i * 2.39996
        direction = Vector((math.cos(yaw), math.sin(yaw), 0))
        across = Vector((-direction.y, direction.x, 0))
        base = direction * (.02 + .016 * (i % 3))
        _blade(model, base, across, direction, .40 + .07 * (i % 3),
               shared.pick(rng, "valley_leaf"), rng)
    return model


def build_bank_reeds(detail):
    """Taller olive-green riverbank reed clump with a few seed heads."""
    rng = random.Random(2213)
    model = shared.Model("bank_reeds" if detail else "bank_reeds_lod", detail)
    for i in range(11 if detail else 7):
        yaw = i * 2.39996 + .3
        direction = Vector((math.cos(yaw), math.sin(yaw), 0))
        across = Vector((-direction.y, direction.x, 0))
        base = direction * (.03 + .014 * i)
        tip = _blade(model, base, across, direction, .92 + .10 * (i % 3),
                     shared.pick(rng, "valley_reed"), rng)
        if i < 4:
            model.mesh([tip - across * .026, tip + across * .026, tip + Vector((0, 0, .15))],
                       [(0, 1, 2)], shared.pick(rng, "valley_seedhead"))
    return model


def build_litter(detail):
    """Flat leaf-litter patch: scattered quads hugging the ground."""
    rng = random.Random(1877)
    model = shared.Model("litter" if detail else "litter_lod", detail)
    for i in range(9 if detail else 5):
        angle = rng.uniform(0, math.tau)
        radius = rng.uniform(0, .62)
        at = Vector((math.cos(angle) * radius, math.sin(angle) * radius, rng.uniform(.006, .022)))
        model.box(at, (rng.uniform(.10, .22), rng.uniform(.07, .15), .006),
                  rng.choice([(.176, .112, .043), (.243, .152, .061), (.145, .097, .038),
                              (.222, .187, .079)]), rng.uniform(0, math.tau))
    return model


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    shared.OUTPUT = ROOT
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("Valley vegetation shared vertex palette")
    material.use_nodes = True
    material.use_backface_culling = False
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .91
    colour = nodes.new("ShaderNodeVertexColor")
    colour.layer_name = "Color"
    material.node_tree.links.new(colour.outputs["Color"], shader.inputs["Base Color"])
    for name, spec in SPECS.items():
        for detail in (1, 0):
            shared.export(build_tree(name, *spec, detail), material)
    for detail in (1, 0):
        shared.export(build_sapling(detail), material)
        shared.export(build_dead_tree(detail), material)
        shared.export(build_stump(detail), material)
        shared.export(build_fallen_branch(detail), material)
        shared.export(build_litter(detail), material)
        shared.export(build_grass_tuft(detail), material)
        shared.export(build_bank_reeds(detail), material)
    for i, obj in enumerate(bpy.context.scene.objects):
        obj.hide_set(False)
        obj.location.x = (i // 5) * 9
        obj.location.y = (i % 5) * 7
    masters = Path("assets/source/art01c").resolve()
    masters.mkdir(parents=True, exist_ok=True)
    (masters / ".gdignore").touch()
    bpy.ops.wm.save_as_mainfile(filepath=str(masters / "valley_trees.blend"))
    print("ART-01C vegetation export complete")


if __name__ == "__main__":
    main()
