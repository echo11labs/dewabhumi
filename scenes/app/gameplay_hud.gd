class_name GameplayHUD
extends Control

signal pause_menu_requested
signal save_requested
signal load_requested
signal help_requested

const CATEGORIES := [
	{"id":"housing","label":"Housing"},
	{"id":"production","label":"Gathering & Craft"},
	{"id":"agriculture","label":"Agriculture"},
	{"id":"livestock","label":"Livestock"},
	{"id":"storage","label":"Storage"},
	{"id":"infrastructure","label":"Infrastructure"},
]

var demo: Node3D
var audio_manager: AudioManager
var top_label: Label
var speed_buttons: Array[Button] = []
var active_cat := "housing"
var catalogue_row: HBoxContainer
var tool_status: Label
var inspector_title: Label
var inspector_body: Label
var inspector_actions: HBoxContainer
var notif_label: Label
var notif_panel: PanelContainer
var tutorial_panel: PanelContainer
var tutorial_label: Label
var minimap_rect: TextureRect
var minimap_marker: ColorRect
var overlay_picker: OptionButton
var overlay_legend: Label
var management_window: PanelContainer
var management_tabs: TabContainer
var management_labels: Dictionary = {}
var refresh_timer := 0.0
var management_timer := 0.0
var minimap_timer := 0.0
var inspector_key := ""
var minimap_overlay: MinimapOverlay
var cached_minimap_seed := -999999


func setup(settlement_demo: Node3D) -> void:
	demo = settlement_demo
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_build_top_bar()
	_build_bottom_toolbar()
	demo.placement_feedback.connect(func(message: String) -> void: tool_status.text = message)
	_build_right_inspector()
	_build_minimap()
	_build_notifications()
	_build_tutorial_banner()
	_build_management_window()


func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	bar.offset_bottom = 46
	add_child(bar)
	var row := HBoxContainer.new()
	bar.add_child(row)
	top_label = Label.new()
	top_label.size_flags_horizontal = SIZE_EXPAND_FILL
	top_label.text = "Dewabhumi · Loading..."
	row.add_child(top_label)
	for s: int in SettlementClock.SPEEDS:
		var b := Button.new()
		b.text = "Pause" if s==0 else "%d×" % s
		b.pressed.connect(func() -> void: _set_speed(s))
		row.add_child(b)
		speed_buttons.append(b)
	var mgmt_btn := Button.new()
	mgmt_btn.text = "Settlement"
	mgmt_btn.pressed.connect(func() -> void:
		management_window.visible = not management_window.visible
		if management_window.visible:
			_refresh_management())
	row.add_child(mgmt_btn)
	var menu_btn := Button.new()
	menu_btn.text = "Menu"
	menu_btn.pressed.connect(func() -> void: pause_menu_requested.emit())
	row.add_child(menu_btn)


func _set_speed(speed: int) -> void:
	if demo==null or demo.simulation==null:
		return
	demo.simulation.clock.speed = speed
	demo.simulation.state.speed = speed
	_refresh_top()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or demo==null or demo.simulation==null:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_SPACE:
			_set_speed(0 if demo.simulation.clock.speed!=0 else 1)
		KEY_1:
			_set_speed(1)
		KEY_2:
			_set_speed(2)
		KEY_3:
			_set_speed(4)


