extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print("PASS: " if ok else "FAIL: ",message)
	failures += int(not ok)


func _click(point: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)


func _button(parent: Node, label: String) -> bool:
	for button: Button in parent.find_children("*","Button",true,false):
		if button.text==label and button.is_visible_in_tree() and not button.disabled:
			_click(button.get_global_rect().get_center())
			return true
	return false


func _run() -> void:
	var app := (load("res://scenes/app/dewabhumi_app.tscn") as PackedScene).instantiate() as Control
	root.add_child(app)
	var demo: Node3D = app.get("demo")
	for frame in 1800:
		if demo.ready_to_view:
			break
		await process_frame
	_check(demo.ready_to_view,"Normal application starts")
	await process_frame
	_check(_button(app,"New Settlement"),"Click New Settlement")
	await process_frame
	_check(_button(app,"Start Settlement"),"Click Start Settlement")
	for frame in 1800:
		if app.get("is_in_game"):
			break
		await process_frame
	if not app.get("is_in_game"):
		_check(false,"New settlement enters play")
		quit(1)
		return
	var hud: GameplayHUD = app.get("hud")
	while hud.catalogue_row.get_child_count()==0:
		await process_frame
	demo.world_view.size = Vector2i(1280,720)
	root.size = Vector2i(2548,1320)
	await process_frame
	await process_frame
	demo._fit_view()
	var bounds: Rect2 = demo.display.get_rect()
	var visible: Rect2 = root.get_visible_rect()
	_check(bounds.encloses(visible),"World covers the viewport at "+str(visible.size)+" with 1280×720 render")
	_check(_button(hud,"Pause"),"Click Pause to choose a site")
	_check(_button(hud,"Jhupro") and demo.tool_id=="jhupro","HUD Jhupro button selects building")
	var sim: SettlementSimulation = demo.simulation
	var world := sim.world
	var cell := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(8,9))
	var site: Vector3 = demo._camera_ground(cell)
	demo.target = site
	demo._update_camera()
	var point: Vector2 = demo.display.position+demo.camera.unproject_position(site+Vector3(.4,0,.4))*demo.display.size/Vector2(demo.world_view.size)
	_check(demo._mouse_cell(point)==cell,"Projection and pointer mapping identify the same site")
	_click(point)
	var id: String = demo.selected_id
	var record: Dictionary = world.edits.entities.get(id,{})
	_check(record.get("definition")== "jhupro" and record.get("origin")==cell and record.get("stage")==0,"Map click creates one planned Jhupro")
	if record.is_empty():
		quit(1)
		return
	_check("placed" in hud.tool_status.text.to_lower(),"Placement result appears in player HUD")
	var count: int = world.edits.entities.size()
	_click(point)
	_check(world.edits.entities.size()==count and ("occupied" in hud.tool_status.text.to_lower() or "building" in hud.tool_status.text.to_lower()),"Repeat placement is rejected with player feedback")
	_check(_button(hud,"4×"),"Click 4× to run normal simulation")
	var start := Time.get_ticks_msec()
	while int(record.stage)<4 and Time.get_ticks_msec()-start<65000:
		await process_frame
	_check(record.stage==4,"Villagers complete all construction stages")
	_check(int(sim.state.completed.get("deliver",0))>0 and int(sim.state.completed.get("build",0))==4,"Material deliveries and four labor jobs completed")
	var housed := 0
	for villager: Dictionary in sim.state.people.values():
		housed += int(villager.home==id)
	_check(housed==3,"Completed Jhupro houses one three-person household")
	var ledger := sim.conservation()
	_check(ledger.values().all(func(value: int) -> bool: return value==0),"Settlement stock conserved through construction")
	print("PLAYER LOOP: stage=",record.stage," housed=",housed," jobs=",sim.state.completed," failures=",failures)
	if failures==0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.local/player-workflow.png")
	quit(int(failures>0))
