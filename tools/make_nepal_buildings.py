"""Author ART-01D Nepal-inspired rural buildings and cultural props.

Traditional Himalayan rural typology, fictionally adapted: dry-stone plinth, exposed sal
timber frame, packed-earth or woven infill, deep-eaved thatch, low doorways, small vents.
Geometry is original. Run with:
  blender --background --factory-startup --python-exit-code 1 --python tools/make_nepal_buildings.py
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import bpy
from make_recovery_models import Model

OUT = Path("assets/production/buildings").resolve()
OUT.mkdir(parents=True, exist_ok=True)

# Linear-space palette shared with the ART-01C valley so roofs and walls sit in the same register.
PAL = {
    "stone": [(0.16, 0.153, 0.132), (0.22, 0.212, 0.185), (0.28, 0.268, 0.228), (0.33, 0.317, 0.272)],
    "sal": [(0.145, 0.098, 0.056), (0.19, 0.132, 0.078), (0.235, 0.17, 0.105)],
    "sal_weathered": [(0.105, 0.088, 0.068), (0.14, 0.118, 0.09), (0.175, 0.15, 0.116)],
    "earth": [(0.30, 0.216, 0.135), (0.365, 0.27, 0.173), (0.42, 0.318, 0.208)],
    "earth_dark": [(0.23, 0.166, 0.104), (0.285, 0.208, 0.132)],
    "thatch": [(0.225, 0.166, 0.082), (0.285, 0.214, 0.108), (0.335, 0.256, 0.132), (0.38, 0.296, 0.158)],
    "thatch_weathered": [(0.16, 0.132, 0.082), (0.195, 0.16, 0.10), (0.235, 0.192, 0.12)],
    "bamboo": [(0.21, 0.185, 0.10), (0.26, 0.228, 0.128)],
    "rope": [(0.225, 0.19, 0.13), (0.27, 0.232, 0.162)],
    "clay": [(0.245, 0.108, 0.058), (0.32, 0.145, 0.078), (0.40, 0.196, 0.108)],
    "woven_light": [(0.26, 0.212, 0.132), (0.32, 0.262, 0.168)],
    "dark": [(0.028, 0.021, 0.015)],
    "ash": [(0.09, 0.082, 0.072)],
}


def pick(rng, key):
    return rng.choice(PAL[key])


def plinth(model, rng, w, d, height=0.36):
    """Dry-stone base course with a rammed-earth pad on top."""
    for side in (-1, 1):
        count = max(4, int(((w if side in (-1, 1) else d)) / 0.42))
        for i in range(count):
            t = (i + 0.5) / count
            if side == -1:
                at = (-w / 2 + t * w, -d / 2, height * 0.42)
            elif side == 1:
                at = (-w / 2 + t * w, d / 2, height * 0.42)
            elif side == -2:
                at = (-w / 2, -d / 2 + t * d, height * 0.42)
            else:
                at = (w / 2, -d / 2 + t * d, height * 0.42)
            model.stone(at, (0.20, 0.20, height * 0.42), pick(rng, "stone"), rng)
    model.box((0, 0, height + 0.02), (w + 0.12, d + 0.12, 0.08), pick(rng, "earth_dark"))
    for corner in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        model.box((corner[0] * w / 2, corner[1] * d / 2, height * 0.5),
                  (0.22, 0.22, height + 0.16), pick(rng, "stone"))
    return height + 0.06


def frame(model, rng, w, d, floor, wall_h, bays=3):
    """Exposed corner posts, sill and head beams, braces and floor joists."""
    timber = "sal" if rng.random() > .3 else "sal_weathered"
    top = floor + wall_h
    for sx in (-1, 1):
        for sy in (-1, 1):
            model.timber((sx * w / 2, sy * d / 2, floor), (sx * w / 2, sy * d / 2, top + 0.1),
                         .095, .085, pick(rng, timber), 6)
    for z, radius in ((floor + .05, .07), (top, .075)):
        for sy in (-1, 1):
            model.timber((-w / 2, sy * d / 2, z), (w / 2, sy * d / 2, z), radius, radius, pick(rng, timber), 6)
        for sx in (-1, 1):
            model.timber((sx * w / 2, -d / 2, z), (sx * w / 2, d / 2, z), radius, radius, pick(rng, timber), 6)
    for side in range(2):
        for i in range(1, bays):
            x = -w / 2 + w * i / bays
            y = d / 2 if side == 0 else -d / 2
            model.timber((x, y, floor), (x, y, top), .055, .05, pick(rng, timber), 5)
            if i % 2 == 0:
                model.timber((x, y, floor + .35), (x - .45, y, floor + 1.05), .035, .03, pick(rng, timber), 4)
    for i in range(bays * 2):
        y = -d / 2 + d * (i + .5) / (bays * 2)
        model.timber((-w / 2, y, floor - .04), (w / 2, y, floor - .04), .05, .05, pick(rng, "sal"), 5)
    return top


def wall_panel(model, rng, x0, y0, x1, y1, z0, z1, thick=.14, color="earth"):
    """Packed-earth infill between posts, slightly inset so the frame reads."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    model.box((cx, cy, (z0 + z1) / 2), (abs(x1 - x0), thick if abs(x1 - x0) > abs(y1 - y0) else thick,
                                          z1 - z0), pick(rng, color))