func _build_bottom_toolbar() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	panel.offset_left = 12
	panel.offset_bottom = -12
	panel.offset_top = -148
	panel.offset_right = 760
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var cat_row := HBoxContainer.new()
	col.add_child(cat_row)
	for cat: Dictionary in CATEGORIES:
		var b := Button.new()
		b.text = str(cat.label)
		b.pressed.connect(func() -> void:
			active_cat = str(cat.id)
			_rebuild_catalogue())
		cat_row.add_child(b)
	var rotate_btn := Button.new()
	rotate_btn.text = "Rotate (R)"
	rotate_btn.pressed.connect(func() -> void:
		if demo!=null:
			demo._rotate())
	cat_row.add_child(rotate_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(func() -> void:
		if demo!=null:
			demo._choose(""))
	cat_row.add_child(cancel_btn)
	catalogue_row = HBoxContainer.new()
	col.add_child(catalogue_row)
	tool_status = Label.new()
	tool_status.add_theme_color_override("font_color",DewabhumiTheme.TEXT_SECONDARY)
	tool_status.text = "Select a category and building to place."
	col.add_child(tool_status)


func _build_right_inspector() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	panel.offset_left = -360
	panel.offset_right = -12
	panel.offset_top = 56
	panel.offset_bottom = 350
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	inspector_title = Label.new()
	inspector_title.add_theme_color_override("font_color",DewabhumiTheme.ACCENT)
	inspector_title.text = "Inspector"
	col.add_child(inspector_title)
	inspector_body = Label.new()
	inspector_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector_body.size_flags_vertical = SIZE_EXPAND_FILL
	inspector_body.text = "Click a villager, animal, field, pasture, or building."
	col.add_child(inspector_body)
	inspector_actions = HBoxContainer.new()
	col.add_child(inspector_actions)


func _build_minimap() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	panel.offset_left = -250
	panel.offset_right = -12
	panel.offset_top = -270
	panel.offset_bottom = -12
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	overlay_picker = OptionButton.new()
	for mode: String in WorldOverlays.MODES:
		overlay_picker.add_item(mode)
	overlay_picker.item_selected.connect(func(idx: int) -> void:
		_refresh_minimap(true)
		if demo!=null and demo.has_method("_on_overlay"):
			demo.overlay_select.select(idx+1)
			demo._on_overlay(idx+1))
	top.add_child(overlay_picker)
	var home_btn := Button.new()
	home_btn.text = "Home"
	home_btn.pressed.connect(func() -> void:
		if demo!=null and demo.has_method("_focus_start"):
			demo._focus_start())
	top.add_child(home_btn)
	minimap_rect = TextureRect.new()
	minimap_rect.custom_minimum_size = Vector2(216,170)
	minimap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	minimap_rect.gui_input.connect(_on_minimap_input)
	col.add_child(minimap_rect)
	minimap_marker = ColorRect.new()
	minimap_marker.color = Color(DewabhumiTheme.ACCENT,0.85)
	minimap_marker.custom_minimum_size = Vector2(8,8)
	minimap_marker.size = Vector2(8,8)
	minimap_marker.mouse_filter = MOUSE_FILTER_IGNORE
	minimap_rect.add_child(minimap_marker)
	minimap_overlay = MinimapOverlay.new()
	minimap_rect.add_child(minimap_overlay)
	overlay_legend = Label.new()
	overlay_legend.add_theme_color_override("font_color",DewabhumiTheme.TEXT_SECONDARY)
	overlay_legend.text = "Click minimap to pan camera"
	col.add_child(overlay_legend)


func _build_notifications() -> void:
	notif_panel = PanelContainer.new()
	notif_panel.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	notif_panel.offset_left = 12
	notif_panel.offset_top = 56
	notif_panel.offset_right = 380
	notif_panel.offset_bottom = 162
	add_child(notif_panel)
	var col := VBoxContainer.new()
	notif_panel.add_child(col)
	var hdr := Label.new()
	hdr.text = "Notifications"
	hdr.add_theme_color_override("font_color",DewabhumiTheme.ACCENT)
	col.add_child(hdr)
	notif_label = Label.new()
	notif_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notif_label.text = "No active alerts."
	col.add_child(notif_label)


func _build_tutorial_banner() -> void:
	tutorial_panel = PanelContainer.new()
	tutorial_panel.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	tutorial_panel.offset_left = 12
	tutorial_panel.offset_top = 172
	tutorial_panel.offset_right = 380
	tutorial_panel.offset_bottom = 272
	add_child(tutorial_panel)
	var col := VBoxContainer.new()
	tutorial_panel.add_child(col)
	tutorial_label = Label.new()
	tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tutorial_label)
	var row := HBoxContainer.new()
	col.add_child(row)
	var skip_btn := Button.new()
	skip_btn.text = "Skip Tutorial"
	skip_btn.pressed.connect(func() -> void:
		if demo!=null and demo.simulation!=null:
			TutorialManager.skip(demo.simulation)
			tutorial_panel.hide())
	row.add_child(skip_btn)
	var help_btn := Button.new()
	help_btn.text = "Help"
	help_btn.pressed.connect(func() -> void: help_requested.emit())
	row.add_child(help_btn)


