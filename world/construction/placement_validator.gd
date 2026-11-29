class_name PlacementValidator
extends RefCounted


static func footprint(definition: Dictionary, rotation: int) -> Vector2i:
	var size: Vector2i = definition.footprint
	return Vector2i(size.y,size.x) if posmod(rotation,2)==1 else size


static func building(data: WorldData, id: String, origin: Vector2i, rotation: int) -> Dictionary:
	var spec := AssetRegistry.building(id)
	if spec.is_empty() or spec.get("tool","building")!="building":
		return fail("Unknown building.")
	var dimensions := footprint(spec,rotation)
	var cells: Array[Vector2i] = []
	var low := INF
	var high := -INF
	for z in dimensions.y:
		for x in dimensions.x:
			var cell := origin+Vector2i(x,z)
			var index := WorldGrid.index(cell,data.config.size)
			if index<0:
				return fail("Part of the footprint is outside the valley.")
			if data.water[index]>0:
				return fail("The footprint crosses water.")
			if data.edits.occupancy.has(index):
				return fail("Another building occupies this cell.")
			if not ConstructionOccupancy.entries(data,cell).is_empty():
				return fail("The footprint overlaps infrastructure.")
			if blocked_resource(data,cell):
				return fail("A protected natural resource blocks the footprint.")
			if data.effective_slope(index)>float(spec.placement.max_slope):
				return fail("The slope exceeds this building's limit.")
			if data.drainage[index]<92:
				return fail("The ground is too wet for a foundation.")
			var height := data.cell_height(index)
			low = minf(low,height)
			high = maxf(high,height)
			cells.append(cell)
	if high-low>float(spec.placement.max_relief):
		return fail("The foundation height variation exceeds the grading limit.")
	var accessible := false
	for z in range(-1,dimensions.y+1):
		for x in range(-1,dimensions.x+1):
			if (x==-1 or x==dimensions.x)==(z==-1 or z==dimensions.y):
				continue
			if WorldGrid.can_traverse(data,origin+Vector2i(x,z)):
				accessible = true
	if spec.placement.get("requires_access",true) and not accessible:
		return fail("Leave a traversable entrance beside the footprint.")
	return {"ok":true,"reason":"Ready to place.","cells":cells,"relief":high-low}


static func blocked_resource(data: WorldData, cell: Vector2i) -> bool:
	var id: String = data.blocker_by_cell.get(cell,"")
	return not id.is_empty() and data.resource_state(id).available


static func fail(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}
