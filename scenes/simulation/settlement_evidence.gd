class_name SettlementEvidence
extends RefCounted

const DIRECTORY := "res://docs/evidence/P04"
var demo: Node3D


func _init(scene: Node3D) -> void:
	demo = scene


func fixture(kind: String, offset: Vector2i) -> String:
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
	var sim: SettlementSimulation = demo.simulation
	sim.clock.speed = 0
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.zoom_index = 0
	demo._update_camera()
	await _screenshot(DIRECTORY+"/starting-settlement.png")
	var yard := fixture("material_yard",Vector2i(8,9))
	if yard.is_empty():
		return false
	demo._select_worker("")
	demo._refresh()
	await _screenshot(DIRECTORY+"/construction-inspection.png")
	var house := ""
	var found_gather := false
	var found_carry := false
	var recorded := {}
	var frame_dir := "res://.local/p04-frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frame_dir))
	for frame in 104:
		for step in 5:
			sim.requests_left = 8
			sim.tick()
		if frame==14:
			house = fixture("jhupro",Vector2i(15,8))
			if house.is_empty():
				return false
			demo._choose("")
		var person := _person("Carrying","timber","gather")
		if not person.is_empty() and not found_carry:
			found_carry = true
			demo._select_worker(person.id)
			_focus(person.position)
			await _screenshot(DIRECTORY+"/hauling.png")
		var gatherer := _person("Gathering","timber","gather")
		if not gatherer.is_empty() and not found_gather:
			found_gather = true
			demo._select_worker(gatherer.id)
			_focus(gatherer.position)
			await _screenshot(DIRECTORY+"/gathering.png")
		if not house.is_empty():
			var structure: Dictionary = sim.world.edits.entities[house]
			var stage: int = structure.stage
			if not recorded.has(stage):
				recorded[stage] = true
				demo._select_worker("")
				demo._inspect(house)
				demo.selected_id = house
				_focus(Vector2(structure.origin))
				await _screenshot("%s/construction-stage-%d.png" % [DIRECTORY,stage])
		if frame<45:
			var visible_worker := _person("Carrying") if frame<22 else _person("Gathering")
			if not visible_worker.is_empty():
				demo._select_worker(visible_worker.id)
				_focus(visible_worker.position)
		elif not house.is_empty():
			demo._select_worker("")
			demo.selected_id = house
			_focus(Vector2(sim.world.edits.entities[house].origin))
		await _screenshot("%s/frame-%03d.png" % [frame_dir,frame])
	var person := _person("Resting")
	if person.is_empty():
		person = sim.state.people.values()[0]
	demo._select_worker(person.id)
	_focus(person.position)
	await _screenshot(DIRECTORY+"/villager-inspection.png")
	var save := WorldSerializer.new()
	var saved := save.save(sim.world,"user://p04-evidence.world")
	var loaded := save.load_world("user://p04-evidence.world")
	var same := loaded!=null and sim.world.simulation==loaded.simulation and sim.world.edits==loaded.edits
	var advanced := false
	if same and await demo._present(loaded):
		advanced = true
		var restored: SettlementSimulation = demo.simulation
		for step in 20:
			restored.requests_left = 8
			restored.tick()
		demo.progress_text.text = "Reloaded saved households, jobs and supplies. Simulation resumed."
		demo.selected_id = house
		await _screenshot(DIRECTORY+"/save-and-resume.png")
	print("P04 evidence saved=",saved," exact_reload=",same," resumed=",advanced," stages=",recorded.keys(),
		" gathered=",found_gather," carried=",found_carry," completed=",sim.state.completed," conservation=",sim.conservation())
	return same and advanced and recorded.has(4) and found_gather and found_carry


func measure() -> void:
	var sim: SettlementSimulation = demo.simulation
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.zoom_index = 1
	demo._update_camera()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(demo.world_view.get_viewport_rid(),true)
	var count: int = sim.state.people.size()
	var planned := 0
	sim.clock.speed = 0
	for index in mini(25,4+count/10):
		var kind := ["material_yard","jhupro","workshop","jhupro"][index%4] as String
		if not fixture(kind,Vector2i(5+index%5*8,5+index/5*8)).is_empty():
			planned += 1
	demo._choose("")
	for index in 115:
		sim.requests_left = 8
		sim.tick()
	print("P04 fixture people=",count," buildings=",planned," started=",sim.state.completed)
	for speed in [1,4]:
		sim.clock.speed = speed
		await _sample(sim,count,speed)


func _sample(sim: SettlementSimulation, count: int, speed: int) -> void:
	var warm := Time.get_ticks_msec()
	while Time.get_ticks_msec()-warm<850:
		await demo.get_tree().process_frame
	var simulated_start: int = sim.state.tick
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
	var simulated_seconds := float(sim.state.tick-simulated_start)/sim.clock.frequency
	var old_jobs := 0
	for job: Dictionary in sim.state.jobs.values():
		old_jobs += int(sim.state.tick-int(job.created)>sim.clock.frequency*90.0)
	frames.sort()
	print("P04 PERF people=%d speed=%dx duration=%.3f sim_seconds=%.2f fps=%.2f p95=%.3f p99=%.3f sim_ms_per_tick=%.3f max_tick_ms=%.3f nav_requests=%d nav_ms=%.3f jobs_peak=%d jobs_done=%d jobs_per_sim_hour=%.2f retries=%d old_jobs=%d world_gpu_ms=%.3f gpu_mib=%.1f conserved=%s" % [
		count,speed,seconds,simulated_seconds,frames.size()/seconds,frames[int(frames.size()*.95)],frames[int(frames.size()*.99)],
		float(sim.tick_usec-time)/1000.0/float(maxi(1,sim.tick_count-ticks)),sim.max_tick_usec/1000.0,sim.navigation.requests-nav_count,
		float(sim.navigation.usec-nav_time)/1000.0,max_jobs,_total(sim.state.completed)-completed,
		float(_total(sim.state.completed)-completed)*60.0/maxf(1.0,simulated_seconds),_total(sim.state.failures)-fails,old_jobs,
		world_gpu_ms/maxi(1,frames.size()),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,str(sim.conservation().values().all(func(value: int) -> bool: return value==0))])
	print("P04 work ",sim.state.completed," failures ",sim.state.failures)


func _screenshot(path: String) -> void:
	demo.actors.update(.20,demo.target)
	demo._refresh()
	await RenderingServer.frame_post_draw
	var image: Image = demo.get_viewport().get_texture().get_image()
	var result := image.save_png(path)
	if result!=OK:
		printerr(path," failed ",result)


func _focus(point: Vector2) -> void:
	demo.target = demo._camera_ground(Vector2i(point))
	demo._update_camera()


func _person(activity: String, resource: String = "", job_type: String = "") -> Dictionary:
	for worker: Dictionary in demo.simulation.state.people.values():
		var job: Dictionary = demo.simulation.state.jobs.get(worker.job,{})
		if worker.activity==activity and (resource.is_empty() or job.get("kind")==resource) and (job_type.is_empty() or job.get("type")==job_type):
			return worker
	return {}


func _total(values: Dictionary) -> int:
	var result := 0
	for count: int in values.values():
		result += count
	return result
