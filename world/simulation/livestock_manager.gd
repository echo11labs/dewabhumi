class_name LivestockManager
extends RefCounted


static func spawn_starting_herd(sim: SettlementSimulation) -> void:
	if not sim.state.animals.is_empty():
		return
	var origin: Vector2i = sim.state.camp+Vector2i(-5,4)
	if not WorldGrid.can_traverse(sim.world,origin):
		origin = sim.navigation.access(sim.state.camp,sim.state.camp)
	# 4 adult cattle: 2 adult females (1 lactating), 1 adult male, 1 additional adult female
	var specs := [
		{"sex":"female","lactating":true,"offset":Vector2(0.4,0.4)},
		{"sex":"female","lactating":false,"offset":Vector2(1.4,0.6)},
		{"sex":"male","lactating":false,"offset":Vector2(0.6,1.5)},
		{"sex":"female","lactating":true,"offset":Vector2(1.6,1.6)},
	]
	for spec: Dictionary in specs:
		var num := int(sim.state.get("next_animal",1))
		sim.state.next_animal = num+1
		var id := "animal-%04d" % num
		var pos := Vector2(origin)+Vector2(spec.offset)
		if not WorldGrid.can_traverse(sim.world,Vector2i(pos.floor())):
			pos = Vector2(origin)+Vector2(0.5,0.5)
		sim.state.animals[id] = AnimalData.make(id,"cattle",str(spec.sex),pos,true,"herd-001",bool(spec.lactating))
	HerdManager.sync(sim)


static func tick(sim: SettlementSimulation, step_ticks: int) -> void:
	PastureManager.tick(sim)
	for animal: Dictionary in sim.state.animals.values():
		AnimalNeedsSystem.update(sim,animal,step_ticks)
		AnimalProductionSystem.update(sim,animal,step_ticks)
	BreedingSystem.update(sim,step_ticks)
	HerdManager.sync(sim)
