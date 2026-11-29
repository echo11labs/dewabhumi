class_name ConstructionManager
extends RefCounted

signal changed(ids: PackedStringArray, terrain_indices: PackedInt32Array)
const STAGES := ["Planned","Foundation","Structural frame","Walls and roofing","Completed","Cancelled"]

var data: WorldData
var last_validation_usec := 0
var last_update_usec := 0
var placement_constraint: Callable


func _init(world_data: WorldData) -> void:
	data = world_data


func validate_building(definition: String, origin: Vector2i, rotation: int) -> Dictionary:
	var result := PlacementValidator.building(data,definition,origin,rotation)
	if result.ok and placement_constraint.is_valid():
		var failure: String = placement_constraint.call(result.cells)
		if not failure.is_empty():
			return PlacementValidator.fail(failure)
	return result


func build(definition: String, origin: Vector2i, rotation: int) -> Dictionary:
	var start := Time.get_ticks_usec()
	var placement := validate_building(definition,origin,rotation)
	last_validation_usec = Time.get_ticks_usec()-start
	if not placement.ok:
		return placement
	var update := Time.get_ticks_usec()
	var id := _next_id()
	for cell in placement.cells:
		data.set_occupant(cell,id)
	data.edits.entities[id] = {"id":id,"definition":definition,"origin":origin,
		"rotation":posmod(rotation,4),"stage":0}
	last_update_usec = Time.get_ticks_usec()-update
	changed.emit(PackedStringArray([id]),PackedInt32Array())
	return {"ok":true,"id":id,"reason":"Construction site placed."}


func plan(kind: String, points: Array[Vector2i], width: int = 1, edit_id: String = "") -> Dictionary:
	if not edit_id.is_empty():
		if not data.edits.infrastructure.has(edit_id) or data.edits.infrastructure[edit_id].kind!=kind or kind not in ["road","field"]:
			return PlacementValidator.fail("Only existing roads and fields can be redrawn.")
	var start := Time.get_ticks_usec()
	var result := InfrastructurePlans.validate(data,kind,points,width,edit_id)
	last_validation_usec = Time.get_ticks_usec()-start
	if not result.ok:
		return result
	var update := Time.get_ticks_usec()
	var id := edit_id if not edit_id.is_empty() else _next_id()
	if not edit_id.is_empty():
		ConstructionOccupancy.unindex_record(data,data.edits.infrastructure[id])
	var record := {"id":id,"kind":kind,"points":points.duplicate(),"width":width}
	for key in ["cells","route","deck","fertility","moisture","boundary","access","capacity"]:
		if result.has(key):
			record[key] = result[key]
	if kind=="gate":
		record.open = true
	data.edits.infrastructure[id] = record
	ConstructionOccupancy.index_record(data,record)
	last_update_usec = Time.get_ticks_usec()-update
	changed.emit(PackedStringArray([id]),PackedInt32Array())
	result.id = id
	return result


func advance(id: String) -> bool:
	if not data.edits.entities.has(id):
		return false
	var record: Dictionary = data.edits.entities[id]
	var stage: int = record.get("stage",4)
	if stage>=4:
		return false
	var updates := PackedInt32Array()
	if stage==0:
		var cells: Array[Vector2i] = []
		var size := PlacementValidator.footprint(AssetRegistry.building(record.definition),record.get("rotation",0))
		for z in size.y:
			for x in size.x:
				cells.append(record.origin+Vector2i(x,z))
		updates = FoundationManager.grade(data,cells)
	record.stage = stage+1
	changed.emit(PackedStringArray([id]),updates)
	return true


func toggle_gate(id: String) -> bool:
	var record: Dictionary = data.edits.infrastructure.get(id,{})
	if record.get("kind")!="gate":
		return false
	record.open = not record.open
	changed.emit(PackedStringArray([id]),PackedInt32Array())
	return true


func needs_confirmation(id: String) -> bool:
	var entity: Dictionary = data.edits.entities.get(id,{})
	var infrastructure: Dictionary = data.edits.infrastructure.get(id,{})
	return (not entity.is_empty() and entity.get("stage",4)==4) or infrastructure.get("kind","") in ["bridge","road","enclosure"]


func demolish(id: String, confirmed: bool = false) -> bool:
	if needs_confirmation(id) and not confirmed:
		return false
	var ids := PackedStringArray([id])
	if data.edits.entities.has(id):
		var record: Dictionary = data.edits.entities[id]
		var size := PlacementValidator.footprint(AssetRegistry.building(record.definition),record.get("rotation",0))
		for z in size.y:
			for x in size.x:
				var index := WorldGrid.index(record.origin+Vector2i(x,z),data.config.size)
				if data.edits.occupancy.get(index)==id:
					data.edits.occupancy.erase(index)
		data.edits.entities.erase(id)
		data.edits.cancelled[id] = {"id":id,"definition":record.definition,"stage":5}
	elif data.edits.infrastructure.has(id):
		var record: Dictionary = data.edits.infrastructure[id]
		if record.kind=="fence":
			for cell in record.cells:
				for owner in ConstructionOccupancy.entries(data,cell):
					if data.edits.infrastructure[owner].kind=="gate" and owner not in ids:
						ids.append(owner)
		for removed in ids:
			ConstructionOccupancy.unindex_record(data,data.edits.infrastructure[removed])
			data.edits.infrastructure.erase(removed)
	else:
		return false
	changed.emit(ids,PackedInt32Array())
	return true


func _next_id() -> String:
	var id := "construction:%d:%d" % [data.config.seed,data.edits.sequence.next]
	data.edits.sequence.next += 1
	return id
