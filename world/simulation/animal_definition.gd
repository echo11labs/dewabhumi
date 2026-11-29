class_name AnimalDefinition
extends RefCounted

const TABLE := preload("res://resources/world/animal_definitions.tres")


static func ids() -> PackedStringArray:
	return PackedStringArray(TABLE.entries.keys())


static func get_def(species: String) -> Dictionary:
	return TABLE.entries.get(species,{}).duplicate(true)


static func has(species: String) -> bool:
	return TABLE.entries.has(species)