def walls(model, rng, w, d, floor, top, door_side=1):
    """Earth infill, low doorway, one shuttered vent and a bamboo lintel."""
    t = .16
    model.box((-w * .25, 0, (floor + top) / 2), (w * .5 - t, t, top - floor), pick(rng, "earth"))
    model.box((w * .25, 0, (floor + top) / 2), (w * .5 - t, t, top - floor), pick(rng, "earth"))
    model.box((0, -d / 2 + t / 2, (floor + top) / 2), (w - 2 * t, t, top - floor), pick(rng, "earth_dark"))
    door_w, door_h = .78, 1.62
    y = d / 2
    model.box((-w / 2 + (w / 2 - door_w / 2) / 2, y - t / 2, (floor + top) / 2),
              (w / 2 - door_w / 2, t, top - floor), pick(rng, "earth"))
    model.box((w / 2 - (w / 2 - door_w / 2) / 2, y - t / 2, (floor + top) / 2),
              (w / 2 - door_w / 2, t, top - floor), pick(rng, "earth"))
    model.box((0, y - t / 2, floor + door_h + (top - floor - door_h) / 2),
              (door_w, t, top - (floor + door_h)), pick(rng, "earth_dark"))
    model.box((0, y + .04, floor + door_h + .1), (door_w + .26, .1, .12), pick(rng, "sal"))
    for sx in (-1, 1):
        model.timber((sx * door_w / 2, y - .04, floor), (sx * door_w / 2, y - .04, floor + door_h),
                     .055, .05, pick(rng, "sal"), 5)
    model.box((0, y - .10, floor + door_h / 2), (door_w - .04, .07, door_h - .02), pick(rng, "sal_weathered"))
    vent_y = -d / 2
    model.box((.9, vent_y + .02, floor + top * .62), (.34, .06, .26), pick(rng, "dark"))
    for sx in (-1, 1):
        model.box((.9 + sx * .2, vent_y + .06, floor + top * .62), (.06, .08, .32), pick(rng, "sal"))
    return


