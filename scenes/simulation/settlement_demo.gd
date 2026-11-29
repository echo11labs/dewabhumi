extends "res://scenes/construction/construction_demo.gd"

const SAVE_P04 := "user://p04-settlement.world"
const SAVE_P05 := "user://p05-settlement.world"
var simulation: SettlementSimulation
var actors: SettlementActors
var economy: Label
var details: Label
var worker_picker: OptionButton
var timber_toggle: CheckButton
var worker_options: Dictionary = {}
var inspect_worker := ""
var inspect_animal := ""
var inspect_food := false
var field_controls: HBoxContainer
var refresh_in := 0.0
var scenario_headcount := 0
var scenario_cattle := 0
var player_ui_mode := false


func set_player_ui_mode(enabled: bool) -> void:
	player_ui_mode = enabled
	if is_instance_valid(toolbar):
		toolbar.visible = not enabled
	if is_instance_valid(preview_panel):
		preview_panel.visible = not enabled
	if is_instance_valid(panel_construction):
		panel_construction.visible = not enabled
	if is_instance_valid(economy) and economy.get_parent()!=null and economy.get_parent().get_parent()!=null:
		(economy.get_parent().get_parent() as Control).visible = not enabled


func _fit_view() -> void:
	if not player_ui_mode:
		super._fit_view()
		return
	var area := get_viewport().get_visible_rect().size
	var source := Vector2(world_view.size)
	var ratio := maxf(area.x/source.x,area.y/source.y)
	display.size = (source*ratio).ceil()
	display.position = ((area-display.size)*.5).floor()


func start_new_settlement(cfg: WorldConfig, settlement_name: String, diff: Dictionary) -> bool:
	var generated := WorldGenerator.new().generate(cfg)
	if not await _present(generated):
		return false
	if simulation!=null:
		simulation.state.settlement_name = settlement_name
		simulation.apply_difficulty(diff)
	return true


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--population="):
			scenario_headcount = clampi(int(arg.get_slice("=",1)),1,500)
		elif arg.begins_with("--cattle="):
			scenario_cattle = clampi(int(arg.get_slice("=",1)),0,200)
	await super._ready()
	if player_ui_mode:
		set_player_ui_mode(true)
	var args := OS.get_cmdline_user_args()
	if simulation!=null and args.has("--benchmark-p04"):
		await SettlementEvidence.new(self).measure()
		get_tree().quit()
	elif simulation!=null and args.has("--capture-p04"):
		var captured := await SettlementEvidence.new(self).capture()
		get_tree().quit(int(not captured))
	elif simulation!=null and args.has("--benchmark-p05"):
		await P05Evidence.new(self).measure(scenario_cattle)
		get_tree().quit()
	elif simulation!=null and args.has("--capture-p05"):
		var captured := await P05Evidence.new(self).capture()
		get_tree().quit(int(not captured))
	elif simulation!=null and args.has("--benchmark-p05-1"):
		await P051Evidence.new(self).measure(scenario_cattle)
		get_tree().quit()
	elif simulation!=null and args.has("--capture-p05-1"):
		var captured := await P051Evidence.new(self).capture()
		get_tree().quit(int(not captured))


func _world_debug_controls() -> bool:
	return _allow_manual_construction()


func _allow_manual_construction() -> bool:
	return OS.get_cmdline_user_args().has("--development")


func _add_starter_record(candidate: WorldData) -> void:
	if _allow_manual_construction():
		super._add_starter_record(candidate)


