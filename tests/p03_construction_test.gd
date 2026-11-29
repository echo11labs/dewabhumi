extends SceneTree

var count := 0
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _assert(ok: bool, description: String) -> void:
	count += 1
	if ok:
		print("PASS: ",description)
	else:
		failed += 1
		printerr("FAIL: ",description)


func _run() -> void:
	var data := WorldGenerator.new().generate(WorldConfig.new())
	if data==null:
		quit(1)
		return
	var manager := ConstructionManager.new(data)
	var starter := data.starting_site
	var river := data.crossings[0]
	_assert(not manager.build("jhupro",Vector2i(510,510),0).ok,"Out-of-bounds footprint")
	_assert(not manager.build("jhupro",river,0).ok,"Wet footprint rejected")
	_assert(not WorldGrid.can_traverse(data,river),"Unbridged river is blocked")
	var original := P03Fixtures.find_site(data,"workshop",starter+Vector2i(10,6),1)
	_assert(original.x>=0,"Find workshop site")
	var rotated := PlacementValidator.footprint(AssetRegistry.building("workshop"),1)
	_assert(rotated==Vector2i(6,5),"Rotation swaps non-square footprint")
	var before_preview := data.edits.duplicate(true)
	PlacementValidator.building(data,"workshop",original,1)
	_assert(data.edits==before_preview,"Cancelled proposal leaves persistent data unchanged")
	var placed := manager.build("workshop",original,1)
	_assert(placed.ok,"Create a planned site")
	if not placed.ok:
		quit(1)
		return
	_assert(not manager.build("jhupro",original,0).ok,"Reject occupied footprint")
	_assert(not WorldGrid.can_traverse(data,original),"Planned construction blocks traversal")
	_assert(manager.advance(placed.id) and data.edits.entities[placed.id].stage==1,"Advance to foundation")
	_assert(not data.edits.terrain.is_empty(),"Local grade recorded")
	for i in data.edits.terrain:
		_assert(Rect2i(original,rotated).has_point(WorldGrid.coordinates(i,data.config.size)),"Grade remains inside footprint")
	for stage in range(2,5):
		_assert(manager.advance(placed.id) and data.edits.entities[placed.id].stage==stage,"Advance construction stage %d" % stage)
	_assert(not manager.advance(placed.id),"Completed work has no further dev stage")
	_assert(not manager.demolish(placed.id),"Completed structure requires confirmation")
	var chunk_edge := Vector2i(-1,-1)
	for boundary in range(64,512,64):
		for z in range(12,500,2):
			var candidate := Vector2i(boundary-2,z)
			if PlacementValidator.building(data,"jhupro",candidate,0).ok:
				chunk_edge = candidate
				break
		if chunk_edge.x>=0:
			break
	_assert(chunk_edge.x>=0,"Valid construction spans a logical chunk seam")
	var cross_chunk := manager.build("jhupro",chunk_edge,0)
	_assert(cross_chunk.ok and data.chunks.coordinate(chunk_edge)!=data.chunks.coordinate(chunk_edge+Vector2i(3,0)),"Cross-chunk occupancy stays continuous")
	var rolling := 0
	for index in data.slope.size():
		if data.slope[index]>.45 and data.water[index]==0:
			rolling = index
			break
	_assert(not manager.build("jhupro",WorldGrid.coordinates(rolling,data.config.size),0).ok,"Steep terrain rejected")
	var road := P03Fixtures.plan_near(manager,"road",starter)
	_assert(road.ok,"Road drawn with intermediate point")
	if road.ok:
		var saved_route: Dictionary = data.edits.infrastructure[road.id]
		var route: Array = saved_route.route
		var continuous := true
		for i in range(1,route.size()):
			var a: Vector2i = route[i-1]
			var b: Vector2i = route[i]
			continuous = continuous and absi(a.x-b.x)+absi(a.y-b.y)==1
		_assert(continuous and not WorldGrid.find_path(data,route[0],route[-1],1).is_empty(),"Road geometry and traversable graph agree")
		var intersection := manager.plan("road",saved_route.points,1)
		_assert(intersection.ok,"Road intersection shares navigable cells")
		_assert(manager.demolish(intersection.id,true) and ConstructionOccupancy.has_kind(data,route[0],"road"),"Removing one road preserves shared intersection")
		_assert(manager.plan("road",saved_route.points,1,road.id).ok,"Redraw keeps the road ID")
	var fence := P03Fixtures.plan_near(manager,"fence",starter)
	_assert(fence.ok,"Connected fence created")
	if fence.ok:
		var points: Array = data.edits.infrastructure[fence.id].route
		var cell: Vector2i = points[points.size()/2]
		var gates: Array[Vector2i] = [cell]
		_assert(not WorldGrid.can_traverse(data,cell),"Fence blocks its cell")
		var gate := manager.plan("gate",gates)
		_assert(gate.ok and WorldGrid.can_traverse(data,cell),"Open gate permits traversal")
		if gate.ok:
			_assert(manager.toggle_gate(gate.id) and not WorldGrid.can_traverse(data,cell),"Closed gate blocks traversal")
			_assert(manager.toggle_gate(gate.id) and WorldGrid.can_traverse(data,cell),"Reopened gate restores traversal")
	var heads := P03Fixtures.bridge_near(data)
	_assert(heads.size()==2,"Find aligned dry approaches")
	if heads.size()==2:
		var bridge := manager.plan("bridge",heads)
		_assert(bridge.ok,"Bridge validates recorded channel and span")
		if bridge.ok:
			var route := WorldGrid.find_path(data,heads[0],heads[1],2)
			_assert(route.size()==bridge.cells.size(),"Bridge creates a direct logical water crossing")
	var plot := P03Fixtures.plan_near(manager,"field",starter)
	_assert(plot.ok,"Field designation uses suitable cells")
	if plot.ok:
		var field: Dictionary = data.edits.infrastructure[plot.id]
		_assert(field.fertility>0 and field.moisture>0,"Record fertility and moisture")
		_assert(not manager.plan("field",field.points).ok,"Field overlap rejected")
		_assert(manager.plan("field",field.points,1,plot.id).ok,"Field edit retains persistent ID")
	var crossing_polygon: Array[Vector2i] = [starter,starter+Vector2i(6,6),starter+Vector2i(0,6),starter+Vector2i(6,0)]
	_assert(not manager.plan("field",crossing_polygon).ok,"Self-intersecting polygon rejected")
	var pen := P03Fixtures.plan_near(manager,"enclosure",starter)
	_assert(pen.ok,"Enclosure has a fenced boundary and access")
	if pen.ok:
		var record: Dictionary = data.edits.infrastructure[pen.id]
		_assert(record.capacity>0 and WorldGrid.can_traverse(data,record.access),"Enclosure capacity and reachable gate")
	var unchanged := data.edits.duplicate(true)
	var art := AssetRegistry.new()
	_assert(art.replace_building_visual("workshop","complete","res://assets/art_direction/workshop_aged.glb"),"Replace building GLB")
	var prior_fence := art.fence_visual()
	_assert(art.replace_fence_visual("res://resources/world/fence_rail_hewn.tres") and art.fence_visual()!=prior_fence,"Replace fence mesh")
	_assert(data.edits==unchanged,"Visual replacement leaves records and occupancy unchanged")
	var serializer := WorldSerializer.new()
	var filename := "user://p03-validation.world"
	_assert(serializer.save(data,filename),"Save schema 2 snapshot")
	var loaded := serializer.load_world(filename)
	_assert(loaded!=null and loaded.edits==data.edits,"Reload exact structure, grade, gate and infrastructure state "+serializer.error)
	if fence.ok:
		var cell: Vector2i = data.edits.infrastructure[fence.id].route[0]
		_assert(manager.demolish(fence.id) and not ConstructionOccupancy.has_kind(data,cell,"fence"),"Fence demolition removes dependent gate records and traversal barriers")
	_assert(manager.demolish(placed.id,true) and not data.edits.occupancy.has(WorldGrid.index(original,data.config.size)),"Confirmed removal releases occupancy")
	_assert(data.edits.cancelled[placed.id].stage==5,"Removal retains an explicit cancelled lifecycle record")
	_legacy()
	print("P03 RESULTS: %d checks, %d failures." % [count,failed])
	quit(0 if failed==0 else 1)


func _legacy() -> void:
	var old := WorldGenerator.new().generate(WorldConfig.new())
	old.create_building("legacy-hut","jhupro",old.starting_site-Vector2i(2,2))
	var edits := old.edits.duplicate(true)
	for key in ["cancelled","infrastructure","sequence"]:
		edits.erase(key)
	var payload := var_to_bytes({"base":old.base_snapshot(),"edits":edits})
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	var path := "user://p03-legacy-fixture.world"
	var file := FileAccess.open_compressed(path,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	file.store_32(WorldSerializer.MAGIC)
	file.store_32(1)
	file.store_32(payload.size())
	file.store_buffer(hash.finish())
	file.store_buffer(payload)
	file.close()
	var loaded := WorldSerializer.new().load_world(path)
	_assert(loaded!=null and loaded.edits.entities.has("legacy-hut") and loaded.edits.infrastructure.is_empty(),"Schema 1 loads without modifying its original file")