func _build_management_window() -> void:
	management_window = PanelContainer.new()
	management_window.set_anchors_and_offsets_preset(PRESET_CENTER)
	management_window.custom_minimum_size = Vector2(760,460)
	management_window.offset_left = -380
	management_window.offset_right = 380
	management_window.offset_top = -230
	management_window.offset_bottom = 230
	management_window.hide()
	add_child(management_window)
	var col := VBoxContainer.new()
	management_window.add_child(col)
	var hdr := HBoxContainer.new()
	col.add_child(hdr)
	var title := Label.new()
	title.text = "Settlement Management"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",DewabhumiTheme.ACCENT)
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(func() -> void: management_window.hide())
	hdr.add_child(close_btn)
	management_tabs = TabContainer.new()
	management_tabs.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(management_tabs)
	for tab_name: String in ["Overview","Population","Households","Employment","Economy","Agriculture","Livestock","Construction","Progression"]:
		var scroll := ScrollContainer.new()
		scroll.name = tab_name
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.add_child(lbl)
		management_tabs.add_child(scroll)
		management_labels[tab_name] = lbl


func _process(delta: float) -> void:
	if not visible or demo==null or demo.simulation==null:
		return
	refresh_timer -= delta
	if refresh_timer<=0.0:
		refresh_timer = 0.25
		_refresh_top()
		_refresh_inspector()
		_refresh_notifications()
		_refresh_tutorial()
		if management_window.visible:
			management_timer -= delta
			if management_timer<=0.0:
				management_timer = 1.0
				_refresh_management()
		if catalogue_row.get_child_count()==0:
			_rebuild_catalogue()
	minimap_timer -= delta
	if minimap_timer<=0.0:
		minimap_timer = 0.75
		_refresh_minimap(false)


func _refresh_top() -> void:
	var sim: SettlementSimulation = demo.simulation
	var st := sim.state
	var stage := SettlementProgression.current_stage(sim)
	var housed := 0
	for villager: Dictionary in st.people.values():
		housed += int(not str(villager.get("home","")).is_empty())
	var housing := 0
	for e: Dictionary in sim.world.edits.entities.values():
		if e.get("stage",0)==4 and AssetRegistry.building(str(e.definition)).get("category")=="housing":
			housing += int(AssetRegistry.building(str(e.definition)).get("capacity",0))
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	var cal := SeasonalCalendar.format_date(st.calendar)
	top_label.text = "%s (%s) · Pop %d (Avail %d, Housed %d/%d) · Food %d · Timber %d · Stone %d · Water %d · Cattle %d · %s · %d×" % [
		str(st.get("settlement_name","Dewabhumi")),str(stage.name),
		st.people.size(),st.people.size()-st.jobs.size(),housed,housing,
		int(analysis.total_edible),sim.stock("timber"),sim.stock("stone"),sim.stock("water"),
		st.animals.size(),cal,sim.clock.speed]
	for i in speed_buttons.size():
		speed_buttons[i].disabled = sim.clock.speed==SettlementClock.SPEEDS[i]


func _rebuild_catalogue() -> void:
	for c in catalogue_row.get_children():
		catalogue_row.remove_child(c)
		c.queue_free()
	if demo==null or demo.simulation==null:
		return
	var sim: SettlementSimulation = demo.simulation
	for id: String in AssetRegistry.catalogue_ids():
		var spec := AssetRegistry.building(id)
		if str(spec.get("category",""))!=active_cat:
			continue
		var unlocked := SettlementProgression.is_unlocked(sim,id)
		var b := Button.new()
		b.text = str(spec.name) if unlocked else "%s (Locked)" % str(spec.name)
		if demo.thumbnails.has(id):
			b.icon = demo.thumbnails[id]
		b.tooltip_text = "%s\nCost: %s · Footprint: %s\n%s" % [
			str(spec.name),str(spec.requirements),str(spec.footprint),
			"Click to place" if unlocked else SettlementProgression.unlock_requirement_text(id)]
		b.disabled = not unlocked
		b.pressed.connect(func() -> void:
			if audio_manager!=null:
				audio_manager.play_ui("click")
			demo._choose(id))
		catalogue_row.add_child(b)


