class_name AnimalData
extends RefCounted


static func make(id: String, species: String, sex: String, position: Vector2,
		adult: bool = true, herd_id: String = "herd-001", lactating: bool = false) -> Dictionary:
	var def := AnimalDefinition.get_def(species)
	var juvenile_ticks := int(def.get("juvenile_ticks",480))
	return {
		"id": id,
		"species": species,
		"sex": sex,
		"age_ticks": juvenile_ticks if adult else 0,
		"life_stage": "adult" if adult else "juvenile",
		"health": 100.0,
		"hunger": 18.0,
		"thirst": 18.0,
		"energy": 85.0,
		"position": position,
		"target_position": position,
		"herd_id": herd_id,
		"pasture_id": "",
		"shelter_id": "",
		"activity": "idle",
		"reproductive_state": "none",
		"gestation_progress": 0,
		"breeding_cooldown": 0,
		"lactating": lactating and sex=="female" and adult,
		"milk_timer": 0,
		"manure_timer": 0,
		"milk_ready": 0,
		"manure_ready": 0,
		"parent_ids": [],
		"move_cooldown": 0,
	}
