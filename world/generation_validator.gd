class_name GenerationValidator
extends RefCounted


static func validate(data: WorldData) -> String:
	var size := data.config.size
	var count := size*size
	if data.height.size()!=count or data.slope.size()!=count:
		return "Elevation or slope dimensions are invalid."
	for layer in WorldData.BYTE_LAYERS:
		if data.get(layer).size()!=count:
			return "Invalid layer dimensions: "+layer
	var water_count := 0
	for i in count:
		if not is_finite(data.height[i]) or data.height[i]<0.0 or data.height[i]>31.0:
			return "A terrain elevation is invalid."
		if not is_finite(data.slope[i]) or data.slope[i]<0.0 or data.biome[i]>=BiomeGenerator.count():
			return "A terrain slope or biome is invalid."
		if data.water[i]>1 or data.buildability[i]>BuildabilityAnalyzer.RESOURCE:
			return "A terrain classification is invalid."
		if data.water[i]>0:
			water_count += 1
			if data.traversal[i]!=0 or data.buildability[i]!=BuildabilityAnalyzer.WATER:
				return "Water must be blocked for traversal and construction."
	if data.rivers.size()!=2 or data.access.is_empty() or data.crossings.is_empty():
		return "The valley needs a trunk, a tributary, a crossing and freshwater access."
	for river in data.rivers:
		var points: PackedVector3Array = river.points
		var widths: PackedFloat32Array = river.widths
		if points.size()!=widths.size() or points.is_empty():
			return "River samples and widths do not match."
		for i in points.size():
			var point := points[i]
			var cell := Vector2i(roundi(point.x),roundi(point.z))
			var offset := WorldGrid.index(cell,size)
			if offset<0 or data.water[offset]==0 or data.height[offset]>=point.y or widths[i]<1.0:
				return "A river sample is outside its channel."
			if i>0 and (points[i-1].distance_to(point)>3.0 or point.y>points[i-1].y+.001):
				return "A river segment is disconnected or uphill."
	var tributary: PackedVector3Array = data.rivers[1].points
	var trunk: PackedVector3Array = data.rivers[0].points
	if tributary[-1]!=trunk[HydrologyGenerator.JOIN_ROW]:
		return "The tributary and trunk must meet at the same surface."
	if water_count!=_reachable_water(data,WorldGrid.index(Vector2i(roundi(trunk[0].x),0),size)):
		return "The river mask has disconnected water cells."
	var start := WorldGrid.index(data.starting_site,size)
	if start<0 or not BuildabilityAnalyzer.can_place(data,data.starting_site-Vector2i(2,2),Vector2i(4,4)):
		return "No valid starting foundation was found."
	if data.resource_by_id.size()!=data.resources.size() or data.vegetation_by_id.size()!=data.vegetation.size():
		return "Resource or vegetation identifiers are duplicated."
	for record in data.resources:
		var i := WorldGrid.index(record.cell,size)
		if i<0 or data.water[i]>0 or record.quantity<=0 or record.quantity>record.capacity:
			return "A generated resource is invalid."
	for plant in data.vegetation:
		var i := WorldGrid.index(plant.cell,size)
		if i<0 or data.water[i]>0 or data.slope[i]>.47 or plant.cell.distance_squared_to(data.starting_site)<484:
			return "Vegetation crossed a placement exclusion."
		if not plant.resource.is_empty():
			var resource: Dictionary = data.resource_by_id.get(plant.resource,{})
			if resource.get("cell",Vector2i(-1,-1))!=plant.cell:
				return "Vegetation and timber records are out of sync."
	return ""


static func _reachable_water(data: WorldData, start: int) -> int:
	var size := data.config.size
	var seen := PackedByteArray()
	seen.resize(size*size)
	var queue := PackedInt32Array([start])
	seen[start] = 1
	var cursor := 0
	while cursor<queue.size():
		var index := queue[cursor]
		cursor += 1
		var point := WorldGrid.coordinates(index,size)
		for direction in WorldGrid.CARDINAL:
			var neighbour := WorldGrid.index(point+direction,size)
			if neighbour>=0 and data.water[neighbour]>0 and seen[neighbour]==0:
				seen[neighbour] = 1
				queue.append(neighbour)
	return queue.size()