func _inspector_key(sim: SettlementSimulation) -> String:
	if not demo.inspect_worker.is_empty() and sim.state.people.has(demo.inspect_worker):
		return "worker:"+demo.inspect_worker
	if not demo.inspect_animal.is_empty() and sim.state.animals.has(demo.inspect_animal):
		return "animal:"+demo.inspect_animal
	if sim.state.fields.has(demo.selected_id):
		return "field:"+demo.selected_id
	if sim.state.pastures.has(demo.selected_id):
		return "pasture:"+demo.selected_id
	if sim.world.edits.entities.has(demo.selected_id):
		return "building:"+demo.selected_id
	return "none"


func _refresh_inspector() -> void:
	var sim: SettlementSimulation = demo.simulation
	var key := _inspector_key(sim)
	var rebuild := key!=inspector_key
	if rebuild:
		inspector_key = key
		for c in inspector_actions.get_children():
			inspector_actions.remove_child(c)
			c.queue_free()
	if not demo.inspect_worker.is_empty() and sim.state.people.has(demo.inspect_worker):
		var w: Dictionary = sim.state.people[demo.inspect_worker]
		var job: Dictionary = sim.state.jobs.get(w.job,{})
		inspector_title.text = "Villager: %s" % str(w.name)
		inspector_body.text = "Household: %s · Age %d\nActivity: %s · Job: %s\nDestination: %s · Carry: %s\nHunger %.0f · Thirst %.0f · Energy %.0f · Health %.0f\n%s" % [
			str(w.household),int(w.age),str(w.activity),str(job.get("type","unassigned")),
			str(job.get("destination","—")),str(sim.state.inventories[w.id].stock),
			float(w.hunger),float(w.thirst),float(w.energy),float(w.health),str(w.reason)]
		if rebuild:
			_add_action("Focus",func() -> void:
				demo.target = demo._camera_ground(Vector2i(Vector2(w.position)))
				demo._update_camera())
	elif not demo.inspect_animal.is_empty() and sim.state.animals.has(demo.inspect_animal):
		var a: Dictionary = sim.state.animals[demo.inspect_animal]
		inspector_title.text = "Livestock: %s" % str(a.id)
		inspector_body.text = "%s (%s, %s)\nActivity: %s · Repro: %s · Lactating: %s\nHealth %.0f · Hunger %.0f · Thirst %.0f\nPasture: %s · Shelter: %s\nMilk ready %d · Manure ready %d" % [
			str(a.species).capitalize(),str(a.life_stage),str(a.sex),str(a.activity),
			str(a.reproductive_state),str(a.lactating),float(a.health),float(a.hunger),float(a.thirst),
			str(a.pasture_id) if not str(a.pasture_id).is_empty() else "Free",
			str(a.shelter_id) if not str(a.shelter_id).is_empty() else "None",
			int(a.milk_ready),int(a.manure_ready)]
	elif sim.state.fields.has(demo.selected_id):
		var f: Dictionary = sim.state.fields[demo.selected_id]
		inspector_title.text = "Agricultural Field"
		inspector_body.text = "Crop: %s · Stage: %s\nArea: %d cells · Fertility: %.0f%% · Moisture: %.0f%%\nSeeds: %d/%d · Expected Harvest: %d\nProblems: %s" % [
			str(f.crop_id) if not str(f.crop_id).is_empty() else "Unassigned",str(f.state),
			int(f.area),float(f.fertility)*100.0,float(f.moisture)*100.0,
			int(f.seeds_delivered),int(f.required_seeds),int(f.expected_yield),
			", ".join(f.get("problems",[])) if not f.get("problems",[]).is_empty() else "None"]
		if rebuild:
			for cid: String in CropDefinition.INITIAL_CROPS:
				_add_action(cid.capitalize(),func() -> void:
					AgricultureManager.assign_crop(sim,demo.selected_id,cid)
					TutorialManager.mark_action(sim,"assigned_crop"))
			_add_action("Fallow",func() -> void:
				AgricultureManager.set_fallow(sim,demo.selected_id,not bool(f.get("fallow_requested",false))))
	elif sim.state.pastures.has(demo.selected_id):
		var p: Dictionary = sim.state.pastures[demo.selected_id]
		inspector_title.text = "Pasture Enclosure"
		inspector_body.text = "Herd: %d / %d capacity\nGrazing: %.1f / %.1f (Regen %.2f)\nWater: %s\nStatus: %s" % [
			int(p.occupancy),int(p.recommended_capacity),float(p.grazing_biomass),float(p.max_biomass),
			float(p.regeneration_rate),"Freshwater" if bool(p.water_accessible) else "Trough (%d)" % int(p.water_stock),
			"WARNING: Overgrazed" if bool(p.overgrazed) else "Healthy"]
	elif sim.world.edits.entities.has(demo.selected_id):
		var e: Dictionary = sim.world.edits.entities[demo.selected_id]
		var def := AssetRegistry.building(str(e.definition))
		var site: Dictionary = sim.state.sites.get(demo.selected_id,{})
		inspector_title.text = str(def.name)
		inspector_body.text = "Stage: %s\nInventory: %s\nRequired: %s · Labor: %d\nWorkshop Workers: %d" % [
			ConstructionManager.STAGES[e.get("stage",4)],str(sim.state.inventories[demo.selected_id].stock),
			"Delivered" if site.get("materials_paid",false) else str(def.requirements),
			int(site.get("labor",0)),int(sim.state.employment.get(demo.selected_id,0))]
		if rebuild:
			_add_action("Demolish",func() -> void:
				if demo.construction.demolish(demo.selected_id,true):
					demo.selected_id = "")
	else:
		inspector_title.text = "Inspector"
		inspector_body.text = "Click a villager, animal, field, pasture, or building.\nOr open 'Settlement' for full overview."


