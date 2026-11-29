class_name WorldSerializer
extends RefCounted

const MAGIC := 0x44574257
const SCHEMA_VERSION := 4
const MAX_BYTES := 32*1024*1024

var error := ""


func save(data: WorldData, path: String) -> bool:
	error = ""
	var payload := var_to_bytes({"base":data.base_snapshot(),"edits":data.edits,"simulation":data.simulation})
	if payload.size()>MAX_BYTES:
		error = "The world exceeds the supported save size."
		return false
	var temporary := path+".tmp"
	var writer := FileAccess.open_compressed(temporary,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if writer==null:
		error = "Could not open the temporary world file."
		return false
	writer.store_32(MAGIC)
	writer.store_32(SCHEMA_VERSION)
	writer.store_32(payload.size())
	writer.store_buffer(_sha256(payload))
	writer.store_buffer(payload)
	writer.flush()
	var write_error := writer.get_error()
	writer.close()
	if write_error!=OK:
		error = "Writing the world failed. The previous save is preserved."
		return false
	var target := ProjectSettings.globalize_path(path)
	var backup := target+".bak"
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(target,backup)!=OK:
			error = "Could not archive the previous save."
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),target)!=OK:
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup,target)
		error = "Could not publish the world file."
		return false
	return true


func load_world(path: String) -> WorldData:
	error = ""
	var reader := FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if reader==null or reader.get_length()<44 or reader.get_length()>MAX_BYTES+44:
		return _fail("The world file is missing, unreadable or too large.")
	if reader.get_32()!=MAGIC:
		return _fail("This file is not a Dewabhumi world.")
	var version := reader.get_32()
	if version not in [1,2,3,SCHEMA_VERSION]:
		return _fail("World schema %d requires an explicit compatible migration." % version)
	var length := reader.get_32()
	if length!=reader.get_length()-44:
		return _fail("The world payload is truncated.")
	var expected := reader.get_buffer(32)
	var payload := reader.get_buffer(length)
	if expected!=_sha256(payload):
		return _fail("World checksum failed.")
	var snapshot: Variant = bytes_to_var(payload)
	if typeof(snapshot)!=TYPE_DICTIONARY or typeof(snapshot.get("base"))!=TYPE_DICTIONARY or typeof(snapshot.get("edits"))!=TYPE_DICTIONARY:
		return _fail("The save payload has an invalid shape.")
	if version==1:
		ConstructionSave.migrate_legacy(snapshot.edits)
	var restored := _restore(snapshot.base,snapshot.edits)
	if restored==null or version<3:
		return restored
	var simulation: Variant = snapshot.get("simulation")
	if not SettlementSave.valid(simulation,restored):
		return _fail("The simulation state contains invalid records or reservations.")
	restored.simulation = simulation
	return restored


