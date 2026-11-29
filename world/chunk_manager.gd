class_name ChunkManager
extends RefCounted

var chunk_size: int
var world_size: int
var resource_ids: Dictionary = {}
var vegetation_ids: Dictionary = {}
var data_ref: WeakRef


func _init(data: WorldData) -> void:
	data_ref = weakref(data)
	chunk_size = data.config.chunk_size
	world_size = data.config.size
	for resource in data.resources:
		_add(resource_ids,coordinate(resource.cell),resource.id)
	for plant in data.vegetation:
		_add(vegetation_ids,coordinate(plant.cell),plant.id)


func _add(groups: Dictionary, chunk: Vector2i, id: String) -> void:
	if not groups.has(chunk):
		groups[chunk] = PackedStringArray()
	var ids: PackedStringArray = groups[chunk]
	ids.append(id)
	groups[chunk] = ids


func coordinate(cell: Vector2i) -> Vector2i:
	if WorldGrid.index(cell,world_size)<0:
		return Vector2i(-1,-1)
	return Vector2i(cell.x/chunk_size,cell.y/chunk_size)


func bounds(chunk: Vector2i) -> Rect2i:
	var origin := chunk * chunk_size
	return Rect2i(origin,Vector2i.ONE*chunk_size).intersection(Rect2i(0,0,world_size,world_size))


func cell_data(cell: Vector2i) -> Dictionary:
	var data := data_ref.get_ref() as WorldData
	var index := WorldGrid.index(cell,world_size)
	if data==null or index<0:
		return {}
	return {"height":data.cell_height(index),"slope":data.effective_slope(index),"water":data.water[index],
		"biome":data.biome[index],"soil":data.soil[index],"fertility":data.fertility[index],
		"moisture":data.moisture[index],"drainage":data.drainage[index],"agriculture":data.agriculture[index],
		"occupant":data.edits.occupancy.get(index,"")}
