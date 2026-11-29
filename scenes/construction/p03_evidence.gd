class_name P03Evidence
extends RefCounted

var demo: Node3D
var validations: Array[float] = []
var updates: Array[float] = []


func _init(scene: Node3D) -> void:
	demo = scene


func capture() -> void:
	var directory := "res://docs/evidence/P03"
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.preview_panel.hide()
	var start: Vector2i = demo.data.starting_site
	demo.target = Vector3(256,12,256)
	demo.zoom_index = 3
	demo._update_camera()
	await demo._save_frame(directory+"/corrective-overview.png")
	for index in 4:
		demo.target = demo._camera_ground(Vector2i(103,57))
		demo.zoom_index = index
		demo._update_camera()
		await demo._save_frame("%s/corrective-boundary-%d.png" % [directory,index])
	demo.zoom_index = 1
	demo.target = demo._camera_ground(start)
	demo._update_camera()
	await _screen(directory+"/corrective-gameplay.png")
	await demo._bake_icons()
	var origin := P03Fixtures.find_site(demo.data,"workshop",start+Vector2i(8,6),1)
	if origin.x<0:
		printerr("P03 evidence: no workshop fixture found.")
		return
	demo._choose("workshop")
	demo.placement_rotation = 1
	demo.hover = origin
	demo.target = demo._camera_ground(origin)
	demo.zoom_index = 0
	demo._update_camera()
	demo._update_preview(origin)
	await _screen(directory+"/placement.png")
	demo._update_preview(demo.data.edits.entities["starter-jhupro"].origin)
	await _screen(directory+"/invalid-overlap.png")
	var world: WorldData = demo.data
	var wet: Vector2i = world.crossings[0]
	demo.target = demo._camera_ground(wet)
	demo._update_camera()
	demo._update_preview(wet)
	await _screen(directory+"/invalid-water.png")
	demo.target = demo._camera_ground(origin)
	demo._update_camera()
	demo.hover = origin
	demo._confirm()
	var id: String = demo.selected_id
	for stage in 5:
		await _screen(directory+"/stage-%d.png" % stage)
		if stage<4:
			demo._advance()
	var frames := "res://.local/p03-placement-frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(frames))
	demo._choose("chhapro")
	for frame in 48:
		var cell := origin+Vector2i(-9+frame/3,-7+int(sin(frame*.13)*3.0))
		demo.hover = cell
		demo._update_preview(cell)
		if frame==20:
			demo._rotate()
		demo.target = demo._camera_ground(origin)+Vector3(sin(frame*.08)*4,0,cos(frame*.08)*3)
		demo._update_camera()
		await _screen("%s/frame-%03d.png" % [frames,frame])
	demo._cancel()
	var near := origin+Vector2i(-10,10)
	var road := P03Fixtures.plan_near(demo.construction,"road",near)
	var fence := P03Fixtures.plan_near(demo.construction,"fence",near+Vector2i(9,7))
	if fence.ok:
		var fence_record: Dictionary = world.edits.infrastructure[fence.id]
		var gate: Array[Vector2i] = [fence_record.route[fence_record.route.size()/2]]
		demo.construction.plan("gate",gate)
		demo._refresh_fences()
	demo.target = demo._camera_ground(near)
	demo._update_camera()
	await _screen(directory+"/road-and-fence.png")
	if fence.ok:
		var unchanged: Dictionary = world.edits.duplicate(true)
		var population: WorldPopulationPresentation = demo.population
		var replaced := population.registry.replace_fence_visual("res://resources/world/fence_rail_hewn.tres")
		demo._refresh_fences()
		await _screen(directory+"/fence-replacement.png")
		print("P03 fence visual replacement preserved data=",replaced and unchanged==world.edits)
		population.registry.replace_fence_visual("res://resources/world/fence_rail.tres")
		demo._refresh_fences()
	for kind in ["field","enclosure"]:
		var plot := P03Fixtures.plan_near(demo.construction,kind,near+Vector2i(-16,10))
		if plot.ok:
			var cell: Vector2i = world.edits.infrastructure[plot.id].points[0]
			demo.target = demo._camera_ground(cell+Vector2i(4,3))
			demo._update_camera()
			demo._inspect(plot.id)
			await _screen("%s/%s.png" % [directory,kind])
		else:
			printerr("P03 evidence: ",plot.reason)
	var heads := P03Fixtures.bridge_near(world)
	if heads.size()==2:
		var bridge: Dictionary = demo.construction.plan("bridge",heads)
		if bridge.ok:
			var route := WorldGrid.find_path(world,heads[0],heads[1],4)
			print("P03 evidence bridge traversable cells=",route.size())
			demo.target = demo._camera_ground((heads[0]+heads[1])/2)
			demo._update_camera()
			demo._inspect(bridge.id)
			await _screen(directory+"/bridge.png")
			for cell in route:
				var rise: float = float(bridge.deck)-demo.construction_view.ground(Vector2(cell)+Vector2.ONE*.5).y+.14
				demo.construction_view.draw_cells(demo.preview_node,[cell],"#e7c873",rise,.42)
			await _screen(directory+"/bridge-traversal.png")
			demo._clear_preview()
	await _asset_swaps(directory,world)
	var file := "user://p03-evidence.world"
	var saver := WorldSerializer.new()
	if saver.save(world,file):
		var restored := saver.load_world(file)
		print("P03 evidence save round trip=",restored!=null and restored.edits==world.edits,
			" structures=",world.edits.entities.size()," infrastructure=",world.edits.infrastructure.size())
	demo.target = demo._camera_ground(origin)
	demo._update_camera()
	demo.demolish_id = id
	demo.confirm_dialog.dialog_text = "Remove this completed workshop?"
	demo.confirm_dialog.popup_centered()
	await _screen(directory+"/demolition-confirm.png")
	demo.confirm_dialog.hide()
	demo._commit_demolition()
	await _screen(directory+"/demolition.png")
	print("P03 capture complete. Road fixture=",road.ok," fence fixture=",fence.ok)


