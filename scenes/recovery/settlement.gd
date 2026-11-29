extends "res://scenes/lab/visual_lab.gd"

const WATER_MESH := preload("res://addons/waterways/water_helper_methods.gd")
const WATER_SHADER := preload("res://addons/waterways/shaders/river.gdshader")
const WATER_NORMAL := "res://addons/waterways/textures/water1_normal_bump.png"
const WATER_FOAM := "res://addons/waterways/textures/foam_noise.png"
const DISPLAY_SIZES := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]
const SURFACES := ["meadow", "dry_grass", "bare_soil", "forest_floor", "field_soil",
	"worn_path", "sediment", "gravel"]
const WATER_LEVEL := -0.48
const BUILDINGS := [
	["kuti", -18.0, -5.0, 25.0], ["jhupro", -22.0, 1.0, 43.0],
	["chhapro", -14.0, 3.5, -14.0], ["granary", -17.0, 7.5, 27.0],
	["workshop", -7.3, -1.8, 14.0], ["jhupro", -6.6, -9.3, -12.0],
	["kuti", -12.3, -11.8, 12.0], ["goth", -22.5, 10.7, 96.0],
	["granary", -8.8, 6.3, -18.0], ["goth", 20.5, 7.0, -33.0],
	["jhupro", 17.7, -3.9, -18.0], ["chhapro", 24.7, -2.0, -54.0],
	["workshop", -28.9, -1.4, 22.0], ["kuti", -30.0, 5.7, 44.0],
	["granary", -20.0, -10.0, -15.0], ["jhupro", -11.6, 11.6, -22.0],
]
const GROVES := [Vector3(-39, -22, 11), Vector3(-19, -29, 11), Vector3(27, -18, 13),
	Vector3(35, 9, 10), Vector3(-36, 23, 14), Vector3(18, 32, 13), Vector3(-1, 34, 11),
	Vector3(1, -25, 6), Vector3(43, -39, 15), Vector3(-43, 3, 7)]

var paths: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-41, 10),Vector2(-31, 8),Vector2(-23, 5),Vector2(-17, 2),
		Vector2(-8, 1.4),Vector2(1, 1.0),Vector2(13, 1.0),Vector2(20, 0.4),Vector2(28, 2.0),Vector2(37, 9)]),
	PackedVector2Array([Vector2(-17, 2),Vector2(-16, -2),Vector2(-14, -7),Vector2(-11,-13),Vector2(-6,-17)]),
	PackedVector2Array([Vector2(-23,5),Vector2(-22,9),Vector2(-18,13),Vector2(-10,16),Vector2(-2,19)]),
	PackedVector2Array([Vector2(-27,7),Vector2(-27,2),Vector2(-26,-5),Vector2(-23,-13),Vector2(-26,-20)]),
	PackedVector2Array([Vector2(21,.2),Vector2(20,4),Vector2(19,10),Vector2(23,15)]),
	PackedVector2Array([Vector2(-7,1.4),Vector2(-5,4.8),Vector2(-4,9),Vector2(-8,14),Vector2(-10,16)]),
]
var fields: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-33,-17),Vector2(-29,-20),Vector2(-19,-18),Vector2(-17,-13),
		Vector2(-23,-11),Vector2(-33,-12)]),
	PackedVector2Array([Vector2(-18,14),Vector2(-9,13),Vector2(-4,17),Vector2(-4,23),
		Vector2(-12,25),Vector2(-18,22),Vector2(-21,18)]),
	PackedVector2Array([Vector2(21,-8),Vector2(22,-14),Vector2(27,-16),Vector2(34,-13),
		Vector2(32,-6),Vector2(26,-5)]),
]
var lots: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-29,10),Vector2(-25,8),Vector2(-19,10),Vector2(-18,14),
		Vector2(-24,16),Vector2(-29,14)]),
	PackedVector2Array([Vector2(15.5,4.9),Vector2(19,3.8),Vector2(25.6,5.3),Vector2(27.1,10.3),
		Vector2(22.6,13.5),Vector2(16.5,12.5)]),
]
var crop_stages := [2, 1, 3]
var crop_root := Node3D.new()
var crop_rng := RandomNumberGenerator.new()
var foliage: Dictionary = {}
var recovery_models: Dictionary = {}
var macro := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var stage_button: OptionButton


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	capture = args.has("--capture-recovery")
	benchmark = args.has("--benchmark-recovery")
	benchmark_vsync = args.has("--vsync")
	rng.seed = 14791
	macro.seed = 14791
	macro.frequency = 0.056
	detail_noise.seed = 902
	detail_noise.frequency = 0.24
	_setup_view()
	target = CENTER + Vector3(-4.0, 0.0, 0.0)
	world_view.size = DISPLAY_SIZES[0]
	_fit_view()
	_rebuild_ground()
	world.add_child(crop_root)
	_waterways()
	_place_village()
	_plant_fields()
	_distribute_vegetation()
	_commit_vegetation()
	_update_camera()
	print("Recovery seed 14791 | %d buildings | 3 fields | 2 enclosures | %d vegetation batches." %
		[BUILDINGS.size(), foliage.size()])
	if DisplayServer.get_name() == "headless":
		return
	_setup_recovery_controls()
	ready_to_view = true
	if capture or benchmark:
		toolbar.hide()
		if benchmark:
			await _measure("recovery-3d", target)
		else:
			await _capture_recovery()
		get_tree().quit()


