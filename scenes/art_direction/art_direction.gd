extends "res://scenes/recovery/settlement.gd"

const EVIDENCE := "res://docs/evidence/P01.2"
const STYLES := ["fresh", "aged", "dark"]
# Curated yards use local X/Z metres: centre, half extent, house, outbuilding and weathering.
const HOLDINGS := [
	[Vector2(-42,-2),Vector2(4.5,4),"jhupro","granary",1],
	[Vector2(-31,-3),Vector2(4.7,4.4),"kuti","chhapro",2],
	[Vector2(-20,-3),Vector2(4.7,4.4),"kuti","granary",0],
	[Vector2(-9,-4.5),Vector2(4.3,4.8),"jhupro","chhapro",1],
	[Vector2(-40,9),Vector2(4.8,4.2),"kuti","chhapro",0],
	[Vector2(-28,9),Vector2(4.7,4.4),"jhupro","granary",2],
	[Vector2(-17,9),Vector2(4.6,4.3),"kuti","chhapro",1],
	[Vector2(-6,9),Vector2(4.3,4.7),"jhupro","granary",2],
	[Vector2(20,-3),Vector2(4.5,4.1),"kuti","granary",1],
	[Vector2(31,-2),Vector2(4.5,4.0),"jhupro","chhapro",0],
]
const WORK_SITES := [
	["workshop_dark",Vector2(17.3,5.0),-20.0],
	["granary_aged",Vector2(23.1,4.7),8.0],
	["goth_aged",Vector2(32.5,9.1),-7.0],
	["goth_dark",Vector2(-8.2,17.6),20.0],
]
const WOODLANDS := [
	Vector3(-48,-36,19),Vector3(-31,-43,19),Vector3(-13,-48,15),
	Vector3(24,-36,16),Vector3(41,-33,17),Vector3(54,-24,16),
	Vector3(58,3,15),Vector3(48,34,17),Vector3(29,38,17),Vector3(11,44,17),
	Vector3(-45,36,17),Vector3(-55,18,16),Vector3(-9,37,12),
]
const FIELD_CROPS := ["green_crop","gold_crop","green_crop","seedling","stubble",""]
const GROUND_COLORS := [
	Color("#ebf5fa"),Color("#d4e1d3"),Color("#e4e6e3"),Color("#dcece3"),
	Color("#e3e6e5"),Color("#dce2e5"),Color("#dee9e6"),Color("#ebf1ef"),
]

var yards: Array[PackedVector2Array] = []
var pastures: Array[PackedVector2Array] = []
var fence_sections: Array[Transform3D] = []
var fence_mesh: MultiMeshInstance3D
var building_points: Array[Vector2] = []
var lighting_preset := 2
var controller: OptionButton
var garden_count := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	capture = args.has("--capture-art")
	benchmark = args.has("--benchmark-art")
	benchmark_vsync = args.has("--vsync")
	rng.seed = 14791
	macro.seed = 14791
	macro.frequency = 0.048
	detail_noise.seed = 902
	detail_noise.frequency = 0.24
	_plan_land()
	_setup_view()
	target = CENTER + Vector3(-4.0, 0.0, 0.0)
	world_view.size = DISPLAY_SIZES[0]
	_fit_view()
	_rebuild_ground()
	_paint_land_use()
	_grade_ground(true)
	_set_daylight(lighting_preset)
	world.add_child(crop_root)
	_waterways()
	_place_village()
	_plant_fields()
	_distribute_vegetation()
	_commit_vegetation()
	_update_camera()
	print("P01.2 seed 14791 | %d structures | %d household yards | %d gardens | %d fields | %d pastures | %d plant batches" %
		[building_points.size(), yards.size(), garden_count, fields.size(),pastures.size(),foliage.size()])
	if DisplayServer.get_name() == "headless":
		return
	_setup_art_controls()
	ready_to_view = true
	if capture or benchmark:
		toolbar.hide()
		if benchmark:
			await _measure("art-direction-3d", target)
		else:
			await _capture_art()
		get_tree().quit()


