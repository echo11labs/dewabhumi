class_name SaveSlotManager
extends RefCounted

const DIR := "user://saves"
const GAME_VERSION := "P06"


static func ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))


static func slot_path(slot_name: String) -> String:
	var clean := slot_name.strip_edges().to_lower().replace(" ","_")
	var safe := ""
	for i in clean.length():
		var c := clean[i]
		if (c>="a" and c<="z") or (c>="0" and c<="9") or c in ["_","-"]:
			safe += c
	if safe.is_empty():
		safe = "settlement"
	return "%s/%s.world" % [DIR,safe]


static func save_slot(slot_name: String, world: WorldData, sim: SettlementSimulation) -> Dictionary:
	ensure_dir()
	var path := slot_path(slot_name)
	var ser := WorldSerializer.new()
	if not ser.save(world,path):
		return {"ok":false,"error":ser.error,"path":path}
	var stage := SettlementProgression.current_stage(sim)
	var meta := {
		"slot": path.get_file().get_basename(),
		"settlement_name": str(sim.state.get("settlement_name",slot_name)),
		"seed": int(world.config.seed),
		"population": sim.state.people.size(),
		"stage": str(stage.name),
		"in_game_date": SeasonalCalendar.format_date(sim.state.calendar),
		"timestamp": Time.get_datetime_string_from_system(false,true),
		"unix_time": Time.get_unix_time_from_system(),
		"game_version": GAME_VERSION,
	}
	var f := FileAccess.open(path+".meta.json",FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify(meta))
		f.close()
	return {"ok":true,"path":path,"meta":meta}


static func list_slots() -> Array[Dictionary]:
	ensure_dir()
	var result: Array[Dictionary] = []
	var da := DirAccess.open(DIR)
	if da==null:
		return result
	da.list_dir_begin()
	var fname := da.get_next()
	while not fname.is_empty():
		if not da.current_is_dir() and fname.ends_with(".world"):
			var path := "%s/%s" % [DIR,fname]
			var meta_path := path+".meta.json"
			var meta := {"slot":fname.get_basename(),"settlement_name":fname.get_basename(),"seed":0,"population":0,"stage":"Unknown","in_game_date":"","timestamp":"","unix_time":0,"game_version":"?"}
			if FileAccess.file_exists(meta_path):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
				if parsed is Dictionary:
					meta.merge(parsed,true)
			meta["path"] = path
			result.append(meta)
		fname = da.get_next()
	da.list_dir_end()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("unix_time",0))>int(b.get("unix_time",0)))
	return result


static func latest_valid_save() -> String:
	for entry: Dictionary in list_slots():
		if FileAccess.file_exists(str(entry.path)):
			return str(entry.path)
	for legacy: String in ["user://p05-settlement.world","user://p04-settlement.world"]:
		if FileAccess.file_exists(legacy):
			return legacy
	return ""


static func delete_slot(path: String) -> bool:
	var ok := true
	if FileAccess.file_exists(path):
		ok = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK
	if FileAccess.file_exists(path+".meta.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".meta.json"))
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".bak"))
	return ok
