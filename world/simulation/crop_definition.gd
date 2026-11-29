class_name CropDefinition
extends RefCounted

const TABLE := preload("res://resources/world/crop_definitions.tres")
const INITIAL_CROPS := ["millet","rice","barley"]


static func ids() -> PackedStringArray:
	return PackedStringArray(TABLE.entries.keys())


static func get_def(crop_id: String) -> Dictionary:
	return TABLE.entries.get(crop_id,{}).duplicate(true)


static func has(crop_id: String) -> bool:
	return TABLE.entries.has(crop_id)


static func seed_for(crop_id: String) -> String:
	return str(TABLE.entries.get(crop_id,{}).get("seed",""))


static func harvest_for(crop_id: String) -> String:
	return str(TABLE.entries.get(crop_id,{}).get("harvest",""))


static func all_seed_kinds() -> PackedStringArray:
	var result := PackedStringArray()
	for id: String in TABLE.entries:
		var seed_kind := str(TABLE.entries[id].get("seed",""))
		if not seed_kind.is_empty() and seed_kind not in result:
			result.append(seed_kind)
	return result


static func all_harvest_kinds() -> PackedStringArray:
	var result := PackedStringArray()
	for id: String in TABLE.entries:
		var harvest_kind := str(TABLE.entries[id].get("harvest",""))
		if not harvest_kind.is_empty() and harvest_kind not in result:
			result.append(harvest_kind)
	return result


static func is_suitable_season(crop_id: String, season: String) -> bool:
	var def: Dictionary = TABLE.entries.get(crop_id,{})
	if def.is_empty():
		return false
	return season in def.get("seasons",[])
