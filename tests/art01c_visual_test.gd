extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var checks := 0
	var failures := 0
	for seed_value in [14791,91827,-201]:
		var cfg := WorldConfig.new()
		cfg.seed = seed_value
		var world := WorldGenerator.new().generate(cfg)
		var cover := ValleyGroundCover.scatter(world)
		var first: Dictionary = cover.duplicate(true)
		for kind: String in cover:
			checks += 1
			var valid: bool = not cover[kind].is_empty()
			for point: Dictionary in cover[kind]:
				valid = valid and ValleyGroundCover.available(world,point.cell)
			failures += int(not valid)
		print("Scatter seed ",seed_value," grass=",cover.grass.size()," reeds=",cover.reed.size()," ferns=",cover.fern.size())
		checks += 1
		failures += int(first!=ValleyGroundCover.scatter(world))
		checks += 1
		failures += int(cover.grass.size()<3000)
		var detail := ValleyWoodlandDetail.scatter(world)
		var detail_first: Dictionary = detail.duplicate(true)
		var detail_ok := false
		for kind: String in detail:
			detail_ok = detail_ok or not detail[kind].is_empty()
			for point: Dictionary in detail[kind]:
				detail_ok = detail_ok and ValleyGroundCover.available(world,point.cell)
		checks += 1
		failures += int(not detail_ok)
		checks += 1
		failures += int(detail_first!=ValleyWoodlandDetail.scatter(world))
		print("Detail seed ",seed_value," saplings=",detail.sapling.size()," dead=",detail.dead_tree.size()," stumps=",detail.stump.size()," branches=",detail.fallen_branch.size()," litter=",detail.litter.size())
		if not cover.grass.is_empty():
			var cell: Vector2i = cover.grass[0].cell
			world.set_occupant(cell,"test-building")
			checks += 1
			failures += int(ValleyGroundCover.available(world,cell))
		if cover.grass.size()>1:
			var field_cell: Vector2i = cover.grass[1].cell
			var field := {"id":"field-fixture","kind":"field","cells":[field_cell]}
			ConstructionOccupancy.index_record(world,field)
			checks += 1
			failures += int(ValleyGroundCover.available(world,field_cell))
			ConstructionOccupancy.unindex_record(world,field)
			checks += 1
			failures += int(not ValleyGroundCover.available(world,field_cell))
	for kind: String in ["millet","rice","barley"]:
		var heights: Array[float] = []
		for stage: String in ["seedling","growing","mature_green","mature_gold","harvested"]:
			var mesh := ValleyPlantMesh.build(kind,stage)
			checks += 1
			failures += int(mesh.get_surface_count()!=1 or mesh.get_aabb().size.y<=0.0)
			heights.append(mesh.get_aabb().size.y)
		checks += 1
		failures += int(not (heights[0]<heights[1] and heights[1]<heights[2] and heights[4]<heights[0]))
	for name: String in ["sal","khair","peepal","sapling","dead_tree","stump","fallen_branch","litter"]:
		for suffix: String in ["","_lod"]:
			checks += 1
			failures += int(not ResourceLoader.exists("res://assets/production/valley/"+name+suffix+".glb","PackedScene"))
	for kind: String in ["grass","fern","reed"]:
		var cover_mesh := ValleyPlantMesh.build(kind,"growing")
		checks += 1
		failures += int(cover_mesh.get_surface_count()!=1 or cover_mesh.get_aabb().size.y<.4)
	for name: String in ["river_field_loop","cattle_field_call"]:
		checks += 1
		var stream := load("res://assets/production/audio/"+name+".wav") as AudioStream
		failures += int(stream==null or stream.get_length()<1.0)
	print("ART-01C ",checks," checks, ",failures," failures")
	quit(int(failures>0))