func _river_x(z: float) -> float:
	return 8.2 + sin(z * 0.114) * 2.65 + sin(z * 0.043) * 3.65 + sin(z * 0.31) * 0.39


func _river_span(z: float) -> float:
	return 2.35 + 0.45 * sin(z * 0.14 + 1.1) + 0.30 * cos(z * 0.31) + detail_noise.get_noise_1d(z) * 0.42


func _bank_distance(point: Vector2) -> float:
	return absf(point.x - _river_x(point.y)) - _river_span(point.y)


func _height(x: float, z: float) -> float:
	var local := Vector2(x, z)
	var norm := smoothstep(0.0, 54.0, local.length())
	var rolling := (sin(x * 0.091 + z * .03) * .45 + cos(z * .083) * .59 		+ sin((x-z)*.15)*.22) * lerpf(0.34, 2.05, norm)
	var bank := _bank_distance(local)
	var shelf := lerpf(_bed_elevation(z, x), WATER_LEVEL - 0.13, smoothstep(-1.75, -0.28, bank))
	var shoulder := smoothstep(-0.28, 1.63, bank)
	return lerpf(shelf, rolling + 0.32, shoulder)


func _bed_elevation(z: float, x: float) -> float:
	var bed := -1.36 + 0.24 * sin(z * .24) + 0.22 * detail_noise.get_noise_2d(x,z)
	return bed


func _distance_to_path(point: Vector2) -> float:
	var min_distance := 1000.0
	for path in paths:
		for i in path.size() - 1:
			min_distance = minf(min_distance, point.distance_to(
				Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])))
	return min_distance


func _is_field(point: Vector2) -> bool:
	for field in fields:
		if Geometry2D.is_point_in_polygon(point, field):
			return true
	return false


func _is_lot(point: Vector2) -> bool:
	for lot in lots:
		if Geometry2D.is_point_in_polygon(point, lot):
			return true
	return false


func _building_clearance(point: Vector2) -> float:
	var clearance := 1000.0
	for building in BUILDINGS:
		clearance = minf(clearance, point.distance_to(Vector2(building[1], building[2])))
	return clearance


func _forest_value(point: Vector2) -> float:
	var abundance := 0.0
	for grove in GROVES:
		var center := Vector2(grove.x, grove.y)
		abundance = maxf(abundance, 1.0 - point.distance_to(center) / grove.z)
	return abundance + macro.get_noise_2d(point.x, point.y) * 0.43


