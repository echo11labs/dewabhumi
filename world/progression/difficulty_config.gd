class_name DifficultyConfig
extends RefCounted

const PRESETS := {
	"Relaxed": {
		"id": "Relaxed",
		"starting_food_mult": 1.5,
		"starting_timber_mult": 1.4,
		"consumption_mult": 0.8,
		"yield_mult": 1.25,
		"spoilage_mult": 0.6,
	},
	"Standard": {
		"id": "Standard",
		"starting_food_mult": 1.0,
		"starting_timber_mult": 1.0,
		"consumption_mult": 1.0,
		"yield_mult": 1.0,
		"spoilage_mult": 1.0,
	},
	"Challenging": {
		"id": "Challenging",
		"starting_food_mult": 0.8,
		"starting_timber_mult": 0.85,
		"consumption_mult": 1.15,
		"yield_mult": 0.85,
		"spoilage_mult": 1.35,
	},
}


static func get_preset(name: String) -> Dictionary:
	return PRESETS.get(name,PRESETS["Standard"]).duplicate(true)


static func preset_names() -> PackedStringArray:
	return PackedStringArray(["Relaxed","Standard","Challenging","Custom"])