func _asset_swaps(directory: String, world: WorldData) -> void:
	var snapshot := world.edits.duplicate(true)
	demo.target = demo._camera_ground(world.starting_site)
	demo._update_camera()
	await _screen(directory+"/building-original.png")
	demo._swap_model()
	await _screen(directory+"/building-replacement.png")
	print("P03 building visual replacement preserved data=",demo.model_replaced and snapshot==world.edits)
	demo._swap_model()
	var population: WorldPopulationPresentation = demo.population
	var chosen := {}
	var distance := INF
	for plant in world.vegetation:
		if plant.definition=="tree0":
			var found: float = plant.cell.distance_squared_to(world.starting_site)
			if found<distance:
				distance = found
				chosen = plant
	if not chosen.is_empty():
		var tree_definition: Dictionary = AssetRegistry.vegetation_definition(chosen.definition)
		demo.target = demo._camera_ground(chosen.cell)
		demo._update_camera()
		await _screen(directory+"/vegetation-original.png")
		var replaced := population.replace_vegetation_visual(chosen.definition,"res://assets/recovery/tree4_lod.glb")
		await _screen(directory+"/vegetation-replacement.png")
		print("P03 vegetation visual replacement preserved data=",replaced and snapshot==world.edits
			and tree_definition==AssetRegistry.vegetation_definition(chosen.definition))
		population.replace_vegetation_visual(chosen.definition,"res://assets/recovery/tree0_lod.glb")


func _screen(path: String) -> void:
	await RenderingServer.frame_post_draw
	var frame: Image = demo.get_viewport().get_texture().get_image()
	var result := frame.save_png(path)
	if result!=OK:
		printerr("P03 image failed: ",path," ",result)


