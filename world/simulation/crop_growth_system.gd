class_name CropGrowthSystem
extends RefCounted


static func update_field(field: Dictionary, calendar: Dictionary, step_ticks: int) -> void:
	var st := str(field.get("state","designated"))
	if st not in ["germination","vegetative_growth"]:
		return
	var crop_id := str(field.get("crop_id",""))
	var def := CropDefinition.get_def(crop_id)
	if def.is_empty():
		return
	var season := str(calendar.get("season","spring"))
	var season_ok := CropDefinition.is_suitable_season(crop_id,season)
	var season_mod := 1.0 if season_ok else (0.15 if season=="winter" and crop_id!="barley" else 0.55)
	var moisture := float(field.get("moisture",0.5))
	var min_m := float(def.get("min_moisture",0.2))
	var max_m := float(def.get("max_moisture",0.85))
	var moisture_mod := 1.0
	if moisture<min_m:
		moisture_mod = clampf(moisture/maxf(0.05,min_m),0.15,1.0)
	elif moisture>max_m:
		moisture_mod = clampf(1.0-(moisture-max_m)/maxf(0.05,1.0-max_m),0.25,1.0)
	var fertility := float(field.get("fertility",0.5))
	var min_f := float(def.get("min_fertility",0.2))
	var fertility_mod := clampf(fertility/maxf(0.1,min_f),0.30,1.25)
	var tend_mod := 1.15 if bool(field.get("tended",false)) else 1.0
	var rate := clampf(season_mod*moisture_mod*fertility_mod*tend_mod,0.0,1.5)
	var duration := maxf(1.0,float(def.get("duration",240)))
	var next_growth := clampf(float(field.get("growth_progress",0.0))+float(step_ticks)*rate,0.0,duration)
	field.growth_progress = next_growth
	var ratio := next_growth/duration
	if ratio>=1.0:
		field.state = "mature_crop"
	elif ratio>=0.20:
		field.state = "vegetative_growth"
	else:
		field.state = "germination"
	field.expected_yield = compute_expected_yield(field,def,moisture_mod,fertility_mod)


static func compute_expected_yield(field: Dictionary, def: Dictionary, moisture_mod: float = 1.0, fertility_mod: float = 1.0) -> int:
	if def.is_empty():
		return 0
	var area := int(field.get("area",0))
	var base := float(area)*float(def.get("yield_per_cell",1.3))
	var quality := clampf(moisture_mod*fertility_mod,0.25,1.25)
	return maxi(1,roundi(base*quality))
