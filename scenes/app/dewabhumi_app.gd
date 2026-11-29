extends Control

const DEMO_SCENE := preload("res://scenes/simulation/settlement_demo.tscn")

var demo: Node3D
var hud: GameplayHUD
var audio_manager: AudioManager
var ui_layer: CanvasLayer
var main_menu: PanelContainer
var new_panel: PanelContainer
var load_panel: PanelContainer
var settings_panel: PanelContainer
var pause_panel: PanelContainer
var loading_panel: PanelContainer
var help_panel: PanelContainer
var credits_panel: PanelContainer

var continue_btn: Button
var loading_label: Label
var seed_input: LineEdit
var name_input: LineEdit
var diff_option: OptionButton
var roughness_spin: SpinBox
var forest_spin: SpinBox
var water_spin: SpinBox
var fertility_spin: SpinBox
var slot_list: ItemList
var save_name_input: LineEdit
var slot_info_label: Label
var settings_data: Dictionary = {}
var is_in_game := false


func _ready() -> void:
	get_window().min_size = Vector2i(1600,900)
	settings_data = SettingsManager.load_settings()
	SettingsManager.apply(settings_data)
	demo = DEMO_SCENE.instantiate() as Node3D
	demo.set_player_ui_mode(true)
	add_child(demo)

	audio_manager = AudioManager.new()
	add_child(audio_manager)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	hud = GameplayHUD.new()
	hud.audio_manager = audio_manager
	hud.setup(demo)
	hud.hide()
	hud.pause_menu_requested.connect(_open_pause)
	hud.help_requested.connect(func() -> void: _show_only(help_panel))
	ui_layer.add_child(hud)

	_build_main_menu()
	_build_new_settlement()
	_build_loading()
	_build_pause_menu()
	_build_save_load()
	_build_settings()
	_build_help()
	_build_credits()
	_show_only(main_menu)
	_refresh_continue()

	var args := OS.get_cmdline_user_args()
	if args.has("--capture-art01c"):
		await get_tree().process_frame
		await preload("res://scenes/app/valley_capture.gd").new().capture(self,args[-2],args[-1])
		get_tree().quit()
	elif args.has("--observe-cattle"):
		await get_tree().process_frame
		var observed := await preload("res://scenes/app/cattle_observation.gd").new().observe(self,args[-1])
		get_tree().quit(int(not observed))
	elif args.has("--capture-p06"):
		await get_tree().process_frame
		await _capture_p06()
		get_tree().quit()
	elif args.has("--benchmark-p06"):
		await get_tree().process_frame
		await _benchmark_p06()
		get_tree().quit()


func _process(delta: float) -> void:
	if is_in_game and demo!=null and demo.simulation!=null and audio_manager!=null:
		audio_manager.update_simulation_audio(delta,demo.simulation,demo.target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_in_game:
		if demo!=null and not demo.tool_id.is_empty():
			demo._choose("")
			return
		if pause_panel.visible:
			_resume_game()
		else:
			_open_pause()


func _show_only(target: Control) -> void:
	for p: Control in [main_menu,new_panel,load_panel,settings_panel,pause_panel,loading_panel,help_panel,credits_panel]:
		if is_instance_valid(p):
			p.visible = (p==target)
	hud.visible = is_in_game and target==null
	demo.world_input_enabled = hud.visible
	if not hud.visible:
		demo.pressed = false


func _refresh_continue() -> void:
	var latest := SaveSlotManager.latest_valid_save()
	continue_btn.disabled = latest.is_empty()


func _build_main_menu() -> void:
	main_menu = _centered_panel(360,400)
	var col := VBoxContainer.new()
	main_menu.add_child(col)
	var title := Label.new()
	title.text = "DEWABHUMI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",DewabhumiTheme.ACCENT)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Pastoral Settlement Strategy · P06"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color",DewabhumiTheme.TEXT_SECONDARY)
	col.add_child(sub)
	continue_btn = _btn(col,"Continue",_on_continue)
	_btn(col,"New Settlement",func() -> void: _show_only(new_panel))
	_btn(col,"Load Settlement",func() -> void:
		_refresh_slots()
		_show_only(load_panel))
	_btn(col,"Settings",func() -> void: _show_only(settings_panel))
	_btn(col,"Credits",func() -> void: _show_only(credits_panel))
	_btn(col,"Exit",func() -> void: get_tree().quit())


