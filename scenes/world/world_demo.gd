extends "res://scenes/art_direction/art_direction.gd"

const WORLD_ZOOM := [45.0,95.0,165.0,230.0]
const SAVE_FILE := "user://p02-valley.world"
const P02_EVIDENCE := "res://docs/evidence/P02"

@export var default_config: WorldConfig = preload("res://resources/world/valley_config.tres")

var data: WorldData
var map_root: Node3D
var buildings_root: Node3D
var population: WorldPopulationPresentation
var generator := WorldGenerator.new()
var serializer := WorldSerializer.new()
var busy := false
var world_input_enabled := true
var cancel_requested := false
var seed_field: LineEdit
var knobs: Dictionary = {}
var progress_text: Label
var progress_bar: ProgressBar
var cancel_button: Button
var action_buttons: Array[Button] = []
var preview: TextureRect
var preview_panel: PanelContainer
var legend: Label
var overlay_select: OptionButton
var map_mode := "Overview"
var textures: Dictionary = {}
var model_replaced := false
var startup_tick: int
var last_generation_ms := 0
var terrain_camera: Camera3D


func _ready() -> void:
	startup_tick = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	capture = args.has("--capture-p02")
	benchmark = args.has("--benchmark-p02")
	benchmark_vsync = args.has("--vsync")
	_setup_view()
	world.add_child(crop_root)
	terrain_camera = Camera3D.new()
	world.add_child(terrain_camera)
	_set_daylight(2)
	world_view.size = Vector2i(1920,1080) if get_viewport().get_visible_rect().size.x>=1920 else Vector2i(1280,720)
	camera.far = 1300.0
	_fit_view()
	if DisplayServer.get_name()=="headless":
		var headless_settings := WorldConfig.from_snapshot(default_config.snapshot())
		var headless_world := generator.generate(headless_settings)
		if headless_world==null:
			printerr(generator.error)
			get_tree().quit(1)
			return
		if not await _present(headless_world):
			get_tree().quit(1)
			return
		print("P02 headless world ready, regions=",terrain.data.get_region_count())
		return
	_make_panel()
	var settings := WorldConfig.from_snapshot(default_config.snapshot())
	for arg in args:
		if arg.begins_with("--seed=") and arg.substr(7).is_valid_int():
			settings.seed = arg.substr(7).to_int()
	_write_settings(settings)
	if not await _generate(settings):
		if capture or benchmark:
			get_tree().quit(1)
		return
	ready_to_view = true
	if benchmark:
		toolbar.hide()
		preview_panel.hide()
		await _measure("p02-3d",target)
		get_tree().quit()
	elif capture:
		await _capture_worlds()
		get_tree().quit()


