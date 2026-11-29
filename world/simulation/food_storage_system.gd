class_name FoodStorageSystem
extends RefCounted

const GRAIN_FOODS := ["millet","rice","barley"]
const PERISHABLE_FOODS := ["milk"]
const FORAGE_FOODS := ["food"]
const ALL_FOODS := ["milk","food","millet","rice","barley"]
const SEED_KINDS := ["millet_seed","rice_seed","barley_seed"]


static func is_food(kind: String) -> bool:
	return kind in ALL_FOODS


static func is_seed(kind: String) -> bool:
	return kind in SEED_KINDS


static func total_edible(sim: SettlementSimulation) -> int:
	var total := 0
	for kind: String in ALL_FOODS:
		total += sim.stock(kind)
	return total


static func total_seeds(sim: SettlementSimulation) -> int:
	var total := 0
	for kind: String in SEED_KINDS:
		total += sim.stock(kind)
	return total


static func tick_spoilage(sim: SettlementSimulation) -> void:
	var temp := SeasonalCalendar.temperature_proxy(sim.state.calendar)
	var warm_factor := 1.5 if temp>=0.7 else 1.0
	for id: String in sim.state.inventories:
		if id==SettlementSimulation.CAMP or sim.world.edits.entities.has(id):
			var inv: Dictionary = sim.state.inventories[id]
			var is_granary: bool = sim.world.edits.entities.get(id,{}).get("definition")=="granary"
			for kind: String in PERISHABLE_FOODS:
				var qty := SettlementInventory.quantity(inv,kind)
				var reserved := int(sim.outgoing.get(id+"#"+kind,0))
				var unreserved := maxi(0,qty-reserved)
				if unreserved<=0:
					continue
				# Milk spoils gradually if unconsumed, slower in granary
				var threshold := 12 if is_granary else 6
				if unreserved>=threshold or (int(sim.state.tick)%180==0 and warm_factor>1.2):
					var spoil_amt := mini(unreserved,maxi(1,int(float(unreserved)*0.12*warm_factor)))
					if spoil_amt>0 and SettlementInventory.change(inv,kind,-spoil_amt):
						sim.record("spoil",kind,-spoil_amt)
			if not is_granary and int(sim.state.tick)%360==0:
				for kind: String in FORAGE_FOODS:
					var qty := SettlementInventory.quantity(inv,kind)
					var reserved := int(sim.outgoing.get(id+"#"+kind,0))
					var unreserved := maxi(0,qty-reserved)
					if unreserved>25:
						var spoil_amt := mini(unreserved-25,maxi(1,unreserved/20))
						if spoil_amt>0 and SettlementInventory.change(inv,kind,-spoil_amt):
							sim.record("spoil",kind,-spoil_amt)