def hip_roof(model, rng, w, d, eave, rise, overhang=.55, weathered=False, layers=4):
    """Deep-eaved hip thatch: rafters, then overlapping courses up to a bound ridge."""
    palette = "thatch_weathered" if weathered else "thatch"
    hw, hd = w / 2 + overhang, d / 2 + overhang
    ridge_half = max(0.35, hw - hd)
    ridge_z = eave + rise
    for sx, sy in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        model.timber((0, 0, eave), (sx * ridge_half, 0, ridge_z), .06, .05, pick(rng, "sal"), 5)
    for i in range(3):
        z = eave + rise * i / 3
        ridge_z_at = z
        left = -hw * (1 - i / 3.0) - 0.1
        right = hw * (1 - i / 3.0) + 0.1
        depth = hd * (1 - i / 3.4)
        for order, (za, zb) in enumerate(((z, z + rise / 3.2),)):
            tone = pick(rng, palette)
            model.box((0, -depth * .45, (za + zb) / 2), (right - left, depth * .95, .07),
                      tone if i % 2 == 0 else tuple(c * .86 for c in tone))
            model.box((0, depth * .45, (za + zb) / 2), (right - left, depth * .95, .07),
                      tuple(c * .92 for c in tone))
        if i == layers - 1:
            model.timber((-ridge_half, 0, ridge_z + .06), (ridge_half, 0, ridge_z + .06),
                         .16, .16, pick(rng, "rope"), 6)
            model.timber((0, -hd * .8, eave + .1), (0, hd * .8, eave + .1), .04, .04, pick(rng, "rope"), 4)
    for sy in (-1, 1):
        model.box((0, sy * hd, eave - .06), (hw * 2, .12, .12), pick(rng, "sal"))
    return ridge_z


def gable_roof(model, rng, w, d, eave, rise, overhang=.45):
    palette = "thatch"
    hw, hd = w / 2 + overhang, d / 2 + overhang
    for side in (-1, 1):
        for i in range(4):
            z0 = eave + rise * i / 4
            z1 = eave + rise * (i + 1) / 4
            width = w + overhang * 2
            tone = pick(rng, palette)
            model.box((0, side * (hd - (hd - .1) * i / 4 * 0.0), (z0 + z1) / 2),
                      (width, .55, .07), tuple(c * (1 - .04 * i) for c in tone))
        model.box((0, side * hd * .5, (eave + rise) / 2), (hw * 2, hd, .06), tuple(c * .9 for c in pick(rng, palette)))
    model.timber((0, -hd, eave + rise), (0, hd, eave + rise), .13, .13, pick(rng, "rope"), 6)
    for i in range(6):
        y = -d / 2 + d * i / 5
        model.timber((0, y, eave), (0, y, eave + rise), .05, .045, pick(rng, "sal"), 5)
    return eave + rise


def trough(model, rng, at):
    """Hewn feeding trough with a hay rack behind it."""
    x, y, z = at
    model.box((x, y, z + .26), (1.15, .42, .16), pick(rng, "sal_weathered"))
    for sy in (-1, 1):
        model.box((x, y + sy * .19, z + .36), (1.15, .06, .22), pick(rng, "sal"))
    model.timber((x - .5, y - .25, z), (x - .5, y - .25, z + .62), .05, .05, pick(rng, "sal"), 5)
    model.timber((x + .5, y - .25, z), (x + .5, y - .25, z + .62), .05, .05, pick(rng, "sal"), 5)
    for i in range(3):
        model.timber((x - .55, y - .28, z + .34 + i * .12), (x + .55, y - .28, z + .34 + i * .12),
                     .025, .025, pick(rng, "bamboo"), 4)


def build_jhupro(stage, rng, variant=0):
    model = Model("jhupro_%s" % stage)
    w, d = 3.4, 3.6
    floor = plinth(model, rng, w, d, .34)
    if stage == "foundation":
        return model
    top = frame(model, rng, w, d, floor, 1.55, 3)
    if stage == "frame":
        return model
    walls(model, rng, w, d, floor, top)
    if stage == "walls":
        return model
    hip_roof(model, rng, w, d, top, 1.05, .62, weathered=variant == 1)
    model.box((0, d / 2 + .42, floor - .12), (.9, .5, .16), pick(rng, "stone"))
    for i in range(3):
        model.box((w / 2 - .35 - i * .06, -d / 2 + .3, floor + .5 + i * .34), (.22, .5, .05), pick(rng, "bamboo"))
    model.timber((-.9, d / 2 + .1, .0), (-.9, d / 2 + .1, .55), .05, .05, pick(rng, "sal"), 5)
    model.timber((-.55, d / 2 + .28, .0), (-.55, d / 2 + .28, .5), .04, .04, pick(rng, "sal"), 5)
    return model