func _bounds(centre: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		centre + Vector2(-half.x,-half.y),centre + Vector2(half.x,-half.y+.38),
		centre + Vector2(half.x-.36,half.y),centre + Vector2(-half.x,half.y-.34)])


func _plan_land() -> void:
	paths = [
		PackedVector2Array([Vector2(-51,5),Vector2(-44,4.2),Vector2(-31,3.0),Vector2(-20,2.6),
			Vector2(-12,1.7),Vector2(-3,1.1),Vector2(3,1),Vector2(14,1),Vector2(22,0.6),Vector2(38,2.8),Vector2(49,5)]),
		PackedVector2Array([Vector2(-30,3),Vector2(-27,-.7),Vector2(-26,-8.6),Vector2(-25,-14),Vector2(-24,-24)]),
		PackedVector2Array([Vector2(-19,2.6),Vector2(-23,6),Vector2(-23,13),Vector2(-19,19),Vector2(-17,28)]),
		PackedVector2Array([Vector2(-10,1.6),Vector2(-11.5,9),Vector2(-10.8,15.6),Vector2(-9,23)]),
		PackedVector2Array([Vector2(23,.8),Vector2(25,-3),Vector2(25,-8),Vector2(23,-16)]),
		PackedVector2Array([Vector2(25,1.4),Vector2(25,5.6),Vector2(28,8),Vector2(33,14),Vector2(37,24)]),
		PackedVector2Array([Vector2(-44,4.2),Vector2(-47,13),Vector2(-46,24)]),
	]
	fields = [
		PackedVector2Array([Vector2(-45,-12),Vector2(-40,-23),Vector2(-28,-23),Vector2(-27,-12),Vector2(-31,-9),Vector2(-44,-9)]),
		PackedVector2Array([Vector2(-46,14),Vector2(-32,14),Vector2(-24,17),Vector2(-24,25),Vector2(-37,29),Vector2(-45,26)]),
		PackedVector2Array([Vector2(19,-10),Vector2(16,-18),Vector2(20,-25),Vector2(31,-26),Vector2(34,-17),Vector2(29,-9)]),
		PackedVector2Array([Vector2(-23,-13),Vector2(-20,-22),Vector2(-9,-23),Vector2(-5,-17),Vector2(-9,-11),Vector2(-19,-10)]),
		PackedVector2Array([Vector2(-21,16),Vector2(-15,15),Vector2(-12,20),Vector2(-15,28),Vector2(-22,27)]),
		PackedVector2Array([Vector2(36,-7),Vector2(34,-16),Vector2(40,-20),Vector2(48,-16),Vector2(47,-8),Vector2(43,-6)]),
	]
	pastures = [
		PackedVector2Array([Vector2(-12,15),Vector2(-3,14),Vector2(.5,22),Vector2(-6,29),Vector2(-13,26)]),
		PackedVector2Array([Vector2(28,7),Vector2(43,7),Vector2(48,14),Vector2(45,24),Vector2(33,27),Vector2(26,18)]),
	]
	lots.clear()
	for holding in HOLDINGS:
		var centre: Vector2 = holding[0]
		var half: Vector2 = holding[1]
		yards.append(_bounds(centre,half))
		lots.append(_bounds(centre,half * Vector2(.73,.64)))
		building_points.append(centre + Vector2(-1.3,-.9))
		building_points.append(centre + Vector2(2.35,.95))
	for site in WORK_SITES:
		building_points.append(site[1])
	lots.append(_bounds(Vector2(20.5,5.1),Vector2(6,2.4)))


func _building_clearance(point: Vector2) -> float:
	var clearance := 1000.0
	for placed in building_points:
		clearance = minf(clearance, point.distance_to(placed))
	return clearance


func _in_shapes(point: Vector2, shapes: Array[PackedVector2Array]) -> bool:
	for shape in shapes:
		if Geometry2D.is_point_in_polygon(point,shape):
			return true
	return false


func _forest_value(point: Vector2) -> float:
	var edge := 0.0
	for grove in WOODLANDS:
		edge = maxf(edge, 1.0 - point.distance_to(Vector2(grove.x,grove.y))/grove.z)
	return edge + macro.get_noise_2d(point.x,point.y) * .21


