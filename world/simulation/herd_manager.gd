class_name HerdManager
extends RefCounted


static func sync(sim: SettlementSimulation) -> void:
	var herds: Dictionary = sim.state.herds
	if not herds.has("herd-001"):
		herds["herd-001"] = {"id":"herd-001","name":"Village Herd","pasture_id":"","shelter_id":"","animals":[]}
	var valid_shelters := {}
	for id: String in sim.world.edits.entities:
		var entity: Dictionary = sim.world.edits.entities[id]
		if entity.get("definition") in ["goth","chhapro"] and entity.get("stage",0)==4:
			valid_shelters[id] = int(AssetRegistry.building(entity.definition).get("capacity",4))
	var shelter_used := {}
	for animal: Dictionary in sim.state.animals.values():
		var sid := str(animal.get("shelter_id",""))
		if not sid.is_empty():
			if not valid_shelters.has(sid):
				animal.shelter_id = ""
			else:
				shelter_used[sid] = int(shelter_used.get(sid,0))+1
		var pid := str(animal.get("pasture_id",""))
		if not pid.is_empty() and not sim.state.pastures.has(pid):
			animal.pasture_id = ""
	for animal: Dictionary in sim.state.animals.values():
		if str(animal.get("pasture_id","")).is_empty() and not sim.state.pastures.is_empty():
			var best_pasture := _best_pasture(sim)
			if not best_pasture.is_empty():
				animal.pasture_id = best_pasture
		if str(animal.get("shelter_id","")).is_empty():
			for sid: String in valid_shelters:
				if int(shelter_used.get(sid,0))<int(valid_shelters[sid]):
					animal.shelter_id = sid
					shelter_used[sid] = int(shelter_used.get(sid,0))+1
					break
	for herd: Dictionary in herds.values():
		herd.animals = []
	for id: String in sim.state.animals:
		var animal: Dictionary = sim.state.animals[id]
		var hid := str(animal.get("herd_id","herd-001"))
		if herds.has(hid):
			herds[hid].animals.append(id)


static func assign_pasture(sim: SettlementSimulation, animal_id: String, pasture_id: String) -> bool:
	if not sim.state.animals.has(animal_id) or not sim.state.pastures.has(pasture_id):
		return false
	sim.state.animals[animal_id].pasture_id = pasture_id
	return true


static func _best_pasture(sim: SettlementSimulation) -> String:
	var best := ""
	var best_room := -999
	for id: String in sim.state.pastures:
		var p: Dictionary = sim.state.pastures[id]
		var room := int(p.get("recommended_capacity",2))-int(p.get("occupancy",0))
		if room>best_room:
			best_room = room
			best = id
	return best
