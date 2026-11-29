class_name CropField
extends RefCounted

const STATES := [
	"undesignated",
	"designated",
	"awaiting_preparation",
	"soil_preparation",
	"awaiting_seeds",
	"sowing",
	"germination",
	"vegetative_growth",
	"mature_crop",
	"harvesting",
	"harvested",
	"fallow",
]


static func make(world: WorldData, state: Dictionary, record: Dictionary) -> Dictionary:
	var cells: Array = record.get("cells",[])
	var avg := SoilSystem.field_averages(world,state,cells)
	var near_water := SoilSystem.has_freshwater_near(world,cells)
	return {
		"id": str(record.id),
		"boundary": record.get("points",[]).duplicate(),
		"cells": cells.duplicate(),
		"area": cells.size(),
		"crop_id": "",
		"fertility": float(avg.fertility),
		"moisture": float(avg.moisture),
		"drainage": float(avg.drainage),
		"near_water": near_water,
		"prep_progress": 0,
		"sow_progress": 0,
		"growth_progress": 0.0,
		"harvest_progress": 0,
		"assigned_workers": [],
		"required_seeds": 0,
		"seeds_delivered": 0,
		"expected_yield": 0,
		"harvested_yield": 0,
		"state": "designated",
		"irrigated": false,
		"irrigation_timer": 0,
		"fertilized": false,
		"tended": false,
		"fallow_requested": false,
		"problems": ["No crop assigned"],
		"cycle_count": 0,
		"last_harvest_tick": -1,
	}


static func visual_stage(field: Dictionary) -> String:
	match str(field.get("state","designated")):
		"designated","awaiting_preparation","soil_preparation","fallow":
			return "prepared" if int(field.get("prep_progress",0))>0 else "soil"
		"awaiting_seeds","sowing":
			return "prepared"
		"germination":
			return "seedling"
		"vegetative_growth":
			var def := CropDefinition.get_def(str(field.get("crop_id","")))
			var duration := maxf(1.0,float(def.get("duration",240)))
			var ratio := float(field.get("growth_progress",0.0))/duration
			return "growing" if ratio<0.65 else "mature_green"
		"mature_crop","harvesting":
			var def := CropDefinition.get_def(str(field.get("crop_id","")))
			return "mature_gold" if bool(def.get("gold_mature",true)) else "mature_green"
		"harvested":
			return "harvested"
		_:
			return "soil"
