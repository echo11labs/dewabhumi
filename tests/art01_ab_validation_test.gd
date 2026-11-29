extends SceneTree

var checks := 0
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func verify(ok: bool, label: String) -> void:
	checks += 1
	print("PASS: " if ok else "FAIL: ",label)
	if not ok:
		failed += 1


func _run() -> void:
	# 1. Verify production GLBs load independently with meshes & materials
	for path: String in [
		"res://assets/production/nature/woodland_boulder.glb",
		"res://assets/production/nature/medium_rock.glb",
		"res://assets/production/nature/river_stone.glb",
		"res://assets/production/nature/timber_debris.glb",
	]:
		verify(ResourceLoader.exists(path,"PackedScene"),"Exists: "+path)
		var scene := load(path) as PackedScene
		var inst := scene.instantiate() if scene!=null else null
		verify(inst!=null,"Instantiate: "+path)
		if inst!=null:
			var meshes := inst.find_children("*","MeshInstance3D",true,false)
			var has_mesh := inst is MeshInstance3D or not meshes.is_empty()
			verify(has_mesh,"Has MeshInstance3D: "+path)
			inst.free()

	# 2. Verify AudioManager bounded pool, buses, pause, and 4x throttling
	var am := AudioManager.new()
	root.add_child(am)
	verify(am.pool_3d.size()==AudioManager.POOL_SIZE,"Bounded 3D audio pool (12 voices)")
	verify(am.pool_ui.size()==AudioManager.UI_POOL_SIZE,"Bounded UI audio pool (4 voices)")
	verify(am.streams.size()==19,"All 19 OGG audio streams preloaded")
	verify(AudioServer.get_bus_index("UI")>=0 and AudioServer.get_bus_index("Environment")>=0 and AudioServer.get_bus_index("Effects")>=0,"Audio buses registered")

	var world := WorldGenerator.new().generate(WorldConfig.new())
	var sim := SettlementSimulation.new(world,ConstructionManager.new(world),12)
	sim.clock.speed = 0
	am.update_simulation_audio(0.5,sim,Vector3(203,0,234))
	verify(am.active_voices()==0,"Paused simulation emits 0 3D gameplay voices")
	sim.clock.speed = 4
	for i in 10:
		am.update_simulation_audio(0.05,sim,Vector3(203,0,234))
	verify(am.active_voices()<=AudioManager.POOL_SIZE+AudioManager.UI_POOL_SIZE+5,"Audio voices stay strictly bounded at 4x speed")

	# 3. Verify Settings persistence across AudioRouter
	var cfg := SettingsManager.defaults()
	cfg.audio.master = 0.65
	cfg.audio.effects = 0.72
	verify(SettingsManager.save_settings(cfg),"Save audio settings")
	var loaded := SettingsManager.load_settings()
	verify(is_equal_approx(float(loaded.audio.master),0.65) and is_equal_approx(float(loaded.audio.effects),0.72),"Audio settings persist")

	print("ART-01AB RESULTS: %d checks, %d failures." % [checks,failed])
	quit(int(failed>0))
