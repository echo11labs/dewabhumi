extends SceneTree

const SEEDS := [14791,0,1,2,17,42,12345,-901,20261128,2147483647,-1]
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: "+message)


func _run() -> void:
	var fingerprints := {}
	var height_signatures := {}
	var example: WorldData
	for seed in SEEDS:
		var config := WorldConfig.new()
		config.seed = seed
		var generator := WorldGenerator.new()
		var start := Time.get_ticks_msec()
		var first := generator.generate(config)
		_check(first!=null,"Seed %d: %s" % [seed,generator.error])
		if first==null:
			continue
		var elapsed := Time.get_ticks_msec()-start
		var fingerprint := first.fingerprint()
		var second := generator.generate(config)
		_check(second!=null and first.fingerprint()==second.fingerprint(),"Determinism %d" % seed)
		_check(not fingerprints.has(fingerprint),"Different seed collided %d" % seed)
		fingerprints[fingerprint] = true
		var height_signature := hash(first.height)
		_check(not height_signatures.has(height_signature),"Different seed changed the actual terrain %d" % seed)
		height_signatures[height_signature] = true
		if example==null:
			example = first
		_check(first.chunks.coordinate(Vector2i(511,511))==Vector2i(7,7),"Chunk upper index")
		_check(first.chunks.coordinate(Vector2i(-1,0))==Vector2i(-1,-1),"Negative chunk")
		_check(first.chunks.bounds(Vector2i(7,7))==Rect2i(448,448,64,64),"Final chunk bounds")
		_check(WorldGrid.index(Vector2i(512,0),512)==-1 and WorldGrid.coordinates(-1,512)==Vector2i(-1,-1),"World bounds")
		_check(WorldGrid.cell_at(Vector3(-.01,0,4.9))==Vector2i(-1,4),"World-to-cell flooring")
		_check(_seam_delta(first)<2.40,"Terrain jump across logical chunks %d: %.2f" % [seed,_seam_delta(first)])
		var chunk := first.chunks.coordinate(first.resources[0].cell)
		_check(first.resources[0].id in first.chunks.resource_ids[chunk],"Resources indexed by chunk")
		_check(first.vegetation[0].id in first.chunks.vegetation_ids[first.chunks.coordinate(first.vegetation[0].cell)],"Vegetation indexed by chunk")
		var crossing := first.crossings[0]
		_check(BuildabilityAnalyzer.status(first,crossing)==BuildabilityAnalyzer.WATER,"Crossing spans actual water")
		_check(WorldGrid.find_path(first,first.starting_site,first.starting_site+Vector2i(4,3),8).size()>=8,"Traversable start")
		_check(WorldGrid.find_path(first,first.starting_site,crossing,8).is_empty(),"Traversal rejects wet cells")
		_check(first.candidates.any(func(candidate: Dictionary) -> bool: return candidate.cell==first.starting_site),"Chosen candidate recorded")
		var kinds := {}
		for resource in first.resources:
			kinds[resource.type] = true
		for type in ["timber","stone","clay","water","forage","grazing"]:
			_check(kinds.has(type),"Seed %d generated %s" % [seed,type])
		print("SEED %d | %d ms | start %s | resources %d | vegetation %d | %s" % [
			seed,elapsed,first.starting_site,first.resources.size(),first.vegetation.size(),fingerprint])
	var invalid := WorldConfig.new()
	invalid.chunk_size = 63
	_check(WorldGenerator.new().generate(invalid)==null,"Invalid chunk dimensions rejected")
	invalid.chunk_size = 64
	invalid.roughness = NAN
	_check(WorldGenerator.new().generate(invalid)==null,"Nonfinite input rejected")
	var cancelled := WorldGenerator.new()
	_check(cancelled.begin(WorldConfig.new()),"Generator begins cleanly")
	cancelled.step()
	cancelled.cancel()
	_check(not cancelled.step() and cancelled.data==null and not cancelled.error.is_empty(),"Cancellation discards partial data")
	var meadow := WorldConfig.new()
	meadow.forest_coverage = 0.0
	var no_forest := WorldGenerator.new().generate(meadow)
	_check(no_forest!=null and not no_forest.resources.any(func(item: Dictionary) -> bool: return item.type=="timber"),
		"Zero forest coverage yields a valid treeless world")
	if example!=null:
		_check_edit_round_trip(example)
	print("%d checks, %d failures, %d fixed seeds" % [checks,failures,SEEDS.size()])
	quit(0 if failures==0 else 1)


