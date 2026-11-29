class_name FoodSustainabilityAnalyzer
extends RefCounted


static func analyze(sim: SettlementSimulation) -> Dictionary:
	var reserves := {}
	var total_edible := 0
	for kind: String in FoodStorageSystem.ALL_FOODS:
		var qty := sim.stock(kind)
		reserves[kind] = qty
		total_edible += qty
	var seeds := {}
	var total_seeds := 0
	for kind: String in FoodStorageSystem.SEED_KINDS:
		var qty := sim.stock(kind)
		seeds[kind] = qty
		total_seeds += qty
	var headcount := maxi(1,sim.state.people.size())
	var tpd := float(sim.state.calendar.get("ticks_per_day",120))
	# Hunger increases 0.54 per 5 ticks; one meal restores ~40 hunger => ~2.6 meals/day/person at 120 ticks/day
	var daily_consumption := maxf(1.0,float(headcount)*(0.54/5.0)*tpd/40.0)
	var recent_production := 0
	var spoilage_losses := 0
	for kind: String in FoodStorageSystem.ALL_FOODS:
		recent_production += int(sim.state.ledger.get("produce:"+kind,0))+int(sim.state.ledger.get("gather:"+kind,0))
		spoilage_losses += absi(int(sim.state.ledger.get("spoil:"+kind,0)))
	var expected_harvest := 0
	for field: Dictionary in sim.state.fields.values():
		if str(field.get("state","")) in ["germination","vegetative_growth","mature_crop","harvesting"]:
			expected_harvest += int(field.get("expected_yield",0))
	var lactating := 0
	for animal: Dictionary in sim.state.animals.values():
		if bool(animal.get("lactating",false)):
			lactating += 1
	var days_remaining := float(total_edible)/daily_consumption
	var warnings: Array[String] = []
	if days_remaining<1.5:
		warnings.append("Critical food shortage (< 1.5 days remaining)")
	elif days_remaining<3.5:
		warnings.append("Low food reserves (< 3.5 days remaining)")
	for field: Dictionary in sim.state.fields.values():
		for p: String in field.get("problems",[]):
			if p.begins_with("Seed shortage") and p not in warnings:
				warnings.append(p)
	for pasture: Dictionary in sim.state.pastures.values():
		if bool(pasture.get("overgrazed",false)):
			warnings.append("Pasture %s overgrazed" % str(pasture.id))
			break
	var risk := "Low"
	if days_remaining<1.5:
		risk = "Critical"
	elif days_remaining<3.0:
		risk = "High"
	elif days_remaining<5.0:
		risk = "Moderate"
	return {
		"reserves": reserves,
		"total_edible": total_edible,
		"seeds": seeds,
		"total_seeds": total_seeds,
		"manure": sim.stock("manure"),
		"daily_consumption": daily_consumption,
		"recent_production": recent_production,
		"spoilage_losses": spoilage_losses,
		"expected_upcoming_harvest": expected_harvest,
		"herd_size": sim.state.animals.size(),
		"lactating_cattle": lactating,
		"days_remaining": days_remaining,
		"risk_level": risk,
		"warnings": warnings,
	}