func _rebuild_ground() -> void:
	terrain = Terrain3D.new()
	terrain.name = "RecoveryTerrain"
	terrain.region_size = 256
	world.add_child(terrain)
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader = false
	terrain.assets = Terrain3DAssets.new()
	for id in SURFACES.size():
		var label: String = SURFACES[id]
		var ground_asset := Terrain3DTextureAsset.new()
		ground_asset.name = label.capitalize()
		ground_asset.uv_scale = 0.28
		ground_asset.detiling_rotation = 0.18
		ground_asset.albedo_texture = _terrain_texture(label, false)
		ground_asset.normal_texture = _terrain_texture(label, true)
		terrain.assets.set_texture(id, ground_asset)
	var heights := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	var tint := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	var map_bytes := PackedByteArray()
	map_bytes.resize(256 * 256 * 4)
	for z in 256:
		for x in 256:
			var point := Vector2(x - 128, z - 128)
			var nois := detail_noise.get_noise_2d(point.x, point.y)
			var cloud := macro.get_noise_2d(point.x, point.y)
			var bank := _bank_distance(point)
			var base := 0
			var overlay := 1
			var blend := int(remap(clampf(cloud + nois*.3, -.32, .42), -.32, .42, 0, 232))
			if point.length_squared() < 6200.0:
				var path_distance := _distance_to_path(point)
				var building_distance := _building_clearance(point)
				if _is_field(point):
					base = 4
					overlay = 2
					blend = int(remap(nois, -1, 1, 0, 115))
				elif bank < 1.19 + nois*.39:
					base = 6
					overlay = 7
					blend = int(remap(nois, -1, 1, 28, 189))
				elif path_distance < 1.62 + nois*.48:
					overlay = 5
					blend = int((1.0-smoothstep(.55, 1.52, path_distance-nois*.29))*255.0)
				elif building_distance < 3.35 + nois*.62 or _is_lot(point):
					overlay = 2
					blend = int((1.0-smoothstep(1.0, 3.45, building_distance-nois*.55))*255.0)
					blend = maxi(blend, 88 if _is_lot(point) else 0)
				else:
					var forest := _forest_value(point)
					if forest > .22:
						overlay = 3
						blend = int(smoothstep(.22, .78, forest) * 227)
			var bits := (base << 27) | (overlay << 22) | (blend << 14)
			map_bytes.encode_u32((z*256+x)*4, bits)
			heights.set_pixel(x,z,Color(_height(point.x,point.y),0,0))
			var shade := .942 + cloud*.12 + nois*.066
			tint.set_pixel(x,z,Color(shade,shade,shade,.7))
	var controls := Image.create_from_data(256,256,false,Image.FORMAT_RF,map_bytes)
	terrain.data.import_images([heights,controls,tint], Vector3.ZERO,0.0,1.0)


