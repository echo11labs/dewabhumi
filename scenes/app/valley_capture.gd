extends RefCounted

var root: Window

func capture(application: Control, out: String, label: String) -> void:
	root = application.get_tree().root
	var demo: Node3D = application.get("demo")
	while demo.busy or demo.data==null:
		await application.get_tree().process_frame
	await application.call("_on_start_settlement")
	DirAccess.make_dir_recursive_absolute(out)
	var sim: SettlementSimulation = demo.simulation
	var start := sim.world.starting_site
	demo.world_view.size = Vector2i(1920,1080)
	demo._fit_view()
	sim.clock.speed = 0
	for i in 3:
		demo.target = demo._camera_ground(start)
		demo.zoom_index = i
		demo._update_camera()
		await _save(out.path_join("%s-start-%d.png" % [label,i]))
	if label=="after":
		var demo_fields: Array[String] = []
		for i in 3:
			var plan := P03Fixtures.plan_near(sim.construction,"field",start+Vector2i(7+i*14,13))
			if not plan.ok:
				continue
			AgricultureManager.assign_crop(sim,plan.id,CropDefinition.INITIAL_CROPS[i])
			demo_fields.append(plan.id)
		var manager := sim.construction
		for i in 4:
			var kind := ["material_yard","jhupro","goth","granary"][i] as String
			var cell := P03Fixtures.find_site(sim.world,kind,start+Vector2i(4+i*8,2))
			var site := manager.build(kind,cell,0)
			if site.ok:
				for step in 4:
					manager.advance(site.id)
		for stage: String in ["soil_preparation","germination","vegetative_growth","mature_crop","harvested"]:
			for id: String in demo_fields:
				sim.state.fields[id].state = stage
			demo.actors._sync_crops()
			demo.target = demo._camera_ground(start+Vector2i(17,13))
			demo.zoom_index = 0
			demo._update_camera()
			# Closer capture framing so each growth stage reads at evidence scale.
			demo.camera.size *= .42
			await _save(out.path_join("field-"+stage+".png"))
		for id: String in demo_fields:
			sim.state.fields[id].state = "mature_crop"
		demo.actors._sync_crops()
		demo.target = demo._camera_ground(start)
		demo.zoom_index = 0
		demo._update_camera()
		await _save(out.path_join("established.png"))
		var wood := start
		var wood_distance := INF
		for plant: Dictionary in sim.world.vegetation:
			var cell: Vector2i = plant.cell
			var distance := cell.distance_squared_to(start)
			if distance>48*48 and distance<wood_distance and sim.world.biome[WorldGrid.index(cell,sim.world.config.size)] in [2,3]:
				wood = cell
				wood_distance = distance
		demo.target = demo._camera_ground(wood)
		demo._update_camera()
		demo.camera.size *= .55
		await _save(out.path_join("woodland.png"))
		demo._update_camera()
		await _save(out.path_join("woodland-wide.png"))
		demo.camera.size *= .55
		var bank: Vector2i = sim.world.access[sim.world.access.size()/2]
		demo.target = demo._camera_ground(bank)
		demo.zoom_index = 0
		demo._update_camera()
		demo.camera.size *= .5
		await _save(out.path_join("riverbank.png"))
		demo._update_camera()
		await _save(out.path_join("riverbank-wide.png"))
		demo.target = demo._camera_ground(start+Vector2i(-16,10))
		demo._update_camera()
		demo.camera.size *= .5
		await _save(out.path_join("meadow.png"))
		demo.camera.size *= .55
		var record := AudioEffectRecord.new()
		AudioServer.add_bus_effect(0,record)
		record.set_recording_active(true)
		sim.clock.speed = 1
		for i in 72:
			var offset := Vector2i(roundi(sin(i*.035)*18),roundi(cos(i*.028)*10))
			demo.target = demo._camera_ground(start+offset)
			demo.zoom_index = 0 if i<32 else 1
			demo._update_camera()
			await _save(out.path_join("frame-%03d.png" % i))
		record.set_recording_active(false)
		var audio := record.get_recording()
		if audio!=null:
			var status := audio.save_to_wav(out.path_join("gameplay-audio.wav"))
			print("ART-01C audio WAV status=",status," seconds=",audio.get_length())
	print("ART-01C capture ",label," seed=",sim.world.config.seed)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(path)
	if error!=OK:
		push_error("Capture failed "+path)

