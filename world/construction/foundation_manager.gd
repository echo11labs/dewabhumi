class_name FoundationManager
extends RefCounted


static func grade(data: WorldData, cells: Array[Vector2i]) -> PackedInt32Array:
	var indices := PackedInt32Array()
	var low := INF
	var high := -INF
	var total := 0.0
	for cell in cells:
		var index := WorldGrid.index(cell,data.config.size)
		indices.append(index)
		var height := data.cell_height(index)
		total += height
		low = minf(low,height)
		high = maxf(high,height)
	if high-low < .035:
		return PackedInt32Array()
	var level := total/indices.size()
	for index in indices:
		var old := data.cell_height(index)
		# A partial grade limits the grade step at the unmodified perimeter.
		var height := lerpf(old,level,.77)
		data.set_terrain_height(WorldGrid.coordinates(index,data.config.size),height)
	return indices
