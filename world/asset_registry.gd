class_name AssetRegistry
extends RefCounted

const BUILDINGS := preload("res://resources/world/building_definitions.tres")
const VEGETATION := preload("res://resources/world/vegetation_definitions.tres")
const BUILDING_VISUAL_FILE := "res://resources/world/building_visuals.tres"
const VEGETATION_VISUAL_FILE := "res://resources/world/vegetation_visuals.tres"

var overrides: Dictionary = {}
var building_visuals: WorldDefinitionTable
var vegetation_visuals: WorldDefinitionTable


static func building(id: String) -> Dictionary:
	return BUILDINGS.entries.get(id,{}).duplicate(true)


func _building_choices(id: String) -> Dictionary:
	if building_visuals==null:
		building_visuals = load(BUILDING_VISUAL_FILE) as WorldDefinitionTable
	return building_visuals.entries.get(id,{}) if building_visuals!=null else {}


func building_visual(id: String, stage: String = "complete") -> PackedScene:
	var path: String = overrides.get(id+":"+stage,_building_choices(id).get(stage,""))
	return load(path) as PackedScene if not path.is_empty() else null


func replace_building_visual(id: String, stage: String, path: String) -> bool:
	if building(id).is_empty() or not _building_choices(id).has(stage) or not ResourceLoader.exists(path,"PackedScene"):
		return false
	var scene := load(path) as PackedScene
	if scene==null:
		return false
	var node := scene.instantiate()
	var valid := node is Node3D
	node.free()
	if not valid:
		return false
	overrides[id+":"+stage] = path
	return true


static func vegetation_yield(id: String) -> int:
	return int(VEGETATION.entries.get(id,{}).get("yield",0))


static func vegetation_definition(id: String) -> Dictionary:
	var definition: Dictionary = VEGETATION.entries.get(id,{})
	if definition.is_empty():
		return {}
	var result := definition.duplicate()
	result.id = id
	result.growth = ["tree5","tree6","tree7"] if result.yield>0 else []
	return result


func vegetation_visual(id: String) -> Dictionary:
	if vegetation_visuals==null:
		vegetation_visuals = load(VEGETATION_VISUAL_FILE) as WorldDefinitionTable
	if vegetation_visuals==null:
		return {}
	var definition: Dictionary = vegetation_visuals.entries.get(id,{})
	if definition.is_empty():
		return {}
	var result := definition.duplicate()
	result.material_variants = result.get("material_variants",[])
	return result


static func catalogue_ids() -> PackedStringArray:
	return PackedStringArray(BUILDINGS.entries.keys())


var fence_visual_path := "res://resources/world/fence_rail.tres"
var crop_visual_paths := {
	"seedling": "res://assets/recovery/seedling.glb",
	"growing": "res://assets/recovery/millet.glb",
	"mature_green": "res://assets/art_direction/green_crop.glb",
	"mature_gold": "res://assets/art_direction/gold_crop.glb",
	"harvested": "res://assets/recovery/stubble.glb",
}
var animal_visual_paths := {
	"cattle": "res://assets/production/animals/cattle_visual.tscn",
}


func replace_fence_visual(path: String) -> bool:
	if not ResourceLoader.exists(path,"Mesh") or not load(path) is Mesh:
		return false
	fence_visual_path = path
	return true


func fence_visual() -> Mesh:
	return load(fence_visual_path) as Mesh


func crop_visual(stage: String) -> PackedScene:
	var path: String = overrides.get("crop:"+stage,crop_visual_paths.get(stage,""))
	return load(path) as PackedScene if not path.is_empty() else null


func replace_crop_visual(stage: String, path: String) -> bool:
	if not crop_visual_paths.has(stage) or not ResourceLoader.exists(path,"PackedScene"):
		return false
	var scene := load(path) as PackedScene
	if scene==null:
		return false
	var node := scene.instantiate()
	var valid := node is Node3D
	node.free()
	if not valid:
		return false
	overrides["crop:"+stage] = path
	return true


func animal_visual(species: String) -> PackedScene:
	var path: String = overrides.get("animal:"+species,animal_visual_paths.get(species,""))
	return load(path) as PackedScene if not path.is_empty() else null


func replace_animal_visual(species: String, path: String) -> bool:
	if not animal_visual_paths.has(species) or not ResourceLoader.exists(path,"PackedScene"):
		return false
	var scene := load(path) as PackedScene
	if scene==null:
		return false
	var node := scene.instantiate()
	var valid := node is Node3D
	node.free()
	if not valid:
		return false
	overrides["animal:"+species] = path
	return true