func _add_action(label: String, fn: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.pressed.connect(fn)
	inspector_actions.add_child(b)


func _refresh_notifications() -> void:
	var hist: Array[Dictionary] = demo.simulation.notifications.history
	if hist.is_empty():
		notif_label.text = "No active alerts."
		return
	var lines: Array[String] = []
	for i in mini(3,hist.size()):
		lines.append("[%s] %s" % [str(hist[i].severity).to_upper(),str(hist[i].message)])
	notif_label.text = "\n".join(lines)


func _refresh_tutorial() -> void:
	var step := TutorialManager.current_step(demo.simulation)
	if step.is_empty():
		tutorial_panel.hide()
		return
	tutorial_panel.show()
	tutorial_label.text = "%s\n%s" % [str(step.title),str(step.prompt)]


func _refresh_minimap(force: bool) -> void:
	var sim: SettlementSimulation = demo.simulation
	if force or cached_minimap_seed!=sim.world.config.seed:
		cached_minimap_seed = sim.world.config.seed
		var mode: String = WorldOverlays.MODES[clampi(overlay_picker.selected,0,WorldOverlays.MODES.size()-1)]
		minimap_rect.texture = WorldOverlays.texture(sim.world,mode)
		overlay_legend.text = WorldOverlays.legend(mode)
	var world_size := float(sim.world.config.size)
	var rect_size := minimap_rect.size
	var draw_size := minf(rect_size.x,rect_size.y)
	var draw_offset := (rect_size-Vector2(draw_size,draw_size))*0.5
	var nx := clampf(demo.target.x/world_size,0.0,1.0)
	var nz := clampf(demo.target.z/world_size,0.0,1.0)
	minimap_marker.position = draw_offset+Vector2(nx*draw_size-4.0,nz*draw_size-4.0)
	_refresh_minimap_camera(draw_offset,draw_size,world_size)


func _refresh_minimap_camera(offset: Vector2, draw_size: float, world_size: float) -> void:
	if minimap_overlay==null or demo==null or demo.camera==null:
		return
	if demo.camera.projection!=Camera3D.PROJECTION_ORTHOGONAL or world_size<=0.0 or draw_size<=0.0:
		return
	var vp := get_viewport_rect().size
	var aspect := 1.0
	if vp.y>0.0:
		aspect = vp.x/vp.y
	var half := Vector2(demo.camera.size*aspect,demo.camera.size)*0.5/world_size
	var center := Vector2(demo.target.x,demo.target.z)/world_size
	minimap_overlay.set_view(Rect2(offset+(center-half)*draw_size,half*2.0*draw_size))


func _on_minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and demo!=null:
		var rel: Vector2 = (event as InputEventMouseButton).position/minimap_rect.size.max(Vector2.ONE)
		var size := float(demo.simulation.world.config.size)
		demo.target = demo._camera_ground(Vector2i(int(rel.x*size),int(rel.y*size)))
		demo._update_camera()


func _refresh_management() -> void:
	var sim: SettlementSimulation = demo.simulation
	var st := sim.state
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	var stage := SettlementProgression.current_stage(sim)
	management_labels["Overview"].text = "Settlement: %s\nStage: %s (%s)\nPopulation: %d · Herd: %d\nFood Risk: %s (~%.1f days)" % [
		str(st.get("settlement_name","Dewabhumi")),str(stage.name),str(stage.description),
		st.people.size(),st.animals.size(),str(analysis.risk_level),float(analysis.days_remaining)]
	var pop_lines: Array[String] = []
	for w: Dictionary in st.people.values():
		pop_lines.append("%s · %s · %s · Hunger %.0f Thirst %.0f" % [str(w.name),str(w.household),str(w.activity),float(w.hunger),float(w.thirst)])
	management_labels["Population"].text = "\n".join(pop_lines)
	var hh_lines: Array[String] = []
	for hid: String in st.households:
		var h: Dictionary = st.households[hid]
		hh_lines.append("%s · Members %d · Home: %s" % [hid,h.members.size(),str(h.home) if not str(h.home).is_empty() else "Camp"])
	management_labels["Households"].text = "\n".join(hh_lines)
	management_labels["Employment"].text = "Active Jobs: %d\nCompleted Jobs: %s\nWorkshop Slots: %s" % [st.jobs.size(),str(st.completed),str(st.employment)]
	management_labels["Economy"].text = "Edible Food: %d (Daily Use %.1f, ~%.1f days)\nReserves: %s\nProtected Seeds: %s\nProduced: %d · Spoiled: %d · Forecast Harvest: %d" % [
		int(analysis.total_edible),float(analysis.daily_consumption),float(analysis.days_remaining),
		str(analysis.reserves),str(analysis.seeds),int(analysis.recent_production),int(analysis.spoilage_losses),int(analysis.expected_upcoming_harvest)]
	var f_lines: Array[String] = []
	for fid: String in st.fields:
		var f: Dictionary = st.fields[fid]
		f_lines.append("%s · Crop %s · %s · Fert %.0f%% · Moist %.0f%% · Cycles %d" % [fid,str(f.crop_id),str(f.state),float(f.fertility)*100.0,float(f.moisture)*100.0,int(f.cycle_count)])
	management_labels["Agriculture"].text = "\n".join(f_lines) if not f_lines.is_empty() else "No fields designated."
	var a_lines: Array[String] = []
	for aid: String in st.animals:
		var a: Dictionary = st.animals[aid]
		a_lines.append("%s · %s (%s) · %s · Health %.0f" % [aid,str(a.life_stage),str(a.sex),str(a.activity),float(a.health)])
	management_labels["Livestock"].text = "\n".join(a_lines)
	var c_lines: Array[String] = []
	for eid: String in sim.world.edits.entities:
		var e: Dictionary = sim.world.edits.entities[eid]
		c_lines.append("%s · %s · %s" % [eid,str(e.definition),ConstructionManager.STAGES[e.get("stage",4)]])
	management_labels["Construction"].text = "\n".join(c_lines) if not c_lines.is_empty() else "No structures built."
	var obj_lines: Array[String] = ["Current Stage: %s" % str(stage.name),""]
	var done: Array = st.get("objectives",{}).get("completed",[])
	for o: Dictionary in ObjectiveTracker.OBJECTIVES:
		obj_lines.append("[%s] %s" % ["DONE" if str(o.id) in done else "OPEN",str(o.title)])
	management_labels["Progression"].text = "\n".join(obj_lines)
	TutorialManager.mark_action(sim,"food_overview")