def build_kuti(stage, rng, variant=0):
    model = Model("kuti_%s" % stage)
    w, d = 4.3, 4.6
    floor = plinth(model, rng, w, d, .42)
    if stage == "foundation":
        return model
    top = frame(model, rng, w, d, floor, 1.9, 4)
    if stage == "frame":
        return model
    walls(model, rng, w, d, floor, top)
    if stage == "walls":
        return model
    hip_roof(model, rng, w, d, top, 1.25, .78, weathered=variant == 1)
    # Upper gallery: a shallow timber balcony under the eave on the entrance side.
    model.box((0, d / 2 + .3, floor + 1.55), (w * .62, .5, .08), pick(rng, "sal_weathered"))
    for sx in (-1, 1):
        model.timber((sx * w * .3, d / 2 + .5, floor), (sx * w * .3, d / 2 + .5, floor + 1.55),
                     .05, .05, pick(rng, "sal"), 5)
    for i in range(4):
        model.timber((-w * .3, d / 2 + .52, floor + .95 + i * .04), (w * .3, d / 2 + .52, floor + .95 + i * .04),
                     .03, .03, pick(rng, "bamboo"), 4)
    model.box((0, d / 2 + .55, floor - .05), (w * .55, .8, .12), pick(rng, "stone"))
    return model


def build_chhapro(stage, rng, variant=0):
    """Open-sided rest shelter: posts, low rail wall, thatch, a bench inside."""
    model = Model("chhapro_%s" % stage)
    w, d = 3.8, 4.2
    floor = plinth(model, rng, w, d, .22)
    if stage == "foundation":
        return model
    top = frame(model, rng, w, d, floor, 1.42, 3)
    if stage == "frame":
        return model
    # Woven back and side screens, open to the front.
    model.box((0, -d / 2 + .1, (floor + top) / 2), (w - .1, .12, top - floor), pick(rng, "bamboo"))
    for sx in (-1, 1):
        model.box((sx * w / 2, 0, (floor + top) / 2), (.12, d - .1, top - floor), pick(rng, "bamboo"))
    if stage == "walls":
        model.box((0, -d / 2 + .6, floor + .25), (w - .6, .55, .1), pick(rng, "sal_weathered"))
        return model
    hip_roof(model, rng, w, d, top, .95, .58, weathered=variant == 1)
    model.box((0, -d / 2 + .62, floor + .48), (w - .7, .5, .12), pick(rng, "sal_weathered"))
    for sx in (-1, 1):
        model.timber((sx * (w / 2 - .3), -d / 2 + .62, floor), (sx * (w / 2 - .3), -d / 2 + .62, floor + .44),
                     .05, .05, pick(rng, "sal"), 5)
    return model


def build_goth(stage, rng, variant=0):
    """Cattle shelter: plinth, six posts, woven back wall, deep thatch, trough and hay rack."""
    model = Model("goth_%s" % stage)
    w, d = 4.6, 5.2
    floor = plinth(model, rng, w, d, .26)
    if stage == "foundation":
        return model
    top = frame(model, rng, w, d, floor, 1.72, 3)
    for x in (-w / 2, 0, w / 2):
        for y in (-d / 2, d / 2):
            model.timber((x, y, floor), (x, y, top + .05), .1, .09, pick(rng, "sal"), 6)
    if stage == "frame":
        return model
    model.box((0, -d / 2 + .12, (floor + top) / 2), (w - .2, .16, top - floor), pick(rng, "bamboo"))
    walls(model, rng, w, d, floor, top)
    model.box((w / 2, 0, (floor + top) / 2), (.16, d * .55, top - floor), pick(rng, "bamboo"))
    if stage == "walls":
        return model
    hip_roof(model, rng, w, d, top, 1.0, .82, weathered=variant == 1)
    trough(model, rng, (-.9, -d / 2 + .55, floor))
    trough(model, rng, (1.15, -d / 2 + .55, floor))
    for i in range(4):
        model.box((w / 2 - .5, d / 2 - .45 - i * .28, floor + .18), (.42, .36, .3), pick(rng, "thatch"))
    model.box((0, d / 2 + .6, floor - .05), (1.2, .7, .14), pick(rng, "stone"))
    return model