func _bank_distance(point: Vector2) -> float:
	# Keep the original bridge span, with small sediment shelves between bends.
	var downstream := smoothstep(3.3,7.5,absf(point.y-1.0))
	var shelf := detail_noise.get_noise_2d(point.x+8,point.y-3) * .32 * downstream
	return super._bank_distance(point) - shelf


func _river_extent() -> int:
	return 125


func _update_camera() -> void:
	super._update_camera()
	# Keep the lower edge of the distant orthographic frustum above the ground.
	if zoom_index == 2:
		camera.position += camera_basis.z * 12.0
		camera.far = 320.0
	else:
		camera.far = 240.0


func _waterways() -> void:
	super._waterways()
	var river := world.get_node("WaterwaysStream") as MeshInstance3D
	var water := river.material_override as ShaderMaterial
	water.set_shader_parameter("albedo_color", Projection(Vector4(.53,.62,.56,0),
		Vector4(.36,.49,.52,0), Vector4.ZERO, Vector4.ZERO))
	water.set_shader_parameter("edge_fade", .24)


func _paint_land_use() -> void:
	terrain.material.world_background = Terrain3DMaterial.FLAT
	for z in range(-30,31):
		for x in range(-50,51):
			var point := Vector2(x,z)
			var world_point := CENTER + Vector3(x,0,z)
			if _in_shapes(point,pastures) and _distance_to_path(point)>1.45:
				var grazing := detail_noise.get_noise_2d(x,z)
				terrain.data.set_control(world_point,(1 << 22) | (int(60 + grazing*34) << 14))
			elif Geometry2D.is_point_in_polygon(point,fields[5]):
				var furrow := .5 + .5 * cos((z + x*.21) * PI)
				terrain.data.set_control(world_point,(4 << 27) | (2 << 22) | (int(37 + furrow*128) << 14))
	terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, false, false)


func _grade_ground(refined: bool) -> void:
	for index in SURFACES.size():
		var surface := terrain.assets.get_texture(index)
		surface.albedo_color = GROUND_COLORS[index] if refined else Color.WHITE
		surface.normal_depth = .70 if refined else 1.0
		surface.uv_scale = .33 if refined else .28


func _set_daylight(index: int) -> void:
	var sun := world.find_children("*","DirectionalLight3D",true,false)[0] as DirectionalLight3D
	var environment := world.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment
	sun.light_color = [Color("#ffe4b8"),Color("#fff6e7"),Color("#edf4ff")][index]
	sun.light_energy = [1.12,1.10,1.03][index]
	environment.environment.ambient_light_color = [Color("#c5d2c4"),Color("#d7ded8"),Color("#cad5d7")][index]
	environment.environment.ambient_light_energy = [.65,.63,.66][index]
	environment.environment.adjustment_enabled = index == 2
	environment.environment.adjustment_saturation = .86


func _model_scene(id: String) -> PackedScene:
	if recovery_models.has(id):
		return recovery_models[id] as PackedScene
	var path := "res://assets/art_direction/%s.glb" % id
	if ResourceLoader.exists(path):
		recovery_models[id] = load(path)
		return recovery_models[id] as PackedScene
	return super._model_scene(id)