func _terrain_texture(label: String, normal: bool) -> Texture2D:
	var suffix := "normal" if normal else "albedo"
	var path := "res://assets/recovery/materials/%s_%s.png" % [label,suffix]
	var image := (load(path) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data()
	if normal:
		for i in range(3, pixels.size(), 4):
			pixels[i] = 231
	else:
		var height_path := "res://assets/recovery/materials/%s_heightmap.png" % label
		var relief := (load(height_path) as Texture2D).get_image()
		if relief.is_compressed():
			relief.decompress()
		relief.clear_mipmaps()
		relief.convert(Image.FORMAT_L8)
		var heights := relief.get_data()
		for i in image.get_width() * image.get_height():
			pixels[i * 4 + 3] = heights[i]
	var packed := Image.create_from_data(image.get_width(), image.get_height(), false,
		Image.FORMAT_RGBA8, pixels)
	packed.generate_mipmaps()
	return ImageTexture.create_from_image(packed)


func _river_extent() -> int:
	return 69


func _waterways() -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.18
	var extent := _river_extent()
	for z in range(-extent, extent + 1, 2):
		curve.add_point(CENTER + Vector3(_river_x(z), WATER_LEVEL, z))
	var widths: Array[float] = []
	var steps := extent * 2 + 5
	for step in steps+1:
		var position := curve.sample_baked(curve.get_baked_length() * float(step)/steps)
		widths.append(_river_span(position.z-CENTER.z) + .78)
	var river := MeshInstance3D.new()
	river.name = "WaterwaysStream"
	river.mesh = WATER_MESH.generate_river_mesh(curve,steps,1,4,0.5,widths)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	river.material_override = _water_material()
	world.add_child(river)


func _water_material() -> ShaderMaterial:
	var water := ShaderMaterial.new()
	water.shader = WATER_SHADER
	water.set_shader_parameter("normal_bump_texture", load(WATER_NORMAL))
	water.set_shader_parameter("i_texture_foam_noise", load(WATER_FOAM))
	water.set_shader_parameter("albedo_color",Projection(Vector4(.55,.65,.61,0),
		Vector4(.35,.51,.55,0),Vector4.ZERO,Vector4.ZERO))
	water.set_shader_parameter("albedo_depth",0.99)
	water.set_shader_parameter("albedo_depth_curve",0.78)
	water.set_shader_parameter("transparency_clarity",1.65)
	water.set_shader_parameter("transparency_depth_curve",0.68)
	water.set_shader_parameter("transparency_refraction",.052)
	water.set_shader_parameter("edge_fade",.21)
	water.set_shader_parameter("roughness",.26)
	water.set_shader_parameter("normal_scale",.78)
	water.set_shader_parameter("flow_speed",.40)
	water.set_shader_parameter("flow_base",.78)
	water.set_shader_parameter("uv_scale",Vector3(3.6,.54,1.0))
	return water


func _model_scene(id: String) -> PackedScene:
	if not recovery_models.has(id):
		recovery_models[id] = load("res://assets/recovery/%s.glb" % id)
	return recovery_models[id] as PackedScene


func _model(id: String, point: Vector2, yaw: float, size: float = 1.0) -> void:
	var node := _model_scene(id).instantiate() as Node3D
	mesh_assets.add_child(node)
	node.position = _ground(point, -.075)
	node.rotation.y = deg_to_rad(yaw)
	node.scale = Vector3.ONE * size


func _place_village() -> void:
	for building in BUILDINGS:
		var point := Vector2(building[1],building[2])
		_model(building[0],point,building[3],rng.randf_range(.89,1.08))
	for i in lots.size():
		_fence(lots[i], 1)
	for i in fields.size():
		_fence(fields[i], i + 1, i != 1)
	for i in 8:
		var point := Vector2(-25.3 + rng.randf_range(-2.5,2.5),12.2+rng.randf_range(-1.8,2.6))
		if i > 3:
			point = Vector2(20.2+rng.randf_range(-3.4,3.4),9.8+rng.randf_range(-.95,2.1))
		_model("cattle",point,rng.randf_range(-180,180),rng.randf_range(.74,1.0))
	for i in 12:
		var route := paths[i%paths.size()]
		var point := route[i%route.size()] + Vector2(rng.randf_range(-1.1,1.1),rng.randf_range(-1.0,1.4))
		var villager := (load("res://assets/generated/worker%d.glb" % (i % 5)) as PackedScene).instantiate() as Node3D
		mesh_assets.add_child(villager)
		villager.position = _ground(point)
		villager.rotation.y = rng.randf_range(-PI,PI)
	_bridge()
	for i in 22:
		var building: Array = BUILDINGS[i%BUILDINGS.size()]
		var step := Vector2(building[1]-2.5 + (i%3)*.49,building[2]+1.75)
		var prop: String = ["wood_stack", "basket", "pottery"][i%3]
		_model(prop, step, i * 19.0, 1.0)


func _bridge() -> void:
	var x0 := _river_x(1.0) - 4.27
	var x1 := _river_x(1.0) + 4.40
	for i in 25:
		var ratio := float(i)/24.
		var x := lerpf(x0,x1,ratio)
		var grade := sin(ratio * PI) * .46
		_box(CENTER+Vector3(x,.40+grade,1.0),Vector3(.34,.14,2.1),
			["#89704c","#725739","#987950"][i%3])
		if i%4 == 0:
			for side: float in [-.94,.94]:
				_box(CENTER+Vector3(x,.72+grade,1.+side),Vector3(.13,.78,.14),"#62472f")
				if i < 24:
					var next_grade := sin((i+4)*PI/24.)*.46
					var start := CENTER+Vector3(x,1.02+grade,1.+side)
					var end := CENTER+Vector3(x+(x1-x0)/6.,1.02+next_grade,1.+side)
					_rail(start,end,.11,"#745637")
	for x: float in [x0+.22,x1-.22]:
		for i in 6:
			var z := -.07+(i+.5)*.37
			_box(_ground(Vector2(x,z),.13),Vector3(.71,.61,.42),"#686353",i*.13)


func _rail(start: Vector3, end: Vector3, width: float, color: String) -> void:
	var item := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(width,width,start.distance_to(end)+.06)
	item.mesh = shape
	item.material_override = _paint(color)
	world.add_child(item)
	item.position = (start+end)*.5
	item.look_at(end)


func _fence(shape: PackedVector2Array, gate: int, complete := true) -> void:
	for side in shape.size():
		if not complete and side % 2 != 0:
			continue
		var start := shape[side]
		var end := shape[(side+1)%shape.size()]
		var count := maxi(1, roundi(start.distance_to(end)/1.26))
		for i in count:
			var a := start.lerp(end,float(i)/count)
			var b := start.lerp(end,float(i+1)/count)
			_box(_ground(a,.31),Vector3(.115,.70,.112),"#654a33",.14*(i%3))
			if side == gate and i == count/2:
				continue
			for height: float in [.24,.49]:
				_rail(_ground(a,height),_ground(b,height),.076,["#76583b","#856345"][i%2])


func _plant_fields() -> void:
	for field_index in fields.size():
		crop_rng.seed = 8109 + field_index
		var shape := fields[field_index]
		var bounds := Rect2(shape[0],Vector2.ZERO)
		for point in shape:
			bounds = bounds.expand(point)
		var stage: int = crop_stages[field_index]
		if stage == 0:
			continue
		var transforms: Array[Transform3D] = []
		var direction := .13 if field_index == 0 else -.14 if field_index == 1 else .27
		var z := bounds.position.y
		while z < bounds.end.y:
			var x := bounds.position.x
			while x < bounds.end.x:
				var pos := Vector2(x,z+(x-bounds.position.x)*direction) + Vector2(crop_rng.randf_range(-.16,.16),crop_rng.randf_range(-.14,.14))
				if Geometry2D.is_point_in_polygon(pos,shape) and crop_rng.randf() > .14:
					var scale := crop_rng.randf_range(.57,1.17)
					transforms.append(Transform3D(Basis(Vector3.UP,crop_rng.randf()*TAU).scaled(Vector3.ONE*scale),_ground(pos)))
				x += .53
			z += .83
		_batch_crop(["","seedling","millet","stubble"][stage], transforms)


func _batch_crop(id: String, transforms: Array[Transform3D]) -> void:
	var source := _model_scene(id).instantiate()
	var mesh := source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh.mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i,transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	crop_root.add_child(instance)
	source.free()


func _queue_foliage(id: String, point: Vector2, scale: float, height_offset := 0.0) -> void:
	if not foliage.has(id):
		var transforms: Array[Transform3D] = []
		foliage[id] = transforms
	var placed: Array[Transform3D] = foliage[id]
	var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale)
	placed.append(Transform3D(basis,_ground(point,height_offset)))