def build_granary(stage, rng, variant=0):
    """Raised kothar: four stone piers with rat guards, timber box, thatch gable."""
    model = Model("granary_%s" % stage)
    w, d = 3.0, 3.2
    lift = .85
    if stage == "foundation":
        for sx in (-1, 1):
            for sy in (-1, 1):
                model.stone((sx * w / 3, sy * d / 3, lift * .45), (.3, .3, lift * .55), pick(rng, "stone"), rng)
        model.box((0, 0, .05), (w + .3, d + .3, .1), pick(rng, "earth_dark"))
        return model
    for sx in (-1, 1):
        for sy in (-1, 1):
            model.stone((sx * w / 3, sy * d / 3, lift * .45), (.3, .3, lift * .55), pick(rng, "stone"), rng)
            model.box((sx * w / 3, sy * d / 3, lift + .02), (.62, .62, .07), pick(rng, "stone"))
    floor = lift + .06
    top = frame(model, rng, w, d, floor, 1.25, 2)
    if stage == "frame":
        return model
    for side in range(4):
        if side == 0:
            model.box((0, d / 2 - .1, (floor + top) / 2), (w - .1, .14, top - floor), pick(rng, "sal_weathered"))
        elif side == 1:
            model.box((0, -d / 2 + .1, (floor + top) / 2), (w - .1, .14, top - floor), pick(rng, "sal_weathered"))
        else:
            model.box(((-1 if side == 2 else 1) * w / 2, 0, (floor + top) / 2), (.14, d - .1, top - floor),
                      pick(rng, "sal_weathered"))
    model.box((0, d / 2 + .02, floor + .5), (.62, .06, .95), pick(rng, "dark"))
    if stage == "walls":
        return model
    gable_roof(model, rng, w, d, top, .78, .5)
    return model