func _place_village() -> void:
	for i in HOLDINGS.size():
		var holding: Array = HOLDINGS[i]
		var centre: Vector2 = holding[0]
		var face := 25.0 if centre.y<0.0 else 162.0
		var style: int = holding[4]
		_model("%s_%s" % [holding[2],STYLES[style]], building_points[2*i],face + (i%3-1)*13.0, .93)
		_model("%s_%s" % [holding[3],STYLES[(style+1)%3]],building_points[2*i+1],face-27.0,.70)
		_model(["wood_stack","basket","pottery"][i%3],centre+Vector2(-2.7,1.8),face,.90)
		_fence(yards[i],2 if centre.y<0 else 0)
		if i%2 == 0 or i==7:
			var garden := centre + Vector2(-1.2,2.45)
			_fence(_bounds(garden,Vector2(1.65,.92)),0)
			var planting := _bounds(garden,Vector2(1.38,.70))
			_crop_plot("green_crop",planting,.50,.55,200+i,0.60)
			garden_count += 1
	for work in WORK_SITES:
		_model(work[0],work[1],work[2])
	for i in fields.size():
		_fence(fields[i],i%fields[i].size(),i%3!=2)
	for i in pastures.size():
		_fence(pastures[i],i)
		for j in (5 if i==0 else 8):
			var point := Vector2(-9.5 + (j%3)*2.2,18 + (j/3)*2.8) if i==0 else Vector2(29.5+(j%4)*3.8,12.8+(j/4)*4.9)
			_model("cattle",point,rng.randf_range(-180,180),rng.randf_range(.80,1.04))
	for prop in 9:
		_model("wood_stack" if prop%2==0 else "basket",Vector2(16.0+(prop%5)*1.65,6.9+(prop/5)*.9),20.0)
	for i in 16:
		var route := paths[i%paths.size()]
		var point := route[i%route.size()] + Vector2(rng.randf_range(-.8,.8),rng.randf_range(-.8,.8))
		var villager := (load("res://assets/generated/worker%d.glb" % (i%5)) as PackedScene).instantiate() as Node3D
		mesh_assets.add_child(villager)
		villager.position = _ground(point)
		villager.rotation.y = rng.randf_range(-PI,PI)
	_bridge()
	_commit_fences()


func _fence(shape: PackedVector2Array, gate: int, complete := true) -> void:
	for side in shape.size():
		if not complete and side%2==1:
			continue
		var start := shape[side]
		var end := shape[(side+1)%shape.size()]
		var count := maxi(1,roundi(start.distance_to(end)/1.45))
		for i in count:
			var a := _ground(start.lerp(end,float(i)/count),.31)
			var b := _ground(start.lerp(end,float(i+1)/count),.31)
			fence_sections.append(Transform3D(Basis.from_scale(Vector3(.11,.66,.106)),a))
			if side==gate and i==count/2:
				continue
			var orientation := Basis.looking_at(b-a)
			var bar := orientation.scaled_local(Vector3(.075,.08,a.distance_to(b)+.025))
			for offset: float in [-.10,.13]:
				fence_sections.append(Transform3D(bar,(a+b)*.5 + Vector3.UP*offset))


func _commit_fences() -> void:
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3.ONE
	rail_mesh.material = _paint("#66543f")
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = rail_mesh
	multimesh.instance_count = fence_sections.size()
	for i in fence_sections.size():
		multimesh.set_instance_transform(i,fence_sections[i])
	fence_mesh = MultiMeshInstance3D.new()
	fence_mesh.multimesh = multimesh
	world.add_child(fence_mesh)


func _plant_fields() -> void:
	for i in fields.size():
		var id: String = FIELD_CROPS[i]
		if id.is_empty():
			continue
		_crop_plot(id,fields[i],.42 if i<3 else .60,.52 if i<3 else .93,501+i,
			1.15 if i<3 else .83,1.42 if i<3 else 1.0)
	for i in pastures.size():
		_crop_plot("tuft",pastures[i],1.28,1.53,577+i,.66)


func _crop_plot(id: String, shape: PackedVector2Array, row_step: float, lane_step: float,
				seed_value: int, height_scale: float, width_scale: float = 1.0) -> void:
	crop_rng.seed = seed_value
	var rect := Rect2(shape[0],Vector2.ZERO)
	for point in shape:
		rect = rect.expand(point)
	var transforms: Array[Transform3D] = []
	var axis := .22 if seed_value%2==0 else -.23
	var z := rect.position.y - rect.size.x*.26
	while z < rect.end.y + rect.size.x*.26:
		var x := rect.position.x
		while x < rect.end.x:
			var point := Vector2(x+crop_rng.randf_range(-.09,.09),z+(x-rect.position.x)*axis+crop_rng.randf_range(-.08,.08))
			if Geometry2D.is_point_in_polygon(point,shape) and crop_rng.randf()>.06:
				var scale := crop_rng.randf_range(.88,1.14)
				var basis := Basis(Vector3.UP,crop_rng.randf()*TAU).scaled(
					scale*Vector3(width_scale,height_scale,width_scale))
				transforms.append(Transform3D(basis,_ground(point)))
			x += row_step
		z += lane_step
	if not transforms.is_empty():
		# Visible-instance previews should sample the whole plot instead of dropping entire rows.
		for index in range(transforms.size()-1,0,-1):
			var swap_index := crop_rng.randi_range(0,index)
			var previous := transforms[index]
			transforms[index] = transforms[swap_index]
			transforms[swap_index] = previous
		_batch_crop(id,transforms)