func measure() -> void:
	var world: WorldData = demo.data
	var manager: ConstructionManager = demo.construction
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	demo.preview_panel.hide()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	manager.demolish("starter-jhupro",true)
	demo.target = demo._camera_ground(world.starting_site)
	demo.zoom_index = 1
	await _sample("empty",demo.target,false)
	manager.changed.disconnect(demo._construction_changed)
	var view: ConstructionPresentation = demo.construction_view
	var desired := 0
	var cells: Array[Vector2i] = []
	var origin := world.starting_site
	for z in range(8,world.config.size-8,6):
		for x in range(8,world.config.size-8,6):
			cells.append(Vector2i(x,z))
	cells.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.distance_squared_to(origin)<b.distance_squared_to(origin))
	var cursor := 0
	for count in [50,100,250]:
		while desired<count and cursor<cells.size():
			var position := cells[cursor]
			cursor += 1
			var placed := manager.build("jhupro",position,0)
			validations.append(float(manager.last_validation_usec)/1000.0)
			if not placed.ok:
				continue
			updates.append(float(manager.last_update_usec)/1000.0)
			for stage in 4:
				manager.advance(placed.id)
			view.render(placed.id)
			desired += 1
		print("P03 placed structures=",world.edits.entities.size())
		demo._construction_changed(PackedStringArray(),PackedInt32Array(world.edits.terrain.keys()))
		await _sample("buildings-%d" % world.edits.entities.size(),demo._camera_ground(origin),true)
	manager.changed.connect(demo._construction_changed)
	var infrastructure: Array[String] = []
	for kind in ["road","fence","field","enclosure"]:
		for shift in [Vector2i.ZERO,Vector2i(40,34),Vector2i(-45,29),Vector2i(25,-41),Vector2i(-51,-32)]:
			var plan := P03Fixtures.plan_near(manager,kind,origin+shift)
			if plan.ok:
				infrastructure.append(kind)
				break
	var ends := P03Fixtures.bridge_near(world)
	if ends.size()==2 and manager.plan("bridge",ends).ok:
		infrastructure.append("bridge")
	print("P03 infrastructure cases=",infrastructure)
	var cycle_cell := P03Fixtures.find_site(world,"jhupro",origin+Vector2i(14,14))
	var churn_start := Time.get_ticks_usec()
	var churn_success := 0
	if cycle_cell.x>=0:
		for cycle in 100:
			var placed := manager.build("jhupro",cycle_cell,cycle%4)
			if placed.ok and manager.demolish(placed.id):
				churn_success += 1
			await demo.get_tree().process_frame
	print("P03 churn count=%d wall_ms=%.3f" % [churn_success,float(Time.get_ticks_usec()-churn_start)/1000.0])
	await _sample("infrastructure-and-preview",demo._camera_ground(origin),true)
	var writer := WorldSerializer.new()
	var save_start := Time.get_ticks_usec()
	var saved := writer.save(world,"user://p03-bench.world")
	var save_ms := float(Time.get_ticks_usec()-save_start)/1000.0
	var load_start := Time.get_ticks_usec()
	var restored := writer.load_world("user://p03-bench.world")
	var load_ms := float(Time.get_ticks_usec()-load_start)/1000.0
	var nav_start := Time.get_ticks_usec()
	var route: Array[Vector2i] = WorldGrid.find_path(world,ends[0],ends[1],4) if ends.size()==2 and "bridge" in infrastructure else []
	print("P03 persistence save_ok=%s reload_identical=%s save_ms=%.3f load_ms=%.3f navigation_query_ms=%.3f path_cells=%d" %
		[saved,restored!=null and restored.edits==world.edits,save_ms,load_ms,float(Time.get_ticks_usec()-nav_start)/1000.0,route.size()])
	print("P03 placement validation_ms_p95=%.4f navigation_occupancy_update_ms_p95=%.4f" %
		[_percentile(validations,.95),_percentile(updates,.95)])


func _sample(label: String, start: Vector3, dynamic: bool) -> void:
	demo.target = start
	demo.zoom_index = 1
	demo._update_camera()
	var warm := Time.get_ticks_msec()
	while Time.get_ticks_msec()-warm<2500:
		await demo.get_tree().process_frame
	var samples: Array[float] = []
	var mark := Time.get_ticks_usec()
	var previous := mark
	var frame := 0
	if dynamic:
		demo._choose("jhupro")
	while Time.get_ticks_usec()-mark<12000000:
		await demo.get_tree().process_frame
		var now := Time.get_ticks_usec()
		samples.append(float(now-previous)/1000.0)
		previous = now
		frame += 1
		if dynamic:
			var seconds := float(now-mark)/1000000.0
			demo.target = start+Vector3(sin(seconds*.85)*20,0,cos(seconds*.47)*12)
			demo.zoom_index = 0 if int(seconds/4.0)==1 else 1
			demo._update_camera()
			if frame%15==0:
				demo._update_preview(WorldGrid.cell_at(demo.target+Vector3(4,0,4)))
	demo._cancel()
	print("P03 PERF %s fps=%.1f p95_ms=%.3f p99_ms=%.3f vram_mib=%.1f draws=%d" %
		[label,samples.size()/12.0,_percentile(samples,.95),_percentile(samples,.99),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _percentile(values: Array[float], ratio: float) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[mini(floori(values.size()*ratio),values.size()-1)]