func _distribute_vegetation() -> void:
	var seen: Array[Vector2] = []
	for z in range(-57,58,2):
		for x in range(-62,63,2):
			var point := Vector2(x+rng.randf_range(-.92,.92),z+rng.randf_range(-.92,.92))
			if _is_field(point) or _is_lot(point) or _building_clearance(point)<3.5 or _distance_to_path(point)<1.8:
				continue
			var bank := _bank_distance(point)
			if bank < -.55:
				if rng.randf() < .24 and bank > -1.45:
					_queue_foliage("bank_stone",point,rng.randf_range(.58,1.4),.06)
				continue
			var dx := _height(point.x+.5,point.y)-_height(point.x-.5,point.y)
			var dz := _height(point.x,point.y+.5)-_height(point.x,point.y-.5)
			var slope := Vector2(dx,dz).length()
			if bank < 1.7:
				if rng.randf()<.78:
					_queue_foliage("bank_stone" if rng.randf()<.49 else "reeds",point,rng.randf_range(.5,1.42))
				continue
			var forest := _forest_value(point)
			var tree_chance := smoothstep(.06,.73,forest)*.66 + .027
			if slope<.45 and rng.randf()<tree_chance:
				var clear := true
				for prior in seen:
					if prior.distance_squared_to(point)<5.6:
						clear = false
						break
				if clear:
					seen.append(point)
					var variant := rng.randi_range(0,4) if rng.randf()<.79 else rng.randi_range(5,7)
					_queue_foliage("tree%d" % variant,point,rng.randf_range(.78,1.13),-.05)
					continue
			if rng.randf()<.15 + forest*.29:
				var kind := "bush%d" % rng.randi_range(0,3) if rng.randf()<.40 else "fern" if forest>.30 else "tuft"
				_queue_foliage(kind,point,rng.randf_range(.64,1.25))
	for point in [Vector2(-15,5.5),Vector2(-24,-5),Vector2(-8,-6),Vector2(-4,4),Vector2(15,-4),Vector2(-12,9)]:
		_queue_foliage("tree6",point,.94)
	for side: float in [-1.0,1.0]:
		for step in range(-24,25):
			var z := step * 2.15 + rng.randf_range(-.52,.52)
			if absf(z-1.0) < 2.8:
				continue
			var x := _river_x(z) + side * (_river_span(z) + rng.randf_range(-.31,1.22))
			var on_bank := Vector2(x,z)
			match rng.randi_range(0,3):
				0:
					_queue_foliage("reeds",on_bank,rng.randf_range(.71,1.23))
				1, 2:
					_queue_foliage("bank_stone",on_bank,rng.randf_range(.57,1.45),.035)
				_:
					_queue_foliage("bush2",on_bank+Vector2(side*.62,0),rng.randf_range(.64,.95))


