extends Node3D

const CENTER := Vector3(128, 0, 128)
var camera_basis := Basis.from_euler(Vector3(deg_to_rad(-35.264), PI / 4.0, 0))
const BAKE_SPAN := 8.0
const BAKE_PIXELS := 160
const BAKE_CENTER := 2.35
const RESOLUTIONS := [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1920, 1080)]
const ZOOM := [30.0, 60.0, 120.0]
const HOMES := [Vector2(-11, -5), Vector2(-20, 1), Vector2(-11, 8)]
const PATH := [Vector2(-40, 10), Vector2(-24, 7), Vector2(-15, 4), Vector2(-6, 1),
	Vector2(4, 1), Vector2(18, 0), Vector2(24, 2), Vector2(38, 10)]
const NAMES := ["jhupro", "kuti", "chhapro"]

var terrain: Terrain3D
var world_view: SubViewport
var world: Node3D
var camera: Camera3D
var mesh_assets := Node3D.new()
var sprite_assets := Node3D.new()
var display: TextureRect
var toolbar: HBoxContainer
var target := CENTER + Vector3(-3, 0, 0)
var resolution_index := 1
var zoom_index := 1
var hybrid := false
var capture := false
var benchmark := false
var benchmark_vsync := false
var ready_to_view := false
var instances: Array[Dictionary] = []
var palette: Dictionary = {}
var sprite_cache: Dictionary = {}
var models: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	capture = args.has("--capture")
	benchmark = args.has("--benchmark")
	benchmark_vsync = args.has("--vsync")
	rng.seed = 1905
	_setup_view()
	_make_terrain()
	_make_settlement()
	_update_camera()
	if DisplayServer.get_name() == "headless":
		print("Lab initialized. Seed 1905, %d model instances, terrain regions %d." %
			[instances.size(), terrain.data.get_region_count()])
		return
	_setup_controls()
	ready_to_view = true
	if capture or benchmark:
		toolbar.hide()
		await _capture_comparison()
		get_tree().quit()


func _setup_view() -> void:
	world_view = SubViewport.new()
	world_view.size = RESOLUTIONS[resolution_index]
	world_view.own_world_3d = true
	world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(world_view)
	world = Node3D.new()
	world_view.add_child(world)
	world.add_child(mesh_assets)
	world.add_child(sprite_assets)
	sprite_assets.hide()
	_light(world)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 240
	world.add_child(camera)
	camera.make_current()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	display = TextureRect.new()
	display.texture = world_view.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(display)
	toolbar = HBoxContainer.new()
	toolbar.position = Vector2(16, 16)
	canvas.add_child(toolbar)
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _light(parent: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-51, -38, 0)
	sun.light_color = Color("#ffe4b8")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 145
	parent.add_child(sun)
	var environment := WorldEnvironment.new()
	var lighting := Environment.new()
	lighting.background_mode = Environment.BG_COLOR
	lighting.background_color = Color("#343e2b")
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color("#c5d2c4")
	lighting.ambient_light_energy = 0.65
	environment.environment = lighting
	parent.add_child(environment)


func _height(x: float, z: float) -> float:
	var hills := sin(x * 0.083 + cos(z * 0.055)) * 0.49 + sin(z * 0.092 - x * 0.023) * 0.52
	var river := smoothstep(1.9, 5.0, absf(x - _river_x(z)))
	return lerpf(-1.15, hills + 0.14, river)


func _river_x(z: float) -> float:
	return 10.0 + sin(z * 0.094) * 4.5 + sin(z * 0.037) * 3.1


func _make_terrain() -> void:
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.region_size = 256
	world.add_child(terrain)
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader = false
	var grass := Terrain3DTextureAsset.new()
	grass.name = "Fine meadow"
	grass.uv_scale = 0.18
	var detail := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var brightness := rng.randf_range(0.67, 1.24)
			var color := Color("#748853") * brightness
			color.a = 0.55
			detail.set_pixel(x, y, color)
	detail.generate_mipmaps()
	grass.albedo_texture = ImageTexture.create_from_image(detail)
	terrain.assets = Terrain3DAssets.new()
	terrain.assets.set_texture(0, grass)
	var heightmap := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	var tint := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for z in 256:
		for x in 256:
			var local_x := x - 128.0
			var local_z := z - 128.0
			var height_value := _height(local_x, local_z)
			heightmap.set_pixel(x, z, Color(height_value, 0, 0))
			var variation := 0.88 + 0.07 * sin(x * 0.22 + cos(z * 0.20)) + 0.025 * cos(z * 0.48) + rng.randf_range(-0.055, 0.055)
			var dry_edge := 1.0 - smoothstep(2.0, 6.0, absf(local_x - _river_x(local_z)))
			tint.set_pixel(x, z, Color(variation, variation, variation - dry_edge * 0.23, 0.65))
	terrain.data.import_images([heightmap, null, tint], Vector3.ZERO, 0.0, 1.0)


