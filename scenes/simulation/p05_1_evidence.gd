class_name P051Evidence
extends RefCounted

const DIRECTORY := "res://docs/evidence/P05.1"
var demo: Node3D


func _init(scene: Node3D) -> void:
	demo = scene


func _place_building(kind: String, offset: Vector2i) -> String:
	var sim: SettlementSimulation = demo.simulation
	var cell := P03Fixtures.find_site(sim.world,kind,sim.world.starting_site+offset)
	if cell.x<0:
		return ""
	demo._choose(kind)
	demo.hover = cell
	demo._update_preview(cell)
	demo._confirm()
	return demo.selected_id


func capture() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY))
	var frame_dir := "res://.local/p05-1-frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frame_dir))
	var sim: SettlementSimulation = demo.simulation
	sim.clock.speed = 0
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()

	# 1. Starting settlement (wide zoom)
	demo.zoom_index = 2
	demo._update_camera()
	_focus(Vector2(sim.state.camp))
	await _screenshot(DIRECTORY+"/01-starting-settlement.png")

	# 2-5. Place residential (jhupro), storage (granary, material_yard), field, pasture, goth
	var yard := _place_building("material_yard",Vector2i(8,8))
	var jhupro := _place_building("jhupro",Vector2i(16,8))
	var granary := _place_building("granary",Vector2i(12,-6))
	var field_plan := P03Fixtures.plan_near(sim.construction,"field",sim.world.starting_site+Vector2i(10,14))
	if not field_plan.ok:
		return false
	var fid: String = field_plan.id
	AgricultureManager.assign_crop(sim,fid,"millet")
	demo.construction_view.render(fid)
	var pasture_plan := P03Fixtures.plan_near(sim.construction,"enclosure",sim.world.starting_site+Vector2i(-14,10))
	if pasture_plan.ok:
		demo.construction_view.render(pasture_plan.id)
	var goth := _place_building("goth",Vector2i(-8,10))
	demo._choose("")

	var got := {}
	for frame in 260:
		for step in 5:
			sim.requests_left = 10
			sim.tick()
		var fst := str(sim.state.fields[fid].state)
		if not got.has("prep") and fst in ["soil_preparation","awaiting_seeds","sowing"]:
			got["prep"] = true
			demo.zoom_index = 0
			demo._update_camera()
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/03-prepared-field.png")
		if not got.has("grow") and fst=="vegetative_growth":
			got["grow"] = true
			demo.zoom_index = 1
			demo._update_camera()
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/04-growing-crops.png")
		if not got.has("mature") and fst=="mature_crop":
			got["mature"] = true
			demo.zoom_index = 0
			demo._update_camera()
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/05-mature-crops.png")
		if not got.has("harvest") and fst=="harvesting":
			got["harvest"] = true
			demo.zoom_index = 0
			demo._update_camera()
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/06-harvesting-workers.png")
		if not got.has("grain") and int(sim.state.ledger.get("produce:millet",0))>0:
			got["grain"] = true
			demo.zoom_index = 1
			demo._update_camera()
			_focus(Vector2(sim.state.camp))
			await _screenshot(DIRECTORY+"/07-grain-transportation.png")
		if not got.has("pasture") and pasture_plan.ok and frame>=30:
			got["pasture"] = true
			demo.zoom_index = 1
			demo._update_camera()
			demo.selected_id = pasture_plan.id
			_focus(Vector2(sim.state.pastures[pasture_plan.id].interior[0]))
			await _screenshot(DIRECTORY+"/08-cattle-pasture.png")
		if not got.has("shelter") and not goth.is_empty() and sim.world.edits.entities.get(goth,{}).get("stage",0)==4:
			got["shelter"] = true
			demo.zoom_index = 0
			demo._update_camera()
			demo.selected_id = goth
			_focus(Vector2(sim.world.edits.entities[goth].origin))
			await _screenshot(DIRECTORY+"/09-livestock-shelter.png")
		if not got.has("field_ui") and frame>=70:
			got["field_ui"] = true
			demo.zoom_index = 1
			demo._update_camera()
			demo.inspect_animal = ""
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/10-field-inspection.png")
		if not got.has("animal_ui") and int(sim.state.ledger.get("produce:milk",0))>0:
			got["animal_ui"] = true
			demo.zoom_index = 0
			demo._update_camera()
			demo.selected_id = ""
			var aid := str(sim.state.animals.keys()[0])
			demo.inspect_animal = aid
			_focus(Vector2(sim.state.animals[aid].position))
			await _screenshot(DIRECTORY+"/11-animal-inspection.png")
			demo.inspect_animal = ""
		if not got.has("food_ui") and frame>=130:
			got["food_ui"] = true
			demo.zoom_index = 1
			demo._update_camera()
			demo.inspect_food = true
			_focus(Vector2(sim.state.camp))
			await _screenshot(DIRECTORY+"/12-food-overview.png")
			demo.inspect_food = false
		if not got.has("village") and frame>=110:
			got["village"] = true
			demo.zoom_index = 2
			demo._update_camera()
			_focus(Vector2(sim.state.camp))
			await _screenshot(DIRECTORY+"/02-established-village.png")
		if not got.has("fertility") and frame>=150:
			got["fertility"] = true
			demo.zoom_index = 2
			demo._update_camera()
			demo.overlay_select.select(4)
			demo._on_overlay(4)
			await _screenshot(DIRECTORY+"/13-fertility-overlay.png")
			demo.overlay_select.select(0)
			demo._on_overlay(0)
		if frame%2==0:
			await _screenshot("%s/frame-%03d.png" % [frame_dir,frame/2])

	# 14. Save, reload, continue, and capture multi-cycle settlement
	var save := WorldSerializer.new()
	var saved := save.save(sim.world,"user://p05-1-playthrough.world")
	var loaded := save.load_world("user://p05-1-playthrough.world")
	var exact := loaded!=null and sim.world.simulation==loaded.simulation
	if exact and await demo._present(loaded):
		for step in 40:
			demo.simulation.requests_left = 10
			demo.simulation.tick()
		demo.zoom_index = 2
		demo._update_camera()
		_focus(Vector2(demo.simulation.state.camp))
		await _screenshot(DIRECTORY+"/14-multi-cycle-settlement.png")

	print("P05.1_PLAYTHROUGH saved=%s exact=%s cycles=%d edible=%d milk=%d manure=%d millet=%d conserved=%s shots=%s" % [
		str(saved),str(exact),int(demo.simulation.state.fields[fid].cycle_count),
		FoodStorageSystem.total_edible(demo.simulation),
		int(demo.simulation.state.ledger.get("produce:milk",0)),
		int(demo.simulation.state.ledger.get("produce:manure",0)),
		int(demo.simulation.state.ledger.get("produce:millet",0)),
		str(demo.simulation.conservation().values().all(func(v: int) -> bool: return v==0)),
		str(got.keys())])
	return saved and exact and int(demo.simulation.state.fields[fid].cycle_count)>=1