func _present(candidate: WorldData) -> bool:
	if not await super._present(candidate):
		return false
	simulation = SettlementSimulation.new(candidate,construction,scenario_headcount)
	var args := OS.get_cmdline_user_args()
	if args.has("--capture-p04") or args.has("--benchmark-p04") or args.has("--capture-p05") or args.has("--benchmark-p05") or args.has("--capture-p05-1") or args.has("--benchmark-p05-1"):
		simulation.clock.speed = 0
	simulation.resource_changed.connect(func(id: String) -> void:
		population.update_resource(id,data.resource_state(id).quantity))
	inspect_worker = ""
	if DisplayServer.get_name()=="headless":
		return true
	if player_ui_mode:
		set_player_ui_mode(true)
	timber_toggle.set_pressed_no_signal(simulation.state.gather.timber)
	worker_options.clear()
	worker_picker.clear()
	worker_picker.add_item("Select villager")
	for id: String in simulation.state.people:
		var index := worker_picker.item_count
		worker_picker.add_item(simulation.state.people[id].name)
		worker_picker.set_item_metadata(index,id)
		worker_options[id] = index
	if DisplayServer.get_name()!="headless":
		actors = SettlementActors.new()
		map_root.add_child(actors)
		actors.install(simulation,population.registry)
		var camp := (preload("res://assets/recovery/basket.glb") as PackedScene).instantiate() as Node3D
		map_root.add_child(camp)
		camp.position = construction_view.ground(Vector2(simulation.state.camp)+Vector2(.15,.15))
	overlay_select.select(0)
	_on_overlay(0)
	return true


func _make_panel() -> void:
	super._make_panel()
	var container := PanelContainer.new()
	toolbar.get_parent().add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	container.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	container.grow_vertical = Control.GROW_DIRECTION_BEGIN
	container.offset_left = -470
	container.offset_right = -12
	container.offset_top = -350
	container.offset_bottom = -12
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#24251eeb")
	panel_style.border_color = Color("#847159")
	panel_style.set_border_width_all(1)
	panel_style.content_margin_left = 10
	panel_style.content_margin_right = 10
	panel_style.content_margin_top = 8
	panel_style.content_margin_bottom = 8
	container.add_theme_stylebox_override("panel",panel_style)
	var column := VBoxContainer.new()
	container.add_child(column)
	economy = Label.new()
	economy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(economy)
	var speed_row := HBoxContainer.new()
	column.add_child(speed_row)
	for speed_value: int in SettlementClock.SPEEDS:
		_button(speed_row,"Pause" if speed_value==0 else "%d×" % speed_value,func() -> void:
			if simulation!=null:
				simulation.clock.speed = speed_value
				simulation.state.speed = speed_value)
	worker_picker = OptionButton.new()
	worker_picker.item_selected.connect(func(index: int) -> void:
		inspect_worker = str(worker_picker.get_item_metadata(index)) if index>0 else "")
	column.add_child(worker_picker)
	timber_toggle = CheckButton.new()
	timber_toggle.text = "Gather timber"
	timber_toggle.button_pressed = true
	timber_toggle.toggled.connect(func(enabled: bool) -> void:
		if simulation!=null:
			simulation.state.gather.timber = enabled)
	column.add_child(timber_toggle)
	var settings := HBoxContainer.new()
	column.add_child(settings)
	for kind: String in ["build","gather","haul"]:
		_button(settings,kind.capitalize(),func() -> void:
			if simulation!=null:
				simulation.state.priority[kind] = int(simulation.state.priority[kind])%3+1)
	_button(settings,"Workshop shift",_employment)
	_button(settings,"Food overview",func() -> void:
		inspect_food = not inspect_food
		_refresh())
	field_controls = HBoxContainer.new()
	column.add_child(field_controls)
	for crop_id: String in CropDefinition.INITIAL_CROPS:
		_button(field_controls,crop_id.capitalize(),func() -> void:
			if simulation!=null and simulation.state.fields.has(selected_id):
				AgricultureManager.assign_crop(simulation,selected_id,crop_id)
				_refresh())
	_button(field_controls,"Fallow",func() -> void:
		if simulation!=null and simulation.state.fields.has(selected_id):
			var cur := bool(simulation.state.fields[selected_id].get("fallow_requested",false))
			AgricultureManager.set_fallow(simulation,selected_id,not cur)
			_refresh())
	field_controls.hide()
	details = Label.new()
	details.custom_minimum_size.y = 95
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(details)


func _on_overlay(index: int) -> void:
	super._on_overlay(index)
	if is_instance_valid(preview_panel) and index>0:
		preview_panel.offset_bottom = -382
		preview_panel.offset_top = -730


func _process(delta: float) -> void:
	super._process(delta)
	if simulation==null or busy or not is_instance_valid(economy):
		return
	simulation.update(delta)
	if is_instance_valid(actors):
		actors.update(delta,target)
	refresh_in -= delta
	if refresh_in<=0:
		refresh_in = .35
		_refresh()