func _build_new_settlement() -> void:
	new_panel = _centered_panel(460,480)
	var col := VBoxContainer.new()
	new_panel.add_child(col)
	_heading(col,"New Settlement Configuration")
	name_input = _labeled_edit(col,"Settlement Name","Dewabhumi")
	var seed_row := HBoxContainer.new()
	col.add_child(seed_row)
	seed_input = _labeled_edit(seed_row,"World Seed","14791")
	_btn(seed_row,"Random",func() -> void: seed_input.text = str(randi_range(1,999999)))
	diff_option = OptionButton.new()
	for p: String in DifficultyConfig.preset_names():
		diff_option.add_item(p)
	diff_option.select(1)
	col.add_child(diff_option)
	roughness_spin = _labeled_spin(col,"Terrain Variation",0.52)
	forest_spin = _labeled_spin(col,"Forest Density",0.57)
	water_spin = _labeled_spin(col,"Water Availability",0.34)
	fertility_spin = _labeled_spin(col,"Soil Fertility",0.60)
	var row := HBoxContainer.new()
	col.add_child(row)
	_btn(row,"Start Settlement",_on_start_settlement)
	_btn(row,"Back",func() -> void: _show_only(main_menu))


func _build_loading() -> void:
	loading_panel = _centered_panel(400,160)
	var col := VBoxContainer.new()
	loading_panel.add_child(col)
	_heading(col,"Generating Settlement")
	loading_label = Label.new()
	loading_label.text = "Preparing terrain..."
	col.add_child(loading_label)


func _build_pause_menu() -> void:
	pause_panel = _centered_panel(320,360)
	var col := VBoxContainer.new()
	pause_panel.add_child(col)
	_heading(col,"Paused")
	_btn(col,"Resume",_resume_game)
	_btn(col,"Save / Load",func() -> void:
		_refresh_slots()
		_show_only(load_panel))
	_btn(col,"Settings",func() -> void: _show_only(settings_panel))
	_btn(col,"Help & Tutorial",func() -> void: _show_only(help_panel))
	_btn(col,"Main Menu",func() -> void:
		is_in_game = false
		_refresh_continue()
		_show_only(main_menu))
	_btn(col,"Exit",func() -> void: get_tree().quit())


func _build_save_load() -> void:
	load_panel = _centered_panel(520,460)
	var col := VBoxContainer.new()
	load_panel.add_child(col)
	_heading(col,"Save & Load Settlement")
	save_name_input = _labeled_edit(col,"Save Slot Name","settlement_01")
	slot_list = ItemList.new()
	slot_list.custom_minimum_size = Vector2(480,210)
	slot_list.item_selected.connect(func(idx: int) -> void:
		var meta: Dictionary = slot_list.get_item_metadata(idx)
		slot_info_label.text = "%s · Seed %d · Pop %d · %s · %s" % [
			str(meta.get("settlement_name","")),int(meta.get("seed",0)),int(meta.get("population",0)),
			str(meta.get("stage","")),str(meta.get("in_game_date",""))])
	col.add_child(slot_list)
	slot_info_label = Label.new()
	slot_info_label.text = "Select a save slot."
	col.add_child(slot_info_label)
	var row := HBoxContainer.new()
	col.add_child(row)
	_btn(row,"Save Here",func() -> void:
		if is_in_game and demo.simulation!=null:
			var res := SaveSlotManager.save_slot(save_name_input.text,demo.data,demo.simulation)
			slot_info_label.text = "Saved!" if res.ok else str(res.get("error","Failed"))
			_refresh_slots())
	_btn(row,"Load Selected",_on_load_selected)
	_btn(row,"Delete",func() -> void:
		var sel := slot_list.get_selected_items()
		if not sel.is_empty():
			var meta: Dictionary = slot_list.get_item_metadata(sel[0])
			SaveSlotManager.delete_slot(str(meta.path))
			_refresh_slots())
	_btn(row,"Back",func() -> void: _show_only(pause_panel if is_in_game else main_menu))