func _distribute_vegetation() -> void:
	var trees: Array[Vector2] = []
	for z in range(-53,54,2):
		for x in range(-61,62,2):
			var point := Vector2(x+rng.randf_range(-.80,.80),z+rng.randf_range(-.80,.80))
			if _is_field(point) or _in_shapes(point,yards) or _in_shapes(point,pastures) 					or _building_clearance(point)<3.6 or _distance_to_path(point)<1.85:
				continue
			var bank := _bank_distance(point)
			var slope := Vector2(_height(point.x+.5,point.y)-_height(point.x-.5,point.y),
				_height(point.x,point.y+.5)-_height(point.x,point.y-.5)).length()
			if bank < 1.30:
				if bank>-0.7 and rng.randf()<.49:
					_queue_foliage("bank_stone" if rng.randf()<.49 else "reeds",point,rng.randf_range(.60,1.28))
				continue
			var shade := _forest_value(point)
			if shade>.18 and slope<.45 and rng.randf()<smoothstep(.18,.81,shade)*.74:
				var open := true
				for existing in trees:
					if existing.distance_squared_to(point)<5.3:
						open = false
						break
				if open:
					trees.append(point)
					var tree_index := rng.randi_range(0,4) if shade>.45 and rng.randf()<.70 else rng.randi_range(5,7)
					_queue_foliage("tree%d" % tree_index,point,rng.randf_range(.73,.92),-.04)
					continue
			if rng.randf() < .033 + maxf(shade,0)*.22:
				_queue_foliage("bush%d" % rng.randi_range(0,3),point,rng.randf_range(.55,.77))
	for point in [Vector2(-36.4,5.8),Vector2(-22,6.2),Vector2(-7,-9.5),Vector2(-35,-7.7),
		Vector2(16,-8),Vector2(37,4.8),Vector2(-45,11.5),Vector2(-11,12.4)]:
		_queue_foliage("tree6",point,.68)
	for field in [fields[0],fields[2]]:
		var a: Vector2 = field[0]
		var b: Vector2 = field[1]
		for i in int(a.distance_to(b)/1.1):
			var point := a.lerp(b,(i+.2)/maxf(1.0,a.distance_to(b)/1.1))
			_queue_foliage("bush1",point,rng.randf_range(.52,.71))
	for z in range(-38,38,3):
		if abs(z-1)<4:
			continue
		var side := 1.0 if z%2==0 else -1.0
		var point := Vector2(_river_x(z)+side*(_river_span(z)+rng.randf_range(.10,.90)),z)
		_queue_foliage("reeds" if z%2==0 else "bank_stone",point,rng.randf_range(.65,1.16))


func _setup_art_controls() -> void:
	var resolution := OptionButton.new()
	for size in DISPLAY_SIZES:
		resolution.add_item("%d × %d" % [size.x,size.y])
	resolution.item_selected.connect(func(index: int) -> void:
		world_view.size = DISPLAY_SIZES[index]
		_fit_view()
		_update_camera())
	toolbar.add_child(resolution)
	controller = OptionButton.new()
	for name in ["P01.1 warm daylight","Neutral daylight","Cool daylight"]:
		controller.add_item(name)
	controller.select(lighting_preset)
	controller.item_selected.connect(_set_daylight)
	toolbar.add_child(controller)
	var help := Label.new()
	help.text = "WASD to pan · Scroll to zoom"
	toolbar.add_child(help)


func _configure_foliage_asset(asset: Terrain3DMeshAsset) -> void:
	# The largest orthographic framing can see prepared cells well past the default 128 m.
	asset.set_lod_range(asset.last_lod, 230.0)


func _take(file: String, point: Vector3, zoom: int) -> void:
	target = point
	zoom_index = zoom
	_update_camera()
	await _save_frame("%s/%s.png" % [EVIDENCE,file])


