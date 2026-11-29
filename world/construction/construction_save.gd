class_name ConstructionSave
extends RefCounted


static func migrate_legacy(edits: Dictionary) -> void:
	# Legacy snapshots imply a completed building with zero rotation.
	for key in ["infrastructure","cancelled"]:
		edits[key] = {}
	edits.sequence = {"next":1}


static func restore(data: WorldData, edits: Dictionary) -> String:
	var sequence: Variant = edits.sequence.get("next")
	if typeof(sequence)!=TYPE_INT or sequence<1:
		return "Invalid construction ID sequence."
	for id in edits.infrastructure:
		var record: Variant = edits.infrastructure[id]
		if typeof(id)!=TYPE_STRING or typeof(record)!=TYPE_DICTIONARY or id!=record.get("id") or data.edits.entities.has(id):
			return "Invalid infrastructure identifier."
		var kind: Variant = record.get("kind")
		if kind not in ["road","fence","gate","bridge","field","enclosure"]:
			return "Unknown infrastructure type."
		for key in ["points","cells"]:
			if not _cell_list(record.get(key),data.config.size):
				return "Invalid infrastructure coordinates."
		if record.get("width") not in [1,3]:
			return "Invalid infrastructure width."
		if kind in ["road","fence"] and not _cell_list(record.get("route"),data.config.size):
			return "Invalid infrastructure route."
		if kind=="gate" and (record.cells.size()!=1 or typeof(record.get("open"))!=TYPE_BOOL):
			return "Invalid gate state."
		if kind=="bridge" and (not is_finite(float(record.get("deck",NAN))) or record.cells.size()<4 or record.cells.size()>23):
			return "Invalid bridge deck."
		if kind=="enclosure" and (not _cell_list(record.get("boundary"),data.config.size) or record.get("access") not in record.boundary):
			return "Invalid enclosure boundary."
		data.edits.infrastructure[id] = record
	ConstructionOccupancy.rebuild(data)
	for record in data.edits.infrastructure.values():
		if record.kind=="gate" and not ConstructionOccupancy.has_kind(data,record.cells[0],"fence"):
			return "Gate has no saved fence."
	data.edits.sequence = {"next":sequence}
	data.edits.cancelled = edits.cancelled
	return ""


static func _cell_list(values: Variant, size: int) -> bool:
	if typeof(values)!=TYPE_ARRAY or values.is_empty() or values.size()>size*size:
		return false
	for cell in values:
		if typeof(cell)!=TYPE_VECTOR2I or WorldGrid.index(cell,size)<0:
			return false
	return true