func measure(cattle_count: int) -> void:
	var sim: SettlementSimulation = demo.simulation
	if cattle_count>0 and sim.state.animals.size()!=cattle_count:
		if cattle_count<sim.state.animals.size():
			var keys: Array = sim.state.animals.keys()
			for i in range(cattle_count,keys.size()):
				sim.state.animals.erase(keys[i])
		else:
			for i in range(sim.state.animals.size(),cattle_count):
				var num := int(sim.state.get("next_animal",1))
				sim.state.next_animal = num+1
				var aid := "animal-%04d" % num
				var sex := "female" if i%2==0 else "male"
				var pos := Vector2(sim.state.camp+Vector2i(-5+(i%8),4+(i/8)))+Vector2(0.5,0.5)
				sim.state.animals[aid] = AnimalData.make(aid,"cattle",sex,pos,true,"herd-001",sex=="female" and i%4==0)
		HerdManager.sync(sim)
		if is_instance_valid(demo.actors):
			demo.actors._sync_animals()
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.zoom_index = 1
	demo._update_camera()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(demo.world_view.get_viewport_rid(),true)
	sim.clock.speed = 0
	var count: int = sim.state.people.size()
	for idx in 3:
		var fp := P03Fixtures.plan_near(sim.construction,"field",sim.world.starting_site+Vector2i(10+idx*12,12))
		if fp.ok:
			AgricultureManager.assign_crop(sim,fp.id,CropDefinition.INITIAL_CROPS[idx%3])
			demo.construction_view.render(fp.id)
	var pp := P03Fixtures.plan_near(sim.construction,"enclosure",sim.world.starting_site+Vector2i(-14,10))
	if pp.ok:
		demo.construction_view.render(pp.id)
	for idx in 12:
		var kind := ["granary","goth","jhupro","material_yard"][idx%4] as String
		_place_building(kind,Vector2i(5+idx%4*8,5+idx/4*8))
	demo._choose("")
	for idx in 140:
		sim.requests_left = maxi(8,count/10)
		sim.tick()
	var diagnostics := BenchDiagnostics.apply(demo)
	if not diagnostics.is_empty():
		print("P05.1 DIAG ",diagnostics)
	for speed in [1,4]:
		sim.clock.speed = speed
		await _sample(sim,count,sim.state.animals.size(),speed)


