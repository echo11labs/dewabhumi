class_name FoodConsumptionSystem
extends RefCounted


static func find_food_offer(sim: SettlementSimulation, stores: Array[String]) -> Dictionary:
	# Prefer perishables (milk, wild food) before stored grains; never touch protected seeds.
	for kind: String in FoodStorageSystem.ALL_FOODS:
		for store_id: String in stores:
			var inv: Dictionary = sim.state.inventories.get(store_id,{})
			if inv.is_empty():
				continue
			var free := SettlementInventory.quantity(inv,kind)-int(sim.outgoing.get(store_id+"#"+kind,0))
			if free>0:
				return {"store":store_id,"kind":kind}
	return {}


static func consume_unit(sim: SettlementSimulation, store_id: String, kind: String, worker: Dictionary) -> bool:
	if not FoodStorageSystem.is_food(kind):
		return false
	var inv: Dictionary = sim.state.inventories.get(store_id,{})
	if SettlementInventory.change(inv,kind,-1):
		sim.record("consume",kind,-1)
		var nutrition := 44.0 if kind=="milk" else (42.0 if kind in FoodStorageSystem.GRAIN_FOODS else 39.0)
		worker.hunger = maxf(0.0,float(worker.hunger)-nutrition)
		return true
	return false
