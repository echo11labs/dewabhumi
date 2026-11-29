class_name P05Evidence
extends RefCounted

const DIRECTORY := "res://docs/evidence/P05"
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
	var frame_dir := "res://.local/p05-frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frame_dir))
	var sim: SettlementSimulation = demo.simulation
	sim.clock.speed = 0
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.zoom_index = 0
	demo._update_camera()

	# Place field, pasture, goth, granary, jhupro through normal gameplay entry points
	var field_plan := P03Fixtures.plan_near(sim.construction,"field",sim.world.starting_site+Vector2i(10,12))
	if not field_plan.ok:
		return false
	var fid: String = field_plan.id
	AgricultureManager.assign_crop(sim,fid,"millet")
	demo.construction_view.render(fid)

	var pasture_plan := P03Fixtures.plan_near(sim.construction,"enclosure",sim.world.starting_site+Vector2i(-14,10))
	if pasture_plan.ok:
		demo.construction_view.render(pasture_plan.id)
	var goth := _place_building("goth",Vector2i(-8,10))
	var granary := _place_building("granary",Vector2i(12,-6))
	var jhupro := _place_building("jhupro",Vector2i(18,6))
	demo._choose("")

	# 1. Starting agricultural & pastoral settlement
	demo.selected_id = fid
	_focus(Vector2(sim.state.fields[fid].cells[0]))
	await _screenshot(DIRECTORY+"/field-inspection.png")

	var stages_recorded := {}
	var milk_captured := false
	var manure_captured := false
	var pasture_captured := false
	var food_captured := false

	for frame in 120:
		for step in 5:
			sim.requests_left = 10
			sim.tick()
		var fst := str(sim.state.fields[fid].state)
		if not stages_recorded.has(fst) and fst in ["soil_preparation","sowing","germination","vegetative_growth","mature_crop","harvested"]:
			stages_recorded[fst] = true
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot("%s/crop-%s.png" % [DIRECTORY,fst])
		if not pasture_captured and pasture_plan.ok and frame>=20:
			pasture_captured = true
			demo.selected_id = pasture_plan.id
			_focus(Vector2(sim.state.pastures[pasture_plan.id].interior[0]))
			await _screenshot(DIRECTORY+"/pasture-and-cattle.png")
		if not milk_captured and int(sim.state.ledger.get("produce:milk",0))>0:
			milk_captured = true
			demo.selected_id = ""
			var aid := str(sim.state.animals.keys()[0])
			demo.inspect_animal = aid
			_focus(Vector2(sim.state.animals[aid].position))
			await _screenshot(DIRECTORY+"/cattle-and-milk.png")
		if not manure_captured and int(sim.state.ledger.get("produce:manure",0))>0:
			manure_captured = true
			demo.inspect_animal = ""
			demo.selected_id = fid
			_focus(Vector2(sim.state.fields[fid].cells[0]))
			await _screenshot(DIRECTORY+"/manure-and-fertility.png")
		if not food_captured and frame>=80:
			food_captured = true
			demo.inspect_food = true
			await _screenshot(DIRECTORY+"/food-overview.png")
			demo.inspect_food = false
		await _screenshot("%s/frame-%03d.png" % [frame_dir,frame])

	# Save and reload verification
	var save := WorldSerializer.new()
	var saved := save.save(sim.world,"user://p05-evidence.world")
	var loaded := save.load_world("user://p05-evidence.world")
	var exact := loaded!=null and sim.world.simulation==loaded.simulation and sim.world.edits==loaded.edits
	var resumed := false
	if exact and await demo._present(loaded):
		resumed = true
		for step in 15:
			demo.simulation.requests_left = 10
			demo.simulation.tick()
		demo.selected_id = fid
		await _screenshot(DIRECTORY+"/save-and-resume.png")

	print("P05_CAPTURE saved=%s exact=%s resumed=%s stages=%s milk=%s manure=%s conservation=%s goth=%s granary=%s jhupro=%s" % [
		str(saved),str(exact),str(resumed),str(stages_recorded.keys()),str(milk_captured),str(manure_captured),
		str(sim.conservation()),goth,granary,jhupro])
	return saved and exact and resumed and stages_recorded.has("mature_crop")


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
	for idx in mini(3,1+count/40):
		var fp := P03Fixtures.plan_near(sim.construction,"field",sim.world.starting_site+Vector2i(10+idx*12,12))
		if fp.ok:
			AgricultureManager.assign_crop(sim,fp.id,CropDefinition.INITIAL_CROPS[idx%3])
			demo.construction_view.render(fp.id)
	var pp := P03Fixtures.plan_near(sim.construction,"enclosure",sim.world.starting_site+Vector2i(-14,10))
	if pp.ok:
		demo.construction_view.render(pp.id)
	for idx in mini(12,3+count/15):
		var kind := ["granary","goth","jhupro","material_yard"][idx%4] as String
		_place_building(kind,Vector2i(5+idx%4*8,5+idx/4*8))
	demo._choose("")
	for idx in 120:
		sim.requests_left = maxi(8,count/10)
		sim.tick()
	for speed in [1,4]:
		sim.clock.speed = speed
		await _sample(sim,count,sim.state.animals.size(),speed)


func _sample(sim: SettlementSimulation, people_count: int, animal_count: int, speed: int) -> void:
	var warm := Time.get_ticks_msec()
	while Time.get_ticks_msec()-warm<850:
		await demo.get_tree().process_frame
	var ticks := sim.tick_count
	var time := sim.tick_usec
	var nav_count := sim.navigation.requests
	var nav_time := sim.navigation.usec
	var completed := _total(sim.state.completed)
	var fails := _total(sim.state.failures)
	var start := Time.get_ticks_usec()
	var last := start
	var frames: Array[float] = []
	var max_jobs := 0
	var world_gpu_ms := 0.0
	while Time.get_ticks_usec()-start<8500000:
		await demo.get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append(float(now-last)/1000.0)
		last = now
		max_jobs = maxi(max_jobs,sim.state.jobs.size())
		world_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(demo.world_view.get_viewport_rid())
	var seconds := float(last-start)/1000000.0
	frames.sort()
	var crop_instances := 0
	for fid: String in sim.state.fields:
		if CropField.visual_stage(sim.state.fields[fid]) not in ["soil","prepared"]:
			crop_instances += int(sim.state.fields[fid].area)
	print("P05 PERF people=%d cattle=%d speed=%dx fps=%.2f p95=%.3f p99=%.3f sim_ms_per_tick=%.3f max_tick_ms=%.3f nav_requests=%d nav_ms=%.3f cache_hits=%d cache_misses=%d jobs_peak=%d jobs_done=%d retries=%d crops=%d gpu_ms=%.3f gpu_mib=%.1f conserved=%s" % [
		people_count,animal_count,speed,frames.size()/seconds,frames[int(frames.size()*.95)],frames[int(frames.size()*.99)],
		float(sim.tick_usec-time)/1000.0/float(maxi(1,sim.tick_count-ticks)),sim.max_tick_usec/1000.0,
		sim.navigation.requests-nav_count,float(sim.navigation.usec-nav_time)/1000.0,
		sim.navigation.cache_hits,sim.navigation.cache_misses,max_jobs,_total(sim.state.completed)-completed,
		_total(sim.state.failures)-fails,crop_instances,world_gpu_ms/maxi(1,frames.size()),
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


func _total(values: Dictionary) -> int:
	var result := 0
	for count: int in values.values():
		result += count
	return result