func _seam_delta(data: WorldData) -> float:
	var result := 0.0
	var size := data.config.size
	for step in range(data.config.chunk_size,size,data.config.chunk_size):
		for axis in size:
			result = maxf(result,absf(data.height[axis*size+step]-data.height[axis*size+step-1]))
			result = maxf(result,absf(data.height[step*size+axis]-data.height[(step-1)*size+axis]))
	return result


func _check_edit_round_trip(data: WorldData) -> void:
	var start := data.starting_site
	var origin := start-Vector2i(2,2)
	var record_id := "test-household-a"
	_check(data.create_building(record_id,"jhupro",origin),"Place valid Jhupro record")
	_check(not data.create_building("overlap","jhupro",origin),"Reject occupied footprint")
	_check(BuildabilityAnalyzer.status(data,origin)==BuildabilityAnalyzer.OCCUPIED,"Occupancy appears in buildability")
	var registry := AssetRegistry.new()
	var original := registry.building_visual("jhupro")
	var rules := AssetRegistry.building("jhupro")
	_check(original!=null and registry.replace_building_visual("jhupro","complete","res://assets/art_direction/jhupro_dark.glb"),"Load alternate Jhupro GLB")
	var replacement := registry.building_visual("jhupro")
	_check(replacement!=null and replacement!=original and AssetRegistry.building("jhupro")==rules,"Visual replacement leaves rules unchanged")
	var timber := {}
	for resource in data.resources:
		if resource.type=="timber" and BuildabilityAnalyzer.status(data,resource.cell)==BuildabilityAnalyzer.RESOURCE:
			timber = resource
			break
	_check(not timber.is_empty(),"Find obstructing timber")
	if not timber.is_empty():
		_check(data.set_resource_quantity(timber.id,0) and not data.resource_state(timber.id).available,"Harvest state")
		_check(BuildabilityAnalyzer.status(data,timber.cell)==BuildabilityAnalyzer.BUILDABLE,"Harvest releases logical obstruction")
		_check(data.set_resource_quantity(timber.id,timber.capacity) and data.resource_state(timber.id).available,"Regrowth restores availability")
		data.set_resource_quantity(timber.id,0)
	var point := start+Vector2i(8,7)
	var index := WorldGrid.index(point,data.config.size)
	_check(data.set_terrain_height(point,data.height[index]+.4),"Terrain edit recorded")
	var filename := "user://p02-validation.world"
	var serializer := WorldSerializer.new()
	_check(serializer.save(data,filename),"Save: "+serializer.error)
	_check(serializer.save(data,filename) and FileAccess.file_exists(filename+".bak"),"Checkpoint previous save")
	var loaded := serializer.load_world(filename)
	_check(loaded!=null,"Reload: "+serializer.error)
	if loaded!=null:
		_check(loaded.fingerprint()==data.fingerprint(),"Reload exact generated foundation")
		_check(loaded.edits==data.edits,"Reload modifications")
		_check(loaded.edits.entities[record_id].definition=="jhupro" and loaded.edits.entities[record_id].origin==origin,
			"Logical Jhupro identity and footprint survive replacing its visual")
		print("SAVE verified: ",loaded.fingerprint()," | entity ",loaded.edits.entities[record_id])
	var invalid_file := "user://p02-unsupported.world"
	var file := FileAccess.open_compressed(invalid_file,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	file.store_32(WorldSerializer.MAGIC)
	file.store_32(999)
	file.store_buffer(PackedByteArray(range(36)))
	file.close()
	_check(serializer.load_world(invalid_file)==null and serializer.error.contains("migration"),"Unknown schema refuses without changing save")
