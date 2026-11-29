class_name WorldData
extends RefCounted

const GENERATOR_VERSION := 1
const BYTE_LAYERS := ["water","biome","fertility","moisture","soil","drainage","agriculture","buildability","traversal"]

var simulation: Dictionary = {}
var config: WorldConfig
var height := PackedFloat32Array()
var slope := PackedFloat32Array()
var water := PackedByteArray()
var biome := PackedByteArray()
var fertility := PackedByteArray()
var moisture := PackedByteArray()
var soil := PackedByteArray()
var drainage := PackedByteArray()
var agriculture := PackedByteArray()
var buildability := PackedByteArray()
var traversal := PackedByteArray()
var rivers: Array[Dictionary] = []
var resources: Array[Dictionary] = []
var vegetation: Array[Dictionary] = []
var crossings: Array[Vector2i] = []
var access: Array[Vector2i] = []
var candidates: Array[Dictionary] = []
var starting_site := Vector2i(-1,-1)
# Overlays on the pinned generated foundation. Keys are flat indices or stable string IDs.
var edits: Dictionary = {"terrain":{}, "occupancy":{}, "resources":{}, "entities":{}, "infrastructure":{}, "sequence":{"next":1}, "cancelled":{}}
var chunks: ChunkManager
var resource_by_id: Dictionary = {}
var vegetation_by_id: Dictionary = {}
var blocker_by_cell: Dictionary = {}
var infrastructure_by_cell: Dictionary = {}


func initialize(settings: WorldConfig) -> void:
	config = settings
	var cells := config.size * config.size
	height.resize(cells)
	slope.resize(cells)
	for layer in BYTE_LAYERS:
		var values := PackedByteArray()
		values.resize(cells)
		set(layer,values)


func rebuild_indices() -> void:
	resource_by_id.clear()
	vegetation_by_id.clear()
	blocker_by_cell.clear()
	for record in resources:
		resource_by_id[record.id] = record
		if record.blocking:
			blocker_by_cell[record.cell] = record.id
	for plant in vegetation:
		vegetation_by_id[plant.id] = plant
	chunks = ChunkManager.new(self)


func resource_state(id: String) -> Dictionary:
	if not resource_by_id.has(id):
		return {}
	return edits.resources.get(id,resource_by_id[id])


func set_resource_quantity(id: String, quantity: int) -> bool:
	if not resource_by_id.has(id) or quantity < 0 or quantity > int(resource_by_id[id].capacity):
		return false
	var state: Dictionary = resource_by_id[id].duplicate()
	if quantity>0 and state.blocking and edits.occupancy.has(WorldGrid.index(state.cell,config.size)):
		return false
	state.quantity = quantity
	state.available = quantity > 0
	edits.resources[id] = state
	return true


func cell_height(index: int) -> float:
	return edits.terrain.get(index,height[index])


func effective_slope(index: int) -> float:
	var point := WorldGrid.coordinates(index, config.size)
	var west := WorldGrid.index(point-Vector2i(1,0),config.size)
	var east := WorldGrid.index(point+Vector2i(1,0),config.size)
	var north := WorldGrid.index(point-Vector2i(0,1),config.size)
	var south := WorldGrid.index(point+Vector2i(0,1),config.size)
	var dx := (cell_height(east if east>=0 else index)-cell_height(west if west>=0 else index)) / (2.0 if west>=0 and east>=0 else 1.0)
	var dz := (cell_height(south if south>=0 else index)-cell_height(north if north>=0 else index)) / (2.0 if north>=0 and south>=0 else 1.0)
	return Vector2(dx,dz).length()


func set_terrain_height(point: Vector2i, value: float) -> bool:
	var index := WorldGrid.index(point,config.size)
	if index<0 or water[index]>0 or not is_finite(value) or value<0.0 or value>40.0:
		return false
	edits.terrain[index] = value
	return true


func set_occupant(point: Vector2i, id: String) -> bool:
	var index := WorldGrid.index(point,config.size)
	if index<0:
		return false
	if id.is_empty():
		edits.occupancy.erase(index)
	else:
		if edits.occupancy.has(index):
			return false
		edits.occupancy[index] = id
	return true


func create_building(id: String, definition: String, origin: Vector2i) -> bool:
	var spec := AssetRegistry.building(definition)
	if id.is_empty() or spec.is_empty() or edits.entities.has(id) or not BuildabilityAnalyzer.can_place(self,origin,spec.footprint,spec.placement):
		return false
	for z in spec.footprint.y:
		for x in spec.footprint.x:
			set_occupant(origin+Vector2i(x,z),id)
	edits.entities[id] = {"id":id,"definition":definition,"origin":origin}
	return true


func base_snapshot() -> Dictionary:
	var result := {"config":config.snapshot(),"generator":GENERATOR_VERSION,"height":height,"slope":slope,
		"rivers":rivers,"resources":resources,"vegetation":vegetation,"crossings":crossings,
		"access":access,"candidates":candidates,"start":starting_site}
	for layer in BYTE_LAYERS:
		result[layer] = get(layer)
	return result


func fingerprint() -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(base_snapshot()))
	return hash.finish().hex_encode()