func _configure_foliage_asset(_asset: Terrain3DMeshAsset) -> void:
	pass


func _commit_vegetation() -> void:
	var id := 0
	for type in foliage:
		var asset := Terrain3DMeshAsset.new()
		var label: String = type
		asset.name = label
		asset.scene_file = _model_scene(label)
		_configure_foliage_asset(asset)
		terrain.assets.set_mesh_asset(id,asset)
		var transforms: Array[Transform3D] = foliage[type]
		if label.begins_with("tree"):
			var near: Array[Transform3D] = []
			var far: Array[Transform3D] = []
			for placed in transforms:
				if placed.origin.distance_squared_to(CENTER) > 44.0*44.0:
					far.append(placed)
				else:
					near.append(placed)
			terrain.instancer.add_transforms(id,near)
			id += 1
			var lod := Terrain3DMeshAsset.new()
			lod.name = label + " distant"
			lod.scene_file = _model_scene(label+"_lod")
			_configure_foliage_asset(lod)
			terrain.assets.set_mesh_asset(id,lod)
			terrain.instancer.add_transforms(id,far)
		else:
			terrain.instancer.add_transforms(id,transforms)
		id += 1


func _setup_recovery_controls() -> void:
	var resolution := OptionButton.new()
	for size in DISPLAY_SIZES:
		resolution.add_item("%d × %d" % [size.x,size.y])
	resolution.item_selected.connect(func(index: int) -> void:
		world_view.size = DISPLAY_SIZES[index]
		_fit_view()
		_update_camera())
	toolbar.add_child(resolution)
	stage_button = OptionButton.new()
	stage_button.add_item("Field 2 · Prepared soil")
	stage_button.add_item("Field 2 · Seedlings")
	stage_button.add_item("Field 2 · Mature")
	stage_button.add_item("Field 2 · Harvested")
	stage_button.select(crop_stages[1])
	stage_button.item_selected.connect(_set_field_stage)
	toolbar.add_child(stage_button)
	var help := Label.new()
	help.text = "WASD to pan · Scroll to zoom"
	toolbar.add_child(help)