func _make_panel() -> void:
	toolbar.position = Vector2(14,12)
	var panel := PanelContainer.new()
	toolbar.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var label := Label.new()
	label.text = "World seed"
	top.add_child(label)
	seed_field = LineEdit.new()
	seed_field.custom_minimum_size.x = 135
	seed_field.max_length = 11
	top.add_child(seed_field)
	_button(top,"Random",func() -> void: seed_field.text = str(randi_range(-2147483648,2147483647)))
	_button(top,"Generate",_on_generate)
	cancel_button = _button(top,"Cancel",func() -> void: cancel_requested = true,false)
	cancel_button.disabled = true
	_button(top,"Reset settings",func() -> void: _write_settings(default_config))
	_button(top,"Save",_save)
	_button(top,"Load",_load)
	_button(top,"Go to start",_focus_start)
	var row := HBoxContainer.new()
	column.add_child(row)
	for item in [["roughness","Terrain"],["forest","Forest"],["water","Water"],["fertility","Fertility"]]:
		var name_label := Label.new()
		name_label.text = item[1]
		row.add_child(name_label)
		var value := SpinBox.new()
		value.min_value = 0.0
		value.max_value = 1.0
		value.step = .01
		value.custom_minimum_size.x = 72
		row.add_child(value)
		knobs[item[0]] = value
	var controls := HBoxContainer.new()
	column.add_child(controls)
	overlay_select = OptionButton.new()
	overlay_select.add_item("Hide map")
	for mode in WorldOverlays.MODES:
		overlay_select.add_item(mode)
	overlay_select.select(1)
	overlay_select.item_selected.connect(_on_overlay)
	controls.add_child(overlay_select)
	if _world_debug_controls():
		_button(controls,"Switch Jhupro visual",_swap_model)
		_button(controls,"Harvest / regrow tree",_toggle_tree)
	var help := Label.new()
	help.text = "WASD to pan · Scroll to zoom · Click the map to move"
	controls.add_child(help)
	progress_text = Label.new()
	column.add_child(progress_text)
	progress_bar = ProgressBar.new()
	progress_bar.max_value = WorldGenerator.PHASES.size()+1
	progress_bar.show_percentage = true
	progress_bar.hide()
	column.add_child(progress_bar)
	preview_panel = PanelContainer.new()
	toolbar.get_parent().add_child(preview_panel)
	preview_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	preview_panel.offset_left = -345
	preview_panel.offset_right = -12
	preview_panel.offset_top = -415
	preview_panel.offset_bottom = -12
	var map_column := VBoxContainer.new()
	preview_panel.add_child(map_column)
	legend = Label.new()
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.custom_minimum_size.x = 315
	map_column.add_child(legend)
	preview = TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.custom_minimum_size = Vector2(315,315)
	preview.gui_input.connect(_on_map_click)
	map_column.add_child(preview)


func _world_debug_controls() -> bool:
	return true


func _button(parent: Control, title: String, action: Callable, gated: bool = true) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	if gated:
		action_buttons.append(button)
	return button


func _write_settings(settings: WorldConfig) -> void:
	seed_field.text = str(settings.seed)
	for key in knobs:
		knobs[key].value = settings.snapshot()[key]


func _on_generate() -> void:
	if not seed_field.text.is_valid_int():
		progress_text.text = "Enter a signed 32-bit seed."
		return
	var settings := WorldConfig.from_snapshot(default_config.snapshot())
	settings.seed = seed_field.text.to_int()
	settings.roughness = knobs.roughness.value
	settings.forest_coverage = knobs.forest.value
	settings.water_coverage = knobs.water.value
	settings.fertility = knobs.fertility.value
	await _generate(settings)


func _set_busy(value: bool) -> void:
	busy = value
	seed_field.editable = not value
	for knob in knobs.values():
		knob.editable = not value
	for button in action_buttons:
		button.disabled = value
	cancel_button.disabled = not value
	progress_bar.visible = value


func _generate(settings: WorldConfig) -> bool:
	if busy:
		return false
	if not generator.begin(settings):
		progress_text.text = generator.error
		return false
	_set_busy(true)
	cancel_requested = false
	var start := Time.get_ticks_msec()
	for phase in WorldGenerator.PHASES.size():
		progress_text.text = WorldGenerator.PHASES[phase] + "…"
		progress_bar.value = phase
		await get_tree().process_frame
		if cancel_requested:
			generator.cancel()
			progress_text.text = generator.error
			_set_busy(false)
			return false
		generator.step()
	if not generator.error.is_empty():
		progress_text.text = generator.error
		_set_busy(false)
		return false
	last_generation_ms = Time.get_ticks_msec()-start
	progress_text.text = "Importing terrain and planting the valley…"
	progress_bar.value = WorldGenerator.PHASES.size()
	# Keep cancellation transactional. Once importing native resources begins, finish publishing.
	cancel_button.disabled = true
	await get_tree().process_frame
	if cancel_requested:
		generator.cancel()
		progress_text.text = generator.error
		_set_busy(false)
		return false
	var candidate := generator.data
	_add_starter_record(candidate)
	var render_start := Time.get_ticks_msec()
	if not await _present(candidate):
		progress_text.text = "Terrain import failed. The previous valley is still open."
		_set_busy(false)
		return false
	_set_busy(false)
	ready_to_view = true
	var publish_ms := Time.get_ticks_msec()-render_start
	progress_text.text = "Seed %d · %d resources · %d plants · ready in %.2f s" % [
		data.config.seed,data.resources.size(),data.vegetation.size(),float(last_generation_ms+publish_ms)/1000.0]
	print("P02 seed=%d generation_ms=%d publish_ms=%d startup_ms=%d resources=%d vegetation=%d start=%s regions=%d" %
		[data.config.seed,last_generation_ms,publish_ms,Time.get_ticks_msec()-startup_tick,data.resources.size(),
		data.vegetation.size(),data.starting_site,terrain.data.get_region_count()])
	return true