func _refresh() -> void:
	var state := simulation.state
	var population_count: int = state.people.size()
	var occupied := 0
	var housing := 0
	for worker: Dictionary in state.people.values():
		occupied += int(not worker.home.is_empty())
	for record: Dictionary in data.edits.entities.values():
		var spec := AssetRegistry.building(record.definition)
		if record.get("stage",4)==4 and spec.category=="housing":
			housing += int(spec.capacity)
	var analysis := FoodSustainabilityAnalyzer.analyze(simulation)
	var cal_str := SeasonalCalendar.format_date(state.calendar)
	var warning := ""
	if not analysis.warnings.is_empty():
		warning = " · "+str(analysis.warnings[0])
	if simulation.stock("water")<=population_count:
		warning += " · Water low"
	economy.text = "%s · %d×%s\nPeople %d (Avail %d, Housed %d/%d) · Herd %d (%d lactating)\nEdible Food %d (~%.1f d, %s) · Seeds %d · Manure %d\nWater %d · Timber %d · Stone %d · Clay %d" % [
		cal_str,simulation.clock.speed,warning,
		population_count,population_count-state.jobs.size(),occupied,housing,
		int(analysis.herd_size),int(analysis.lactating_cattle),
		int(analysis.total_edible),float(analysis.days_remaining),str(analysis.risk_level),
		int(analysis.total_seeds),int(analysis.manure),
		simulation.stock("water"),simulation.stock("timber"),simulation.stock("stone"),simulation.stock("clay")]
	if is_instance_valid(field_controls):
		field_controls.visible = state.fields.has(selected_id) and not inspect_food
	if inspect_food:
		var r: Dictionary = analysis.reserves
		var s: Dictionary = analysis.seeds
		details.text = "Food Overview (%s risk, ~%.1f days)\nReserves: Forage %d · Millet %d · Rice %d · Barley %d · Milk %d\nProtected Seeds: Millet %d · Rice %d · Barley %d\nDaily Use %.1f · Produced %d · Spoiled %d · Forecast Harvest %d" % [
			str(analysis.risk_level),float(analysis.days_remaining),
			int(r.get("food",0)),int(r.get("millet",0)),int(r.get("rice",0)),int(r.get("barley",0)),int(r.get("milk",0)),
			int(s.get("millet_seed",0)),int(s.get("rice_seed",0)),int(s.get("barley_seed",0)),
			float(analysis.daily_consumption),int(analysis.recent_production),int(analysis.spoilage_losses),int(analysis.expected_upcoming_harvest)]
	elif not inspect_worker.is_empty() and state.people.has(inspect_worker):
		var worker: Dictionary = state.people[inspect_worker]
		var job: Dictionary = state.jobs.get(worker.job,{})
		details.text = "%s · %s · Adult %d\n%s · %s\nDestination %s · Carry %s\nHunger %.0f · Thirst %.0f · Energy %.0f · Health %.0f\n%s" % [
			worker.name,worker.household,worker.age,worker.activity,job.get("type","unassigned"),
			job.get("destination","—"),str(state.inventories[worker.id].stock),
			worker.hunger,worker.thirst,worker.energy,worker.health,worker.reason]
	elif not inspect_animal.is_empty() and state.animals.has(inspect_animal):
		var a: Dictionary = state.animals[inspect_animal]
		var a_note := "Needs grazing pasture" if float(a.hunger)>=60.0 else ("Needs water access" if float(a.thirst)>=60.0 else "Healthy")
		details.text = "Animal %s · %s (%s, %s) · %s\nActivity %s · Repro %s · Lactating %s\nHealth %.0f · Hunger %.0f · Thirst %.0f · Energy %.0f\nPasture %s · Shelter %s · Milk %d · Manure %d" % [
			a.id,str(a.species).capitalize(),str(a.life_stage),str(a.sex),a_note,
			str(a.activity),str(a.reproductive_state),str(a.lactating),
			float(a.health),float(a.hunger),float(a.thirst),float(a.energy),
			str(a.pasture_id) if not str(a.pasture_id).is_empty() else "free",
			str(a.shelter_id) if not str(a.shelter_id).is_empty() else "none",
			int(a.milk_ready),int(a.manure_ready)]
	elif state.fields.has(selected_id):
		var f: Dictionary = state.fields[selected_id]
		var probs := ", ".join(f.get("problems",[])) if not f.get("problems",[]).is_empty() else "None"
		var workers := 0
		for j: Dictionary in state.jobs.values():
			if j.get("target")==selected_id or j.get("source")==selected_id:
				workers += 1
		details.text = "Field %s · Crop: %s · Stage: %s\nArea %d cells · Fertility %.0f%% · Moisture %.0f%% · Workers %d\nSeeds %d/%d · Expected Harvest %d (forecast)\nProblems: %s" % [
			selected_id,str(f.crop_id) if not str(f.crop_id).is_empty() else "Unassigned",str(f.state),
			int(f.area),float(f.fertility)*100.0,float(f.moisture)*100.0,workers,
			int(f.seeds_delivered),int(f.required_seeds),int(f.expected_yield),probs]
	elif state.pastures.has(selected_id):
		var p: Dictionary = state.pastures[selected_id]
		details.text = "Pasture %s · Herd %d/%d\nGrazing %.1f/%.1f · Regen %.2f/tick\nWater %s · %s" % [
			selected_id,int(p.occupancy),int(p.recommended_capacity),
			float(p.grazing_biomass),float(p.max_biomass),float(p.regeneration_rate),
			"Freshwater nearby" if bool(p.water_accessible) else "Trough (%d)" % int(p.water_stock),
			"WARNING: Overgrazed" if bool(p.overgrazed) else "Healthy"]
	elif data.edits.entities.has(selected_id):
		var entity: Dictionary = data.edits.entities[selected_id]
		var def := AssetRegistry.building(entity.definition)
		var site: Dictionary = state.sites.get(selected_id,{})
		details.text = "%s · %s\nInventory %s\nRequired %s · Labor %d ticks\nAssigned jobs %d · Workshop slots %d" % [
			def.name,ConstructionManager.STAGES[entity.get("stage",4)],str(state.inventories[selected_id].stock),
			"delivered" if site.get("materials_paid",false) else str(def.requirements),
			site.get("labor",0),SettlementJobs._count(simulation,"build",selected_id)+SettlementJobs._count(simulation,"deliver",selected_id),state.employment.get(selected_id,0)]
	else:
		var hint := ""
		if state.fields.is_empty():
			hint = "Start: build a Jhupro, Granary, Agricultural Field, and Pasture."
		elif state.pastures.is_empty():
			hint = "Next: enclose a Pasture and build a Goth cattle shelter."
		else:
			hint = "Workers auto-assign to open jobs; adjust Build/Gather/Haul priorities."
		details.text = hint+"\nClick any villager, animal, field, pasture, or building to inspect."


