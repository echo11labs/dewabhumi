class_name BreedingSystem
extends RefCounted


static func update(sim: SettlementSimulation, step_ticks: int) -> void:
	var animals: Dictionary = sim.state.animals
	var max_herd := _max_capacity(sim)
	var adult_males := 0
	for a: Dictionary in animals.values():
		if str(a.sex)=="male" and str(a.life_stage)=="adult" and float(a.health)>=65.0:
			adult_males += 1
	for id: String in animals.keys():
		var animal: Dictionary = animals[id]
		if str(animal.sex)!="female" or str(animal.life_stage)!="adult":
			continue
		var r_state := str(animal.get("reproductive_state","none"))
		if r_state=="cooldown":
			animal.breeding_cooldown = maxi(0,int(animal.get("breeding_cooldown",0))-step_ticks)
			if int(animal.breeding_cooldown)==0:
				animal.reproductive_state = "none"
		elif r_state=="pregnant":
			var def := AnimalDefinition.get_def(str(animal.species))
			var gestation := int(def.get("gestation_ticks",300))
			animal.gestation_progress = int(animal.get("gestation_progress",0))+step_ticks
			if int(animal.gestation_progress)>=gestation:
				_give_birth(sim,animal,def)
		elif r_state=="none" and adult_males>0 and animals.size()<max_herd:
			var def := AnimalDefinition.get_def(str(animal.species))
			if float(animal.health)>=float(def.get("min_breed_health",68.0)) and float(animal.hunger)<65.0 and float(animal.thirst)<65.0:
				animal.reproductive_state = "pregnant"
				animal.gestation_progress = 0


static func _give_birth(sim: SettlementSimulation, mother: Dictionary, def: Dictionary) -> void:
	mother.reproductive_state = "cooldown"
	mother.gestation_progress = 0
	mother.breeding_cooldown = int(def.get("breeding_cooldown",360))
	mother.lactating = true
	var next_id_num := int(sim.state.get("next_animal",1))
	sim.state.next_animal = next_id_num+1
	var calf_id := "animal-%04d" % next_id_num
	var sex := "female" if next_id_num%2==0 else "male"
	var calf := AnimalData.make(calf_id,str(mother.species),sex,Vector2(mother.position)+Vector2(0.5,0.5),false,str(mother.herd_id),false)
	calf.pasture_id = str(mother.get("pasture_id",""))
	calf.shelter_id = str(mother.get("shelter_id",""))
	calf.parent_ids = [str(mother.id)]
	sim.state.animals[calf_id] = calf
	sim.record("birth",str(mother.species),1)


static func _max_capacity(sim: SettlementSimulation) -> int:
	var pasture_cap := 0
	for p: Dictionary in sim.state.pastures.values():
		pasture_cap += int(p.get("recommended_capacity",2))
	var shelter_cap := 0
	for id: String in sim.world.edits.entities:
		var e: Dictionary = sim.world.edits.entities[id]
		if e.get("definition") in ["goth","chhapro"] and e.get("stage",0)==4:
			shelter_cap += int(AssetRegistry.building(e.definition).get("capacity",4))
	return maxi(6,maxi(pasture_cap,shelter_cap)+2)