func _ground(point: Vector2, margin := 0.0) -> Vector3:
	var at := CENTER + Vector3(point.x, 0, point.y)
	at.y = terrain.data.get_height(at) + margin
	return at


func _paint(color: String) -> StandardMaterial3D:
	if not palette.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color)
		material.roughness = 0.94
		palette[color] = material
	return palette[color] as StandardMaterial3D


func _strip(points: Array[Vector2], half_width: float, material: Material, stream := false) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in points.size():
		var before := points[maxi(0, i - 1)]
		var after := points[mini(points.size() - 1, i + 1)]
		var axis := (after - before).normalized().orthogonal() * half_width
		left.append(_ground(points[i] - axis, 0.052))
		right.append(_ground(points[i] + axis, 0.052))
	for i in range(points.size() - 1):
		var corners := [left[i], right[i], left[i + 1], right[i + 1]]
		for j: int in [0, 1, 2, 2, 1, 3]:
			var vertex: Vector3 = corners[j]
			if stream:
				vertex.y = -0.54
			surface.set_uv(Vector2(vertex.x, vertex.z))
			surface.add_vertex(vertex)
	surface.generate_normals()
	var object := MeshInstance3D.new()
	object.mesh = surface.commit()
	object.material_override = material
	object.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(object)


func _box(at: Vector3, dimensions: Vector3, color: String, yaw := 0.0) -> void:
	var item := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	item.mesh = shape
	item.material_override = _paint(color)
	item.position = at
	item.rotation.y = yaw
	world.add_child(item)