func _add_starter_record(candidate: WorldData) -> void:
	for radius in range(0,9,2):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var cell := candidate.starting_site + Vector2i(x-2,z-2)
				if candidate.create_building("starter-jhupro","jhupro",cell):
					return


func _present(candidate: WorldData) -> bool:
	var pending_root := Node3D.new()
	pending_root.hide()
	world.add_child(pending_root)
	var layers := WorldTerrainPresentation.new(candidate)
	var pending_terrain := layers.build(pending_root,SURFACES,_cached_texture,GROUND_COLORS)
	for z in range(-1,2):
		for x in range(-1,2):
			var region := Vector2i(x,z)
			if region!=Vector2i.ZERO:
				await get_tree().process_frame
				layers.add_outside_region(region)
	var start := candidate.starting_site
	var height_probe := pending_terrain.data.get_height(Vector3(start.x,0,start.y))
	var index := WorldGrid.index(start,candidate.config.size)
	if pending_terrain.region_size!=512 or pending_terrain.data.get_region_count()!=9 or not is_finite(height_probe) or absf(height_probe-candidate.cell_height(index))>.01:
		push_error("Terrain3D did not publish the expected regions and sample elevations.")
		pending_root.queue_free()
		return false
	pending_terrain.set_camera(terrain_camera)
	var water := _water_material()
	var parameters := water.shader.get_shader_uniform_list()
	var settings := {}
	for parameter in parameters:
		settings[parameter.name] = water.get_shader_parameter(parameter.name)
	water.shader = preload("res://scenes/world/valley_water.gdshader")
	for name in settings:
		if settings[name]!=null:
			water.set_shader_parameter(name,settings[name])
	layers.add_water(pending_root,water)
	layers.add_boundary_haze(pending_root)
	var pending_population := WorldPopulationPresentation.new(candidate,pending_terrain)
	pending_population.install()
	var pending_buildings := Node3D.new()
	pending_root.add_child(pending_buildings)
	pending_population.add_demo_buildings(pending_buildings)
	if is_instance_valid(map_root):
		world.remove_child(map_root)
		map_root.queue_free()
	data = candidate
	terrain = pending_terrain
	population = pending_population
	buildings_root = pending_buildings
	map_root = pending_root
	map_root.show()
	for mode in WorldOverlays.MODES:
		textures.erase(mode)
	model_replaced = false
	_focus_start()
	if is_instance_valid(preview):
		_on_overlay(overlay_select.selected)
	return true