func _build_settings() -> void:
	settings_panel = _centered_panel(440,500)
	var col := VBoxContainer.new()
	settings_panel.add_child(col)
	_heading(col,"Settings")
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.button_pressed = bool(settings_data.display.fullscreen)
	col.add_child(fs)
	var vs := CheckButton.new()
	vs.text = "VSync"
	vs.button_pressed = bool(settings_data.display.vsync)
	col.add_child(vs)
	var scale_row := HBoxContainer.new()
	col.add_child(scale_row)
	var scale_label := Label.new()
	scale_label.text = "UI Scale"
	scale_label.size_flags_horizontal = SIZE_EXPAND_FILL
	scale_row.add_child(scale_label)
	var scale_slider := HSlider.new()
	scale_slider.min_value = 85
	scale_slider.max_value = 150
	scale_slider.step = 5
	scale_slider.value = float(settings_data.display.get("ui_scale",1.0))*100.0
	scale_slider.custom_minimum_size = Vector2(160,24)
	scale_row.add_child(scale_slider)
	var scale_value := Label.new()
	scale_value.text = "%d%%" % int(scale_slider.value)
	scale_slider.value_changed.connect(func(v: float) -> void: scale_value.text = "%d%%" % int(v))
	scale_row.add_child(scale_value)
	var sens := _labeled_spin(col,"Camera Sensitivity",float(settings_data.controls.camera_sensitivity))
	var m_vol := _labeled_spin(col,"Master Volume",float(settings_data.audio.master))
	var row := HBoxContainer.new()
	col.add_child(row)
	_btn(row,"Save Settings",func() -> void:
		settings_data.display.fullscreen = fs.button_pressed
		settings_data.display.vsync = vs.button_pressed
		settings_data.controls.camera_sensitivity = sens.value
		settings_data.audio.master = m_vol.value
		settings_data.display.ui_scale = scale_slider.value/100.0
		SettingsManager.save_settings(settings_data)
		SettingsManager.apply(settings_data)
		_show_only(pause_panel if is_in_game else main_menu))
	_btn(row,"Back",func() -> void: _show_only(pause_panel if is_in_game else main_menu))


func _build_help() -> void:
	help_panel = _centered_panel(480,380)
	var col := VBoxContainer.new()
	help_panel.add_child(col)
	_heading(col,"Help & Controls")
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = "Camera: WASD to pan · Scroll to zoom · Click minimap to jump.\nConstruction: Choose category -> click building -> R to rotate -> Left-click to place · Esc cancels.\nFields & Pastures: Click corners then press Enter. Select a field to assign Millet, Rice, or Barley.\nGoal: House villagers, produce renewable food, and advance through the 4 settlement stages."
	col.add_child(lbl)
	_btn(col,"Restart Tutorial",func() -> void:
		if demo!=null and demo.simulation!=null:
			TutorialManager.restart(demo.simulation)
		_show_only(null if is_in_game else main_menu))
	_btn(col,"Close",func() -> void: _show_only(null if is_in_game else main_menu))


func _build_credits() -> void:
	credits_panel = _centered_panel(420,300)
	var col := VBoxContainer.new()
	credits_panel.add_child(col)
	_heading(col,"Credits")
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = "Dewabhumi — Nepal-inspired pastoral settlement strategy game.\nBuilt with Godot 4.6.3, Terrain3D, and Waterways.\nAll production values and stages are provisional gameplay designs."
	col.add_child(lbl)
	_btn(col,"Back",func() -> void: _show_only(main_menu))


func _on_continue() -> void:
	var path := SaveSlotManager.latest_valid_save()
	if path.is_empty():
		return
	var loaded := WorldSerializer.new().load_world(path)
	if loaded==null:
		return
	await demo._present(loaded)
	is_in_game = true
	_show_only(null)


func _on_start_settlement() -> void:
	_show_only(loading_panel)
	var stages := ["Preparing terrain...","Generating waterways...","Distributing vegetation...","Evaluating resources...","Preparing settlement...","Initializing simulation..."]
	for s: String in stages:
		loading_label.text = s
		await get_tree().process_frame
	var cfg := WorldConfig.new()
	cfg.seed = int(seed_input.text) if seed_input.text.is_valid_int() else 14791
	cfg.roughness = float(roughness_spin.value)
	cfg.forest_coverage = float(forest_spin.value)
	cfg.water_coverage = float(water_spin.value)
	cfg.fertility = float(fertility_spin.value)
	var diff := DifficultyConfig.get_preset(diff_option.get_item_text(diff_option.selected))
	var ok: bool = await demo.start_new_settlement(cfg,name_input.text,diff)
	if ok:
		is_in_game = true
		_show_only(null)
	else:
		_show_only(main_menu)