func _restore(base: Dictionary, edits: Dictionary) -> WorldData:
	if base.get("generator")!=WorldData.GENERATOR_VERSION:
		return _fail("This generator revision requires a compatible reader. The base file was preserved.")
	if typeof(base.get("config"))!=TYPE_DICTIONARY:
		return _fail("The saved generation configuration is missing.")
	var config := WorldConfig.from_snapshot(base.config)
	if config==null:
		return _fail("The saved generation configuration is invalid.")
	var data := WorldData.new()
	data.config = config
	for key in ["height","slope"]:
		if typeof(base.get(key))!=TYPE_PACKED_FLOAT32_ARRAY:
			return _fail("Invalid float layer.")
		data.set(key,base[key])
	for key in WorldData.BYTE_LAYERS:
		if typeof(base.get(key))!=TYPE_PACKED_BYTE_ARRAY:
			return _fail("Invalid byte layer.")
		data.set(key,base[key])
	for key in ["rivers","resources","vegetation","candidates"]:
		if typeof(base.get(key))!=TYPE_ARRAY:
			return _fail("Invalid world record list.")
		for record in base[key]:
			if typeof(record)!=TYPE_DICTIONARY:
				return _fail("Invalid world record.")
			if key in ["resources","vegetation"] and (typeof(record.get("id"))!=TYPE_STRING or typeof(record.get("cell"))!=TYPE_VECTOR2I):
				return _fail("Invalid entity identifier or coordinates.")
			if key=="resources" and (typeof(record.get("quantity"))!=TYPE_INT or typeof(record.get("capacity"))!=TYPE_INT or
				typeof(record.get("blocking"))!=TYPE_BOOL or typeof(record.get("available"))!=TYPE_BOOL or typeof(record.get("type"))!=TYPE_STRING):
				return _fail("Invalid resource definition.")
			if key=="vegetation" and (typeof(record.get("definition"))!=TYPE_STRING or typeof(record.get("resource"))!=TYPE_STRING or
				typeof(record.get("scale"))!=TYPE_FLOAT or typeof(record.get("yaw"))!=TYPE_FLOAT or AssetRegistry.vegetation_definition(record.definition).is_empty()):
				return _fail("Invalid vegetation definition.")
			if key=="rivers" and (typeof(record.get("points"))!=TYPE_PACKED_VECTOR3_ARRAY or typeof(record.get("widths"))!=TYPE_PACKED_FLOAT32_ARRAY):
				return _fail("Invalid watershed recipe.")
		# Typed array assignment works with both current and older Variant array encodings.
		data.get(key).assign(base[key])
	for key in ["crossings","access"]:
		if typeof(base.get(key))!=TYPE_ARRAY:
			return _fail("Invalid crossing or water access list.")
		for cell in base[key]:
			if typeof(cell)!=TYPE_VECTOR2I or WorldGrid.index(cell,config.size)<0:
				return _fail("Water access lies out of bounds.")
		data.get(key).assign(base[key])
	if typeof(base.get("start"))!=TYPE_VECTOR2I:
		return _fail("The starting location is missing.")
	data.starting_site = base.start
	data.rebuild_indices()
	var validation := GenerationValidator.validate(data)
	if not validation.is_empty():
		return _fail(validation)
	for key in data.edits:
		if typeof(edits.get(key))!=TYPE_DICTIONARY:
			return _fail("A world modification layer is invalid.")
	for index in edits.terrain:
		if typeof(index)!=TYPE_INT or index<0 or index>=data.height.size() or typeof(edits.terrain[index]) not in [TYPE_FLOAT,TYPE_INT] 				or not data.set_terrain_height(WorldGrid.coordinates(index,config.size),edits.terrain[index]):
			return _fail("Invalid terrain modification.")
	for index in edits.occupancy:
		if typeof(index)!=TYPE_INT or index<0 or index>=data.height.size() or typeof(edits.occupancy[index])!=TYPE_STRING or edits.occupancy[index].is_empty():
			return _fail("Invalid occupancy modification.")
		data.edits.occupancy[index] = edits.occupancy[index]
	for id in edits.resources:
		if typeof(id)!=TYPE_STRING or typeof(edits.resources[id])!=TYPE_DICTIONARY or typeof(edits.resources[id].get("quantity"))!=TYPE_INT 				or not data.set_resource_quantity(id,edits.resources[id].quantity):
			return _fail("Invalid resource modification.")
	for id in edits.entities:
		var entry: Variant = edits.entities[id]
		if typeof(id)!=TYPE_STRING or id.is_empty() or typeof(entry)!=TYPE_DICTIONARY or typeof(entry.get("definition"))!=TYPE_STRING 				or typeof(entry.get("origin"))!=TYPE_VECTOR2I or AssetRegistry.building(entry.definition).is_empty():
			return _fail("Invalid building record.")
		var rotation: Variant = entry.get("rotation",0)
		var stage: Variant = entry.get("stage",4)
		if typeof(rotation)!=TYPE_INT or rotation<0 or rotation>3 or typeof(stage)!=TYPE_INT or stage<0 or stage>4:
			return _fail("Invalid building stage or rotation.")
		var footprint := PlacementValidator.footprint(AssetRegistry.building(entry.definition),rotation)
		for y in footprint.y:
			for x in footprint.x:
				var index := WorldGrid.index(entry.origin+Vector2i(x,y),config.size)
				if index<0 or data.edits.occupancy.get(index,"")!=id:
					return _fail("Building and occupancy records differ.")
		data.edits.entities[id] = {"id":id,"definition":entry.definition,"origin":entry.origin}
		if entry.has("stage"):
			data.edits.entities[id].stage = stage
		if entry.has("rotation"):
			data.edits.entities[id].rotation = rotation
	var construction_error := ConstructionSave.restore(data,edits)
	if not construction_error.is_empty():
		return _fail(construction_error)
	return data


func _sha256(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()


func _fail(message: String) -> WorldData:
	error = message
	return null

