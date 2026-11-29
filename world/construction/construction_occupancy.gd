class_name ConstructionOccupancy
extends RefCounted


static func entries(data: WorldData, cell: Vector2i) -> Array:
	return data.infrastructure_by_cell.get(WorldGrid.index(cell,data.config.size),[])


static func rebuild(data: WorldData) -> void:
	data.infrastructure_by_cell.clear()
	for record in data.edits.infrastructure.values():
		index_record(data,record)


static func index_record(data: WorldData, record: Dictionary) -> void:
	for cell: Vector2i in record.cells:
		var index := WorldGrid.index(cell,data.config.size)
		if not data.infrastructure_by_cell.has(index):
			data.infrastructure_by_cell[index] = []
		data.infrastructure_by_cell[index].append(record.id)


static func unindex_record(data: WorldData, record: Dictionary) -> void:
	for cell: Vector2i in record.cells:
		var index := WorldGrid.index(cell,data.config.size)
		var owners: Array = data.infrastructure_by_cell.get(index,[])
		owners.erase(record.id)
		if owners.is_empty():
			data.infrastructure_by_cell.erase(index)


static func has_kind(data: WorldData, cell: Vector2i, kind: String, ignore: String = "") -> bool:
	for id in entries(data,cell):
		if id!=ignore and data.edits.infrastructure[id].kind==kind:
			return true
	return false


static func allows_traversal(data: WorldData, cell: Vector2i) -> bool:
	var gate := false
	var barrier := false
	for id in entries(data,cell):
		var record: Dictionary = data.edits.infrastructure[id]
		if record.kind=="gate":
			gate = record.open
			barrier = true
		elif record.kind=="fence":
			barrier = true
		elif record.kind=="enclosure" and cell in record.boundary:
			barrier = true
			gate = gate or cell==record.access
	return not barrier or gate