def build_props():
    rng = random.Random(881)
    # Doko: conical carrying basket with shoulder straps.
    m = Model("prop_doko")
    for i in range(11):
        a0, a1 = i * math.tau / 11, (i + 1) * math.tau / 11
        r0, r1 = .21, .175
        m.mesh([(math.cos(a0) * r0, math.sin(a0) * r0, 0), (math.cos(a1) * r0, math.sin(a1) * r0, 0),
                (math.cos(a1) * r1, math.sin(a1) * r1, .46), (math.cos(a0) * r1, math.sin(a0) * r1, .46)],
               [(0, 1, 2, 3)], pick(rng, "bamboo") if i % 2 else pick(rng, "woven_light"))
    m.mesh([(0, 0, .46), (.16, 0, .46), (0, .16, .46)], [(0, 1, 2)], pick(rng, "bamboo"))
    export(m, "prop_doko")
    # Nanglo: flat winnowing tray.
    m = Model("prop_nanglo")
    for i in range(14):
        a0, a1 = i * math.tau / 14, (i + 1) * math.tau / 14
        m.mesh([(0, 0, .04), (math.cos(a0) * .34, math.sin(a0) * .34, .06),
                (math.cos(a1) * .34, math.sin(a1) * .34, .06)], [(0, 1, 2)], pick(rng, "bamboo"))
    m.timber((0, 0, 0), (0, 0, .04), .03, .03, pick(rng, "sal"), 5)
    export(m, "prop_nanglo")
    # Clay water vessel (ghaito) with a narrow neck.
    m = Model("prop_ghaito")
    rings = [(0.00, .10), (.07, .20), (.19, .24), (.30, .17), (.36, .10)]
    prev = None
    for z, radius in rings:
        ring = [(math.cos(i * math.tau / 10) * radius, math.sin(i * math.tau / 10) * radius, z) for i in range(10)]
        if prev is not None:
            for i in range(10):
                m.mesh([prev[i], prev[(i + 1) % 10], ring[(i + 1) % 10], ring[i]],
                       [(0, 1, 2, 3)], pick(rng, "clay"))
        prev = ring
    export(m, "prop_ghaito")
    # Firewood stack: split sal lengths laid crosswise.
    m = Model("prop_firewood")
    for row in range(3):
        for i in range(4 - row):
            x = -.45 + i * .26 + (row * .12)
            m.timber((x, -.12, .1 + row * .18), (x, .12, .1 + row * .18), .09, .085,
                     pick(rng, "sal_weathered"), 6)
    export(m, "prop_firewood")
    # Hay bundle tied with rope.
    m = Model("prop_hay")
    for i in range(5):
        m.timber((-0.0, -0.0, .12 + i * .05), (0.0, 0.0, .12 + i * .05), .3 - i * .03, .28 - i * .03,
                 pick(rng, "thatch"), 7)
    m.timber((0, 0, .42), (0, 0, .46), .34, .34, pick(rng, "rope"), 6)
    export(m, "prop_hay")
    # Wooden stool.
    m = Model("prop_stool")
    m.box((0, 0, .28), (.42, .3, .05), pick(rng, "sal_weathered"))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.timber((sx * .16, sy * .11, 0), (sx * .16, sy * .11, .26), .028, .028, pick(rng, "sal"), 5)
    export(m, "prop_stool")
    # Grinding stone (silauto) with a roller.
    m = Model("prop_grinding")
    m.box((0, 0, .16), (.95, .42, .2), pick(rng, "stone"))
    m.mesh([(-.34, -.15, .26), (.3, -.15, .26), (.34, .15, .26), (-.3, .15, .26)], [(0, 1, 2, 3)],
           pick(rng, "ash"))
    m.timber((-.1, 0, .28), (-.1, 0, .36), .12, .1, pick(rng, "stone"), 7)
    export(m, "prop_grinding")
    # Grain sack, tied at the neck.
    m = Model("prop_sack")
    for i in range(8):
        a0, a1 = i * math.tau / 8, (i + 1) * math.tau / 8
        m.mesh([(math.cos(a0) * .19, math.sin(a0) * .19, 0), (math.cos(a1) * .19, math.sin(a1) * .19, 0),
                (math.cos(a1) * .16, math.sin(a1) * .16, .42), (math.cos(a0) * .16, math.sin(a0) * .16, .42)],
               [(0, 1, 2, 3)], pick(rng, "woven_light"))
    m.timber((0, 0, .42), (0, 0, .52), .05, .03, pick(rng, "rope"), 6)
    export(m, "prop_sack")


SHARED_MATERIAL = None


def material():
    global SHARED_MATERIAL
    if SHARED_MATERIAL is not None:
        return SHARED_MATERIAL
    mat = bpy.data.materials.new("ART01D vertex palette")
    mat.use_nodes = True
    mat.use_backface_culling = False
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .93
    color = nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Color"
    mat.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
    SHARED_MATERIAL = mat
    return mat


def export(model, name):
    model.name = name
    obj = model.finish(material())
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), export_format="GLB",
                              use_selection=True, export_all_vertex_colors=True)
    obj.hide_set(True)
    obj.select_set(False)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Extra palette entries used by props and roofs.
    import make_recovery_models as shared
    shared.PALETTES.update({
        "woven_light": [(0.26, 0.212, 0.132), (0.32, 0.262, 0.168)],
    })
    builders = {
        "jhupro": build_jhupro, "kuti": build_kuti, "chhapro": build_chhapro,
        "goth": build_goth, "granary": build_granary,
    }
    for name, builder in builders.items():
        for stage in ("foundation", "frame", "walls", "complete"):
            rng = random.Random(4127 + sum(ord(c) for c in name) * 7 + len(stage))
            export(builder(stage, rng, 0) if stage != "complete" else builder(stage, rng, 1),
                   "%s_%s" % (name, stage))
    build_props()
    bpy.context.preferences.filepaths.save_version = 0
    master = OUT.parent.parent / "assets" / "source" / "art01d"
    master.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(master / "nepal_buildings.blend"), compress=True)


if __name__ == "__main__":
    main()