func _set_field_stage(index: int) -> void:
	crop_stages[1] = index
	for crop in crop_root.get_children():
		crop_root.remove_child(crop)
		crop.queue_free()
	_plant_fields()


func _capture_recovery() -> void:
	var folder := "res://docs/evidence/recovery"
	var base := target
	for size in DISPLAY_SIZES:
		world_view.size = size
		_update_camera()
		await _save_frame("%s/settlement-%dp.png" % [folder,size.y])
	world_view.size = DISPLAY_SIZES[1]
	for i in ZOOM.size():
		zoom_index = i
		target = base
		_update_camera()
		await _save_frame("%s/zoom-%dm.png" % [folder,int(ZOOM[i])])
	zoom_index = 0
	for sample in [["architecture",Vector2(-15,-3)],["vegetation",Vector2(29,-17)],
		["river",Vector2(9,2)],["fields",Vector2(-22,10)]]:
		var point: Vector2 = sample[1]
		target = CENTER + Vector3(point.x,0.0,point.y)
		_update_camera()
		await _save_frame("%s/%s.png" % [folder,sample[0]])
	world_view.size = DISPLAY_SIZES[0]
	zoom_index = 1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.local/recovery-pan"))
	target = base
	_update_camera()
	var last_origin := camera.position
	var largest_pixel_error := 0.0
	var metres_per_pixel: float = ZOOM[zoom_index] / world_view.size.y
	var along_ground := Vector3(camera_basis.z.x, 0.0, camera_basis.z.z).normalized()
	for frame in 64:
		target = base + camera_basis.x * (frame-30) * .12 + along_ground * sin(frame * .07) * 2.8
		_update_camera()
		var motion := camera_basis.inverse() * (camera.position - last_origin)
		var in_pixels := Vector2(motion.x, motion.y) / metres_per_pixel
		var error := (in_pixels - in_pixels.round()).abs()
		largest_pixel_error = maxf(largest_pixel_error, maxf(error.x, error.y))
		last_origin = camera.position
		await _save_frame("res://.local/recovery-pan/frame-%03d.png" % frame)
	print("64-frame camera pan | max camera-plane pixel-grid error %.6f px" % largest_pixel_error)
	world_view.size = DISPLAY_SIZES[1]
	await _capture_samples(folder)
	target = _ground(Vector2(-13, 19), 0.30)
	_update_camera()
	for stage in 4:
		_set_field_stage(stage)
		await _save_frame("%s/field-stage-%d.png" % [folder,stage])


func _display_label(text: String, position_3d: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = position_3d
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 32
	label.outline_size = 8
	label.pixel_size = 0.018
	label.modulate = Color("#fff1c8")
	world.add_child(label)


func _capture_samples(folder: String) -> void:
	zoom_index = 0
	var lineup := Vector2(60, 63)
	var names := ["jhupro", "kuti", "chhapro", "goth", "granary", "workshop"]
	for i in names.size():
		var point := lineup + Vector2((i % 3 - 1) * 7.5, (i / 3 - 0.5) * 8.0)
		_model(names[i], point, -22.0)
		_display_label(names[i].capitalize(), _ground(point + Vector2(0, 2.7), 0.48))
	target = _ground(lineup, 1.2)
	_update_camera()
	await _save_frame(folder + "/asset-showcase.png")

	var swatches := Vector2(79, 91)
	for i in SURFACES.size():
		var point := swatches + Vector2((i % 4 - 1.5) * 5.5, (i / 4 - 0.5) * 7.0)
		var tile := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(4.7, 5.0)
		tile.mesh = mesh
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sample := StandardMaterial3D.new()
		sample.albedo_texture = terrain.assets.get_texture(i).albedo_texture
		sample.normal_enabled = true
		sample.normal_texture = terrain.assets.get_texture(i).normal_texture
		sample.roughness = 0.93
		tile.material_override = sample
		tile.position = _ground(point, 1.2)
		world.add_child(tile)
		_display_label(SURFACES[i].capitalize(), tile.position + Vector3(0, .3, 2.6))
	target = _ground(swatches, 1.0)
	_update_camera()
	await _save_frame(folder + "/material-showcase.png")