func _sample(sim: SettlementSimulation, people_count: int, animal_count: int, speed: int) -> void:
	var warm := Time.get_ticks_msec()
	while Time.get_ticks_msec()-warm<1500:
		await demo.get_tree().process_frame
	var ticks := sim.tick_count
	var time := sim.tick_usec
	var nav_count := sim.navigation.requests
	var retries_start := int(sim.diagnostics.route_retries)
	var abandoned_start := int(sim.diagnostics.abandoned_jobs)
	sim.max_tick_usec = 0
	var start := Time.get_ticks_usec()
	var last := start
	var frames: Array[float] = []
	var world_gpu_ms := 0.0
	var pan := OS.get_cmdline_user_args().has("--pan-art01c")
	var anchor: Vector3 = demo.target
	while Time.get_ticks_usec()-start<10000000:
		await demo.get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append(float(now-last)/1000.0)
		last = now
		if pan:
			var phase := float(now-start)/1000000.0
			demo.target = anchor+Vector3(sin(phase*.7)*21.0,0,cos(phase*.55)*13.0)
			demo._update_camera()
		world_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(demo.world_view.get_viewport_rid())
	var seconds := float(last-start)/1000000.0
	frames.sort()
	var crop_instances := 0
	for fid: String in sim.state.fields:
		if CropField.visual_stage(sim.state.fields[fid]) not in ["soil","prepared"]:
			crop_instances += int(sim.state.fields[fid].area)
	print("P05.1 PERF camera=%s people=%d cattle=%d speed=%dx duration=%.2f fps=%.2f p50=%.3f p95=%.3f p99=%.3f max_frame=%.3f sim_ms=%.3f max_tick=%.3f nav_req=%d retries=%d abandoned=%d crops=%d animals=%d cpu_mib=%.1f gpu_ms=%.3f gpu_mib=%.1f conserved=%s" % [
		"pan" if pan else "stationary",people_count,animal_count,speed,seconds,frames.size()/seconds,
		frames[int(frames.size()*0.50)],frames[int(frames.size()*0.95)],frames[int(frames.size()*0.99)],frames[-1],
		float(sim.tick_usec-time)/1000.0/float(maxi(1,sim.tick_count-ticks)),sim.max_tick_usec/1000.0,
		sim.navigation.requests-nav_count,int(sim.diagnostics.route_retries)-retries_start,
		int(sim.diagnostics.abandoned_jobs)-abandoned_start,crop_instances,animal_count,
		OS.get_static_memory_usage()/1048576.0,world_gpu_ms/maxi(1,frames.size()),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		str(sim.conservation().values().all(func(v: int) -> bool: return v==0))])


func _screenshot(path: String) -> void:
	demo.actors.update(0.20,demo.target)
	demo._refresh()
	await RenderingServer.frame_post_draw
	var image: Image = demo.get_viewport().get_texture().get_image()
	var result := image.save_png(path)
	if result!=OK:
		printerr(path," failed ",result)


func _focus(point: Vector2) -> void:
	demo.target = demo._camera_ground(Vector2i(point))
	demo._update_camera()
