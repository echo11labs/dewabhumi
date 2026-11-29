class_name ValleyPlantMesh
extends RefCounted

# Crop silhouettes by species and authoritative visual stage. Heights are presentation only;
# yields, seed costs and growth durations stay in the simulation definitions.
const CROP_HEIGHT := {
	"millet": {"seedling": .26, "growing": .74, "mature_green": 1.20, "mature_gold": 1.28, "harvested": .18},
	"rice": {"seedling": .22, "growing": .64, "mature_green": 1.04, "mature_gold": 1.10, "harvested": .16},
	"barley": {"seedling": .19, "growing": .56, "mature_green": .94, "mature_gold": 1.00, "harvested": .14},
}

const STAGE_SHADE := {
	"seedling": 1.16, "growing": 1.06, "mature_green": .98, "mature_gold": .94, "harvested": .88,
}


static func build(kind: String, stage: String, variant: int = 0) -> ArrayMesh:
	if CROP_HEIGHT.has(kind):
		return _crop(kind, stage)
	return _ground_cover(kind, variant)


static func _material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .94
	return material


static func _crop(kind: String, stage: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height: float = CROP_HEIGHT[kind][stage]
	var shade: float = STAGE_SHADE.get(stage, 1.0)
	var gold := stage == "mature_gold"
	var leaf := (Color("#66702e") if gold else Color("#41652b")) * shade
	var head := (Color("#a8813a") if gold else Color("#6d7c3c")) * shade
	var stems := 14 if kind != "barley" else 12
	var lean := .13 if kind == "rice" else .055
	for i in stems:
		var yaw := TAU * float(i) / stems + (0.31 if i % 2 == 0 else 0.0)
		var direction := Vector3(cos(yaw), 0, sin(yaw))
		var across := Vector3(-direction.z, 0, direction.x)
		var base := direction * (.05 + .016 * i)
		var high := height * (.80 + .048 * i)
		var tip := base + Vector3.UP * high + direction * lean
		_triangle(tool, base - across * .032, base + across * .032, tip, leaf.darkened(.08))
		if stage == "harvested":
			continue
		for blade in 2:
			var joint := base.lerp(tip, .36 + blade * .28)
			_quad(tool, joint - across * .018, joint + across * .018,
				joint + direction * .26 + Vector3.UP * .20, joint + direction * .26 + Vector3.UP * .14,
				leaf.lightened(.07 + blade * .04))
		if stage in ["mature_green", "mature_gold"]:
			var bottom := tip - Vector3.UP * .18
			var width := .045 if kind == "millet" else .030
			var top := tip + Vector3.UP * (.10 if kind == "millet" else .09)
			_triangle(tool, bottom, tip + across * width, tip + Vector3.UP * .10, head)
			_triangle(tool, bottom, tip - across * width, top, head.darkened(.12))
			if kind == "barley":
				for awn in [-1, 0, 1]:
					_triangle(tool, top, top + across * (aer(awn) * .012), top + Vector3.UP * .21, head.lightened(.16))
	tool.generate_normals()
	tool.set_material(_material())
	return tool.commit()


static func aer(side: int) -> float:
	return float(side)


static func _ground_cover(kind: String, variant: int = 0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass_tone: Color = [Color("#65813a"), Color("#73904a"), Color("#57722f")][variant%3]
	# Measured riverbank pixels read brighter than authored under the current sun fill;
	# the palette is toned down here rather than changing scene lighting for one plant type.
	var reed_tone: Color = [Color("#67713f"), Color("#727b46"), Color("#5d6637")][variant%3]
	var fern_tone: Color = [Color("#43603a"), Color("#4b6a3f"), Color("#3c5833")][variant%3]
	match kind:
		"reed":
			for i in 9:
				var yaw := TAU * float(i) / 9.0 + .2
				var direction := Vector3(cos(yaw), 0, sin(yaw))
				var across := Vector3(-direction.z, 0, direction.x)
				var base := direction * (.04 + .012 * i)
				var tall := 1.02 + .09 * (i % 3)
				var tip := base + Vector3.UP * tall + direction * .12
				var mid := base.lerp(tip, .55)
				var green: Color = reed_tone.lightened(.015 * (i % 3))
				_quad(tool, base - across * .026, base + across * .026, mid + across * .014, mid - across * .014, green)
				_quad(tool, mid - across * .014, mid + across * .014, tip + across * .006, tip - across * .006, green.darkened(.04))
				if i < 3:
					_triangle(tool, tip - across * .03, tip + across * .03, tip + Vector3.UP * .17, Color("#8a7c52"))
		"fern":
			for frond in 7:
				var yaw := TAU * float(frond) / 7.0 + .4
				var direction := Vector3(cos(yaw), 0, sin(yaw))
				var across := Vector3(-direction.z, 0, direction.x)
				var root := direction * .07
				var tip := root + direction * .52 + Vector3.UP * .40
				var green: Color = fern_tone.lightened(.04 * (frond % 3))
				_quad(tool, root - across * .012, root + across * .012, tip + across * .006, tip - across * .006, green.darkened(.1))
				for leaflet in 4:
					var along := .22 + leaflet * .19
					var at := root.lerp(tip, along)
					var width := .17 - leaflet * .028
					var rise := Vector3.UP * (.10 - leaflet * .015)
					_quad(tool, at, at + direction * width * .55 + across * width + rise,
						at + direction * width + across * width * .6 + rise, at + direction * width * .45,
						green.lightened(.05))
					_quad(tool, at, at + direction * width * .55 - across * width + rise,
						at + direction * width - across * width * .6 + rise, at + direction * width * .45,
						green.darkened(.05))
		_:
			for fan in 3:
				var fan_yaw := TAU * float(fan) / 3.0
				for blade in 6:
					var yaw := fan_yaw + (float(blade) - 2.5) * .21
					var direction := Vector3(cos(yaw), 0, sin(yaw))
					var across := Vector3(-direction.z, 0, direction.x)
					var base := direction * (.035 + .028 * (blade % 3)) + Vector3(0, 0, .005 * fan)
					var tall := .46 + .07 * ((blade + fan) % 3)
					var tip := base + direction * .21 + Vector3.UP * tall
					var mid := base.lerp(tip, .52)
					var green: Color = grass_tone.lightened(.05 * ((blade + fan) % 3))
					_quad(tool, base - across * .022, base + across * .022, mid + across * .014, mid - across * .014, green)
					_quad(tool, mid - across * .014, mid + across * .014, tip + across * .004, tip - across * .004, green.lightened(.08))
	tool.generate_normals()
	tool.set_material(_material())
	return tool.commit()


static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	# Authored as sRGB hex; Godot consumes vertex colours as linear, so convert once here.
	var linear := color.srgb_to_linear()
	for point: Vector3 in [a, b, c]:
		tool.set_color(linear)
		tool.add_vertex(point)


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var linear := color.srgb_to_linear()
	for point: Vector3 in [a, b, c, a, c, d]:
		tool.set_color(linear)
		tool.add_vertex(point)