func _cached_texture(label: String, normal: bool) -> Texture2D:
	var key := "material/%s/%s" % [label,normal]
	if not textures.has(key):
		var material_sets := {"bare_soil":"Ground106","forest_floor":"Ground109","field_soil":"Ground054"}
		if material_sets.has(label):
			var set_id: String = material_sets[label]
			var suffix := "NormalGL" if normal else "Color"
			var source := load("res://assets/production/materials/%s/%s_1K-PNG_%s.png" % [set_id,set_id,suffix]) as Texture2D
			var packed := _terrain_texture(label,normal).get_image()
			var image := source.get_image()
			if image.is_compressed():
				image.decompress()
			image.clear_mipmaps()
			image.convert(Image.FORMAT_RGBA8)
			image.resize(packed.get_width(),packed.get_height(),Image.INTERPOLATE_LANCZOS)
			var pixels := image.get_data()
			var channels := packed.get_data()
			for offset in range(3,packed.get_width()*packed.get_height()*4,4):
				pixels[offset] = channels[offset]
			image = Image.create_from_data(packed.get_width(),packed.get_height(),false,Image.FORMAT_RGBA8,pixels)
			image.generate_mipmaps()
			textures[key] = ImageTexture.create_from_image(image)
		else:
			textures[key] = _terrain_texture(label,normal)
	return textures[key] as Texture2D


func _save() -> void:
	if data==null or busy:
		return
	if serializer.save(data,_save_path()):
		progress_text.text = "New world snapshot saved."
	else:
		progress_text.text = serializer.error


func _load() -> void:
	if busy:
		return
	var loaded := serializer.load_world(_load_path())
	if loaded==null:
		progress_text.text = serializer.error
		return
	_set_busy(true)
	cancel_button.disabled = true
	if not await _present(loaded):
		progress_text.text = "Terrain import failed. The previous valley is still open."
		_set_busy(false)
		return
	_write_settings(loaded.config)
	progress_text.text = "Loaded seed %d with its saved terrain and changes." % loaded.config.seed
	_set_busy(false)


func _save_path() -> String:
	return SAVE_FILE


func _load_path() -> String:
	return _save_path()


func _swap_model() -> void:
	if data==null or busy or not data.edits.entities.has("starter-jhupro"):
		return
	var filename := "jhupro_aged.glb" if model_replaced else "jhupro_dark.glb"
	if not population.registry.replace_building_visual("jhupro","complete","res://assets/art_direction/"+filename):
		progress_text.text = "Replacement is not a usable 3D scene."
		return
	model_replaced = not model_replaced
	for child in buildings_root.get_children():
		buildings_root.remove_child(child)
		child.queue_free()
	population.add_demo_buildings(buildings_root)
	progress_text.text = "Jhupro visual changed. Stable entity and placement retained."


func _toggle_tree() -> void:
	if data==null or busy:
		return
	var nearest := {}
	var cell := WorldGrid.cell_at(target)
	var distance := INF
	for record in data.resources:
		if record.type=="timber":
			var found: float = record.cell.distance_squared_to(cell)
			if found<distance:
				nearest = record
				distance = found
	if nearest.is_empty():
		progress_text.text = "No harvestable trees in this valley."
		return
	var new_quantity := 0 if data.resource_state(nearest.id).available else int(nearest.capacity)
	if population.update_resource(nearest.id,new_quantity):
		textures.erase("Resources")
		textures.erase("Buildability")
		_on_overlay(overlay_select.selected)
		progress_text.text = ("Harvested " if new_quantity==0 else "Regrew ")+nearest.id


func _on_overlay(index: int) -> void:
	preview_panel.visible = index>0
	if index<=0 or data==null:
		return
	map_mode = WorldOverlays.MODES[index-1]
	if not textures.has(map_mode):
		textures[map_mode] = WorldOverlays.texture(data,map_mode)
	preview.texture = textures[map_mode]
	legend.text = map_mode+" · "+WorldOverlays.legend(map_mode)


func _on_map_click(event: InputEvent) -> void:
	if data==null or busy or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var side := minf(preview.size.x,preview.size.y)
	var normalized: Vector2 = (event.position-(preview.size-Vector2.ONE*side)*.5)/side
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(normalized):
		return
	var cell := Vector2i((normalized*data.config.size).floor())
	target = _camera_ground(cell)
	_update_camera()


