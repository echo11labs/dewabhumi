extends SceneTree

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var demo := preload("res://scenes/world/world_demo.tscn").instantiate()
	root.add_child(demo)
	for frame in 120:
		if demo.population!=null:
			break
		await process_frame
	if demo.population==null:
		printerr("FAIL: P02 presentation did not publish.")
		quit(1)
		return
	var data: WorldData = demo.data
	var terrain: Terrain3D = demo.terrain
	var population: WorldPopulationPresentation = demo.population
	_check(terrain.region_size==512 and terrain.data.get_region_count()==9,"One native playable region and eight surroundings")
	var region := terrain.data.get_region(Vector2i.ZERO)
	_check(region!=null,"Playable native region exists")
	if region==null:
		quit(1)
		return
	var resource := {}
	for plant in data.vegetation:
		if not String(plant.resource).is_empty():
			resource = plant
			break
	if resource.is_empty():
		printerr("FAIL: No harvestable plant found.")
		quit(1)
		return
	var mesh_id: int = population.asset_ids[resource.definition]
	var height := terrain.data.get_height(population.position_at(resource.cell))
	_check(is_equal_approx(height,data.cell_height(WorldGrid.index(resource.cell,data.config.size))),"Native and logical terrain height agree")
	var initial := _transform_count(region,mesh_id)
	_check(initial>0,"Existing native tree transforms found")
	var state := data.resource_state(resource.resource)
	_check(population.update_resource(resource.resource,0),"Harvest updates WorldData and Terrain3DInstancer")
	_check(_transform_count(region,mesh_id)==initial-1,"Exactly one tree transform removed")
	_check(population.update_resource(resource.resource,state.capacity),"Regrowth restores resource and instancing")
	_check(_transform_count(region,mesh_id)==initial,"Exactly one tree transform restored")
	_check(data.vegetation_by_id[resource.id].resource==resource.resource,"The plant and resource IDs survive both operations")
	print("Native terrain and instancer checks: ",checks-failures," passed, ",failures," failures")
	quit(0 if failures==0 else 1)


func _transform_count(region: Terrain3DRegion, id: int) -> int:
	var total := 0
	var cells: Dictionary = region.get_instances().get(id,{})
	for cell in cells.values():
		total += cell[0].size()
	return total


func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ",description)
	else:
		failures += 1
		printerr("FAIL: "+description)