func _capture_art() -> void:
	var home := target
	for size in DISPLAY_SIZES:
		world_view.size = size
		await _take("settlement-%dp" % size.y,home,1)
	world_view.size = DISPLAY_SIZES[1]
	for i in 3:
		await _take("zoom-%dm" % int(ZOOM[i]),home,i)
	for i in 3:
		_set_daylight(i)
		await _take("lighting-%s" % "ABC"[i],home,1)
	_set_daylight(2)
	var ground_view := CENTER+Vector3(-25,0,9)
	_grade_ground(false)
	await _take("ground-baseline",ground_view,0)
	_grade_ground(true)
	await _take("ground-refined",ground_view,0)
	fence_mesh.hide()
	await _take("boundaries-open",ground_view,0)
	fence_mesh.show()
	await _take("boundaries-defined",ground_view,0)
	var crop_view := CENTER+Vector3(-32,0,-15)
	for crop in crop_root.get_children():
		crop.multimesh.visible_instance_count = maxi(1,int(crop.multimesh.instance_count*.34))
	await _take("crops-sparse",crop_view,0)
	for crop in crop_root.get_children():
		crop.multimesh.visible_instance_count = -1
	await _take("crops-dense",crop_view,0)
	await _take("agriculture",CENTER+Vector3(-22,0,1),1)
	await _take("pasture-and-crossing",CENTER+Vector3(15,0,8),0)
	await _asset_gallery()
	await _capture_art_pan(home)


func _asset_gallery() -> void:
	var location := Vector2(58,56)
	for i in 3:
		var point := location+Vector2(i*7.3,0.0)
		_model("kuti_"+STYLES[i],point,22.0)
		_display_label(STYLES[i].capitalize()+" thatch",_ground(point+Vector2(0,2.9),.43))
	await _take("building-materials",_ground(location+Vector2(7.3,0),1.0),0)
	location = Vector2(48,75)
	_model("tree1",location,20.0,1.0)
	_model("tree1",location+Vector2(7.3,0),20.0,.80)
	_model("tree6",location+Vector2(14.6,0),20.0,.73)
	for i in 3:
		_display_label(["P01.1 scale","Refined mature","Young tree"][i],_ground(location+Vector2(i*7.3,2.5),.43))
	await _take("tree-scale",_ground(location+Vector2(7.3,0),1.0),0)
	location = Vector2(73,84)
	for i in SURFACES.size():
		var point := location+Vector2((i%4-1.5)*5.9,(i/4-.5)*7.)
		var tile := MeshInstance3D.new()
		var quad := PlaneMesh.new()
		quad.size = Vector2(4.8,4.8)
		tile.mesh = quad
		var mat := StandardMaterial3D.new()
		var surface := terrain.assets.get_texture(i)
		mat.albedo_texture = surface.albedo_texture
		mat.albedo_color = surface.albedo_color
		mat.normal_enabled = true
		mat.normal_texture = surface.normal_texture
		mat.roughness = .94
		tile.material_override = mat
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.position = _ground(point,1.0)
		world.add_child(tile)
		_display_label(SURFACES[i].capitalize(),tile.position+Vector3(0,.4,2.5))
	await _take("terrain-materials",_ground(location,1.0),0)


func _capture_art_pan(home: Vector3) -> void:
	var path := "res://.local/art-pan"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	world_view.size = DISPLAY_SIZES[0]
	var planar_error := 0.0
	for i in 108:
		zoom_index = 1 if i<36 else 0 if i<74 else 1
		target = home+Vector3(i*.11-6,0,sin(i*.06)*4.7)
		_update_camera()
		var camera_plane := camera_basis.inverse() * camera.position
		var pixels := Vector2(camera_plane.x,camera_plane.y) / (camera.size/world_view.size.y)
		var error := (pixels-pixels.round()).abs()
		planar_error = maxf(planar_error,maxf(error.x,error.y))
		await _save_frame("%s/frame-%03d.png" % [path,i])
	print("108 capture frames | max camera-plane pixel-grid error %.6f px" % planar_error)
