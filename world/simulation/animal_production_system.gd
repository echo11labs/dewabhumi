class_name AnimalProductionSystem
extends RefCounted


static func update(sim: SettlementSimulation, animal: Dictionary, step_ticks: int) -> void:
	var def := AnimalDefinition.get_def(str(animal.get("species","cattle")))
	if def.is_empty():
		return
	var well_fed := float(animal.hunger)<78.0 and float(animal.thirst)<78.0
	var healthy := float(animal.health)>=float(def.get("min_milk_health",55.0))
	# Milk production: only eligible lactating adult female cattle
	if str(animal.sex)=="female" and str(animal.life_stage)=="adult" and bool(animal.get("lactating",false)):
		if well_fed and healthy:
			animal.milk_timer = int(animal.get("milk_timer",0))+step_ticks
			var interval := int(def.get("milk_interval",90))
			if int(animal.milk_timer)>=interval and int(animal.get("milk_ready",0))<4:
				animal.milk_timer = 0
				animal.milk_ready = mini(4,int(animal.get("milk_ready",0))+int(def.get("milk_yield",2)))
	# Manure production: tied to nutrition & activity
	if float(animal.hunger)<85.0:
		animal.manure_timer = int(animal.get("manure_timer",0))+step_ticks
		var m_interval := int(def.get("manure_interval",80))
		if int(animal.manure_timer)>=m_interval and int(animal.get("manure_ready",0))<6:
			animal.manure_timer = 0
			animal.manure_ready = mini(6,int(animal.get("manure_ready",0))+int(def.get("manure_yield",1)))