func _on_load_selected() -> void:
	var sel := slot_list.get_selected_items()
	if sel.is_empty():
		return
	var meta: Dictionary = slot_list.get_item_metadata(sel[0])
	var ser := WorldSerializer.new()
	var loaded := ser.load_world(str(meta.path))
	if loaded==null:
		slot_info_label.text = "Invalid save: %s" % ser.error
		return
	await demo._present(loaded)
	is_in_game = true
	_show_only(null)


func _refresh_slots() -> void:
	slot_list.clear()
	for meta: Dictionary in SaveSlotManager.list_slots():
		var idx := slot_list.add_item("%s (%s · Pop %d)" % [str(meta.settlement_name),str(meta.in_game_date),int(meta.population)])
		slot_list.set_item_metadata(idx,meta)


func _open_pause() -> void:
	if demo.simulation!=null:
		demo.simulation.clock.speed = 0
	_show_only(pause_panel)


func _resume_game() -> void:
	if demo.simulation!=null:
		demo.simulation.clock.speed = 1
	_show_only(null)


func _centered_panel(w: int, h: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.offset_left = -w/2
	p.offset_right = w/2
	p.offset_top = -h/2
	p.offset_bottom = h/2
	ui_layer.add_child(p)
	return p


func _heading(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",18)
	l.add_theme_color_override("font_color",DewabhumiTheme.ACCENT)
	parent.add_child(l)


func _btn(parent: Control, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(fn)
	parent.add_child(b)
	return b


func _labeled_edit(parent: Control, label: String, default_val: String) -> LineEdit:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	var e := LineEdit.new()
	e.text = default_val
	e.custom_minimum_size.x = 160
	row.add_child(e)
	return e


func _labeled_spin(parent: Control, label: String, default_val: float) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	var s := SpinBox.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = default_val
	row.add_child(s)
	return s


func _capture_p06() -> void:
	while demo.busy:
		await get_tree().process_frame
	var out_dir := "res://docs/evidence/P06"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	await _snap(out_dir+"/01-main-menu.png")
	_show_only(new_panel)
	await _snap(out_dir+"/02-new-settlement.png")
	await _on_start_settlement()
	await _snap(out_dir+"/03-gameplay-hud.png")
	# Place buildings, field, pasture and run simulation to reach Pastoral Hamlet & growth
	var sim: SettlementSimulation = demo.simulation
	var j := P03Fixtures.find_site(sim.world,"jhupro",sim.world.starting_site+Vector2i(14,8))
	if j.x>=0:
		sim.construction.build("jhupro",j,0)
	var gr := P03Fixtures.find_site(sim.world,"granary",sim.world.starting_site+Vector2i(10,-6))
	if gr.x>=0:
		sim.construction.build("granary",gr,0)
	var fp := P03Fixtures.plan_near(sim.construction,"field",sim.world.starting_site+Vector2i(10,14))
	if fp.ok:
		AgricultureManager.assign_crop(sim,fp.id,"millet")
		demo.construction_view.render(fp.id)
	var pp := P03Fixtures.plan_near(sim.construction,"enclosure",sim.world.starting_site+Vector2i(-14,10))
	if pp.ok:
		demo.construction_view.render(pp.id)
	for tick_i in 500:
		sim.requests_left = 10
		sim.tick()
	hud._refresh_top()
	hud._refresh_inspector()
	hud._refresh_notifications()
	hud._refresh_minimap(true)
	hud.management_window.show()
	hud._refresh_management()
	await _snap(out_dir+"/04-settlement-management.png")
	hud.management_window.hide()
	SaveSlotManager.save_slot("p06_demo",demo.data,sim)
	_open_pause()
	await _snap(out_dir+"/05-pause-menu.png")
	_refresh_slots()
	_show_only(load_panel)
	await _snap(out_dir+"/06-save-load.png")
	_show_only(settings_panel)
	await _snap(out_dir+"/07-settings.png")
	_resume_game()
	print("P06_CAPTURE stage=%s pop=%d edible=%d conserved=%s" % [
		str(SettlementProgression.current_stage(sim).name),sim.state.people.size(),
		FoodStorageSystem.total_edible(sim),str(sim.conservation().values().all(func(v: int) -> bool: return v==0))])


func _benchmark_p06() -> void:
	while demo.busy:
		await get_tree().process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_input.text = arg.get_slice("=",1)
	await _on_start_settlement()
	hud.show()
	await P051Evidence.new(demo).measure(demo.scenario_cattle)


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	demo.get_viewport().get_texture().get_image().save_png(path)