func _camera_ground(cell: Vector2i) -> Vector3:
	var within := cell.clamp(Vector2i(24,24),Vector2i.ONE*(data.config.size-25))
	return Vector3(within.x,data.cell_height(WorldGrid.index(within,data.config.size)),within.y)


func _focus_start() -> void:
	if data!=null:
		target = _camera_ground(data.starting_site)
		zoom_index = 0
		_update_camera()


func _update_camera() -> void:
	var span: float = WORLD_ZOOM[zoom_index]
	_frame_orthographic_camera(span,maxf(120.0,span*.79))
	terrain_camera.position = target


func _unhandled_input(event: InputEvent) -> void:
	if not world_input_enabled or not ready_to_view or capture or benchmark or busy:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			zoom_index = maxi(0,zoom_index-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom_index = mini(WORLD_ZOOM.size()-1,zoom_index+1)
		else:
			return
		_update_camera()


func _process(delta: float) -> void:
	if not world_input_enabled or not ready_to_view or capture or benchmark or busy or seed_field.has_focus():
		return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if direction.length_squared()==0.0:
		return
	var ground := camera_basis*Vector3(direction.x,0,direction.y)
	ground.y = 0.0
	var next := target + ground.normalized()*delta*maxf(25.0,camera.size*.48)
	var x := clampf(next.x,24.0,data.config.size-25.0)
	var z := clampf(next.z,24.0,data.config.size-25.0)
	var cell := WorldGrid.cell_at(Vector3(x,0,z))
	target = Vector3(x,lerpf(target.y,data.cell_height(WorldGrid.index(cell,data.config.size)),minf(delta*6.0,1.0)),z)
	_update_camera()


func _capture_worlds() -> void:
	world_view.size = Vector2i(1920,1080)
	_fit_view()
	toolbar.hide()
	preview_panel.hide()
	var start := target
	zoom_index = 0
	_update_camera()
	await _save_frame(P02_EVIDENCE+"/jhupro-before.png")
	_swap_model()
	await _save_frame(P02_EVIDENCE+"/jhupro-after.png")
	_swap_model()
	await _save_frame(P02_EVIDENCE+"/starting-location.png")
	toolbar.show()
	for mode in range(1,WorldOverlays.MODES.size()):
		overlay_select.select(mode+1)
		_on_overlay(mode+1)
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var filename := "%s/overlay-%s.png" % [P02_EVIDENCE,WorldOverlays.MODES[mode].to_lower().replace(" ","-")]
		print(filename," -> ",error_string(image.save_png(filename)))
	toolbar.hide()
	preview_panel.hide()
	for chosen_seed in [data.config.seed,42,20261128]:
		if chosen_seed!=data.config.seed:
			var settings := WorldConfig.from_snapshot(default_config.snapshot())
			settings.seed = chosen_seed
			_write_settings(settings)
			if not await _generate(settings):
				printerr("Evidence generation failed for ",chosen_seed)
				continue
		preview_panel.hide()
		target = _camera_ground(Vector2i(256,256))
		zoom_index = 3
		_update_camera()
		await _save_frame("%s/seed-%d.png" % [P02_EVIDENCE,chosen_seed])
	start = _camera_ground(data.starting_site)
	var frames := "res://.local/p02-pan"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frames))
	world_view.size = Vector2i(960,540)
	var snap_error := 0.0
	for frame in 84:
		zoom_index = 1 if frame<28 else 2 if frame<56 else 1
		target = start+Vector3(frame*.35-10.0,0,sin(frame*.07)*12.0)
		_update_camera()
		var plane := camera_basis.inverse()*camera.position
		var pixels := Vector2(plane.x,plane.y)/(camera.size/world_view.size.y)
		var error := (pixels-pixels.round()).abs()
		snap_error = maxf(snap_error,maxf(error.x,error.y))
		await _save_frame("%s/frame-%03d.png" % [frames,frame])
	print("P02 capture complete. 84 frames, maximum camera-plane snap error %.6f px." % snap_error)