func _make_settlement() -> void:
	var creek: Array[Vector2] = []
	for z in range(-64, 65):
		creek.append(Vector2(_river_x(z), z))
	var water := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
	render_mode cull_disabled;
	varying vec2 surface;
	void vertex() { surface = UV; }
	void fragment() {
		float wave = sin(surface.y * 2.6 + sin(surface.x * 0.78 + surface.y * 0.68) * 2.2);
		ALBEDO = mix(vec3(0.066, 0.175, 0.174), vec3(0.074, 0.197, 0.192), smoothstep(0.35, 0.98, wave));
		ROUGHNESS = 0.93;
	}
	"""
	water.shader = shader
	_strip(creek, 3.1, water, true)
	var path_material := ShaderMaterial.new()
	var path_shader := Shader.new()
	path_shader.code = """shader_type spatial;
	render_mode cull_disabled;
	void fragment() {
		vec2 grain = floor(UV * 14.0);
		float fleck = fract(sin(dot(grain, vec2(24.132, 18.82))) * 43758.54);
		ALBEDO = vec3(0.30, 0.24, 0.14) * (0.78 + fleck * 0.40);
		ROUGHNESS = 0.96;
	}
	"""
	path_material.shader = path_shader
	var footpath: Array[Vector2] = []
	for i in range(PATH.size() - 1):
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i + 1]
		for j in 8:
			footpath.push_back(a.lerp(b, j / 8.0))
	footpath.push_back(PATH.back())
	_strip(footpath, 0.79, path_material)
	for i in 3:
		_place_model(NAMES[i], HOMES[i], [0, PI / 2, 0][i])
	_field(Vector2(-24, -11), 13, 10, false)
	_field(Vector2(-19, 17), 14, 9, true)
	for plank in 28:
		var x := 5.2 + plank * 0.37
		var y := 0.12 + sin(plank * PI / 27.0) * 0.56
		_box(CENTER + Vector3(x, y, 0.7), Vector3(0.355, 0.17, 2.15),
			["#796041", "#8c6d48", "#6e5538"][plank % 3])
		if plank % 5 == 0:
			for z: float in [-0.34, 1.74]:
				_box(CENTER + Vector3(x, y + 0.30, z), Vector3(0.14, 0.75, 0.14), "#604832")
	var workers := [Vector2(-12, 1.3), Vector2(-17, 7.5), Vector2(-22, -8),
		Vector2(-9, 12), Vector2(3, 1.6)]
	for i in 5:
		_place_model("worker%d" % i, workers[i], i * PI / 4.0)
	rng.seed = 1905
	for i in 122:
		var point := Vector2(rng.randf_range(-61, 61), rng.randf_range(-52, 52))
		if (point.x > -33 and point.x < -5 and absf(point.y) < 24) 				or absf(point.x - _river_x(point.y)) < 6.5 or absf(point.y) < 4.5:
			continue
		_place_model("tree%d" % (i % 5), point, 0.0, rng.randf_range(0.54, 1.17))


func _field(center: Vector2, length: int, rows: int, ripe: bool) -> void:
	var soil := _paint("#756044")
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	var crops := _paint("#a39457" if ripe else "#687a40")
	crops.cull_mode = BaseMaterial3D.CULL_DISABLED
	for row in rows:
		var line: Array[Vector2] = []
		var width := length * (0.41 + sin((row + 0.5) / rows * PI) * 0.08)
		var z := center.y + (row - rows / 2.0) * 0.76
		for col in 12:
			var x := center.x + lerpf(-width, width, col / 11.0)
			line.append(Vector2(x, z + 0.15 * sin(col * 0.4)))
		_strip(line, 0.33, soil)
		var row_line: Array[Vector2] = []
		for point in line:
			row_line.append(point + Vector2(0.0, 0.09))
		_strip(row_line, 0.11, crops)
		if row % 2 == 0:
			for edge: Vector2 in [line.front(), line.back()]:
				_box(_ground(edge, 0.20), Vector3(0.10, 0.51, 0.10), "#6b5134")
	for side in [-1, 1]:
		for i in 10:
			var point := center + Vector2((i - 4.5) * 1.12, side * rows * 0.40)
			_box(_ground(point, 0.25), Vector3(0.12, 0.58, 0.12), "#6b5134")
			if i < 9:
				_box(_ground(point + Vector2(0.56, 0), 0.27),
					Vector3(1.20, 0.105, 0.10), "#806244")


func _place_model(id: String, point: Vector2, yaw: float, size_factor := 1.0) -> void:
	if not models.has(id):
		models[id] = load("res://assets/generated/%s.glb" % id)
	var model := (models[id] as PackedScene).instantiate() as Node3D
	mesh_assets.add_child(model)
	model.position = _ground(point)
	model.rotation.y = yaw
	model.scale *= size_factor
	instances.append({"id": id, "model": model, "size": size_factor, "yaw": yaw})


func _make_sprites() -> void:
	var bake := SubViewport.new()
	bake.size = Vector2i(BAKE_PIXELS, BAKE_PIXELS)
	bake.own_world_3d = true
	bake.transparent_bg = true
	bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(bake)
	var stage := Node3D.new()
	bake.add_child(stage)
	_light(stage)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = BAKE_SPAN
	lens.transform = Transform3D(camera_basis, camera_basis.z * 18 + camera_basis.y * BAKE_CENTER)
	stage.add_child(lens)
	lens.make_current()
	for entry in instances:
		var key := "%s:%f" % [entry.id, entry.yaw]
		if not sprite_cache.has(key):
			var model := (models[entry.id] as PackedScene).instantiate() as Node3D
			stage.add_child(model)
			model.rotation.y = entry.yaw
			bake.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var image := bake.get_texture().get_image()
			sprite_cache[key] = ImageTexture.create_from_image(image)
			stage.remove_child(model)
			model.queue_free()
		var sprite := Sprite3D.new()
		sprite.texture = sprite_cache[key]
		sprite.pixel_size = BAKE_SPAN / BAKE_PIXELS
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.alpha_scissor_threshold = 0.48
		sprite.double_sided = false
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var size_factor: float = entry.size
		var anchor: Vector3 = entry.model.position
		sprite.transform = Transform3D(camera_basis.scaled(Vector3.ONE * size_factor),
			anchor + (camera_basis.y * BAKE_CENTER + camera_basis.z * 0.48) * size_factor)
		sprite_assets.add_child(sprite)
	bake.queue_free()


func _set_adapter(use_sprites: bool) -> void:
	if use_sprites and sprite_cache.is_empty():
		await _make_sprites()
	hybrid = use_sprites
	sprite_assets.visible = hybrid
	var casting := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hybrid 		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for node in mesh_assets.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = casting


func _setup_controls() -> void:
	var adapter := OptionButton.new()
	adapter.add_item("Real-time 3D")
	adapter.add_item("Hybrid sprites")
	adapter.item_selected.connect(func(index: int) -> void:
		adapter.disabled = true
		await _set_adapter(index == 1)
		adapter.disabled = false)
	toolbar.add_child(adapter)
	var viewport_scale := OptionButton.new()
	for resolution in RESOLUTIONS:
		viewport_scale.add_item("%d × %d" % [resolution.x, resolution.y])
	viewport_scale.select(resolution_index)
	viewport_scale.item_selected.connect(func(index: int) -> void:
		resolution_index = index
		world_view.size = RESOLUTIONS[index]
		_update_camera()
		_fit_view())
	toolbar.add_child(viewport_scale)
	var help := Label.new()
	help.text = "WASD to pan · Scroll to zoom"
	toolbar.add_child(help)


func _fit_view() -> void:
	var area := get_viewport().get_visible_rect().size
	var source := Vector2(world_view.size)
	var ratio := minf(area.x / source.x, area.y / source.y)
	var scale_factor := floorf(ratio) if ratio >= 1.0 else ratio
	display.size = source * scale_factor
	display.position = (area - display.size).floor() * 0.5


func _update_camera() -> void:
	_frame_orthographic_camera(ZOOM[zoom_index],80.0)


func _frame_orthographic_camera(span: float, distance: float) -> void:
	camera.size = span
	var pixel := camera.size / float(world_view.size.y)
	var snapped := camera_basis.inverse() * target
	snapped.x = snappedf(snapped.x, pixel)
	snapped.y = snappedf(snapped.y, pixel)
	camera.transform = Transform3D(camera_basis, camera_basis * snapped + camera_basis.z * distance)


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_view or capture or benchmark:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_index = maxi(0, zoom_index - 1)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_index = mini(ZOOM.size() - 1, zoom_index + 1)
			_update_camera()


func _process(delta: float) -> void:
	if not ready_to_view or capture or benchmark:
		return
	var movement := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if movement.length_squared() > 0.0:
		var direction := camera_basis * Vector3(movement.x, 0, movement.y)
		direction.y = 0
		target += direction.normalized() * delta * 14.0
		target = target.clamp(CENTER - Vector3(46, 0, 46), CENTER + Vector3(46, 0, 46))
		_update_camera()


func _evidence_dir() -> String:
	if OS.has_feature("editor"):
		return "res://docs/evidence"
	return "user://"


func _save_frame(path: String) -> void:
	await RenderingServer.frame_post_draw
	var error := world_view.get_texture().get_image().save_png(path)
	print("%s -> %s" % [path, error_string(error)])


func _capture_comparison() -> void:
	var base := target
	for adapter in ["mesh", "hybrid"]:
		await _set_adapter(adapter == "hybrid")
		if benchmark:
			await _measure(adapter, base)
			continue
		for index in RESOLUTIONS.size():
			target = base
			world_view.size = RESOLUTIONS[index]
			_update_camera()
			await _save_frame("%s/%s-%dp.png" % [_evidence_dir(), adapter, world_view.size.y])
		world_view.size = RESOLUTIONS[1]
		zoom_index = 0
		_update_camera()
		await _save_frame("%s/%s-zoom.png" % [_evidence_dir(), adapter])
		zoom_index = 1
		for i in 8:
			target = base + camera_basis.x * (i * 0.059)
			_update_camera()
			await _save_frame("%s/%s-pan-%02d.png" % [_evidence_dir(), adapter, i])


func _measure(adapter: String, base: Vector3) -> void:
	world_view.size = RESOLUTIONS[2]
	_fit_view()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if benchmark_vsync else DisplayServer.VSYNC_DISABLED)
	var modes := ["static"] if benchmark_vsync else ["static", "pan_zoom"]
	var warmup_ms := 2000 if benchmark_vsync else 30000
	var sample_ms := 10000 if benchmark_vsync else 120000
	for mode in modes:
		target = base
		zoom_index = 1
		_update_camera()
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < warmup_ms:
			await get_tree().process_frame
		var times: Array[float] = []
		var previous := Time.get_ticks_usec()
		start = Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < sample_ms:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - previous) / 1000.0)
			previous = now
			if mode == "pan_zoom":
				var elapsed := (Time.get_ticks_msec() - start) / 1000.0
				target = base + camera_basis.x * sin(elapsed * 0.7) * 12.0
				zoom_index = int(elapsed / 6.0) % ZOOM.size()
				_update_camera()
		times.sort()
		print("%s %s frames=%d median=%.2f p95=%.2f p99=%.2f draws=%d vram_MiB=%.1f static_ram_MiB=%.1f vsync=%s" %
			[adapter, mode, times.size(), times[int(times.size() * 0.50)], times[int(times.size() * 0.95)],
			times[int(times.size() * 0.99)], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, benchmark_vsync])