func _employment() -> void:
	if simulation==null or not data.edits.entities.has(selected_id):
		return
	var building: Dictionary = data.edits.entities[selected_id]
	if building.definition=="workshop" and building.get("stage",0)==4:
		simulation.state.employment[selected_id] = (int(simulation.state.employment.get(selected_id,0))+1)%2


func _click(point: Vector2i) -> void:
	if simulation!=null and tool_id.is_empty() and point.x>=0:
		inspect_food = false
		inspect_animal = ""
		for id: String in simulation.state.people:
			if simulation.cell(simulation.state.people[id])==point:
				_select_worker(id)
				return
		for aid: String in simulation.state.animals:
			if Vector2i(Vector2(simulation.state.animals[aid].position).floor())==point:
				_select_worker("")
				inspect_animal = aid
				_refresh()
				return
		_select_worker("")
	super._click(point)


func _select_worker(id: String) -> void:
	inspect_worker = id
	worker_picker.select(worker_options.get(id,0))


func _save_path() -> String:
	return SAVE_P05


func _load_path() -> String:
	if FileAccess.file_exists(SAVE_P05):
		return SAVE_P05
	if FileAccess.file_exists(SAVE_P04):
		return SAVE_P04
	return super._load_path()


func _benchmark() -> void:
	pass
