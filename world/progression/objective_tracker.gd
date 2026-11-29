class_name ObjectiveTracker
extends RefCounted

const OBJECTIVES := [
	{"id":"establish_storage","title":"Establish storage (Material Yard or Granary)"},
	{"id":"secure_water","title":"Secure freshwater supply"},
	{"id":"build_housing","title":"Construct permanent housing (Jhupro or Kuti)"},
	{"id":"gather_timber","title":"Gather 10+ timber"},
	{"id":"designate_field","title":"Designate an agricultural field"},
	{"id":"sow_crop","title":"Sow a crop"},
	{"id":"first_harvest","title":"Complete the first harvest"},
	{"id":"establish_pasture","title":"Establish a fenced cattle pasture"},
	{"id":"build_shelter","title":"Construct a livestock shelter (Chhapro or Goth)"},
	{"id":"renewable_food","title":"Establish renewable food production (60+ produced)"},
	{"id":"next_stage","title":"Reach Pastoral Hamlet stage"},
]


static func make_state() -> Dictionary:
	return {"completed":[]}


static func evaluate(sim: SettlementSimulation) -> Array[String]:
	if not sim.state.has("objectives"):
		sim.state["objectives"] = make_state()
	var completed: Array = sim.state.objectives.completed
	var newly: Array[String] = []
	var has_storage := false
	var has_housing := false
	var has_shelter := false
	for e: Dictionary in sim.world.edits.entities.values():
		if e.get("stage",0)==4:
			var def := str(e.definition)
			if def in ["material_yard","granary"]:
				has_storage = true
			elif def in ["jhupro","kuti"]:
				has_housing = true
			elif def in ["chhapro","goth"]:
				has_shelter = true
	var has_sown := false
	var has_harvest := false
	for f: Dictionary in sim.state.fields.values():
		if str(f.get("state","")) in ["germination","vegetative_growth","mature_crop","harvesting","harvested"]:
			has_sown = true
		if int(f.get("cycle_count",0))>=1:
			has_harvest = true
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	var checks := {
		"establish_storage": has_storage,
		"secure_water": int(sim.state.ledger.get("gather:water",0))>=1 or sim.stock("water")>=20,
		"build_housing": has_housing,
		"gather_timber": int(sim.state.ledger.get("gather:timber",0))>=10,
		"designate_field": not sim.state.fields.is_empty(),
		"sow_crop": has_sown,
		"first_harvest": has_harvest,
		"establish_pasture": not sim.state.pastures.is_empty(),
		"build_shelter": has_shelter,
		"renewable_food": int(analysis.recent_production)>=60 and float(analysis.days_remaining)>=4.0,
		"next_stage": int(sim.state.get("progression",{}).get("stage_index",0))>=1,
	}
	for obj: Dictionary in OBJECTIVES:
		var oid := str(obj.id)
		if bool(checks.get(oid,false)) and oid not in completed:
			completed.append(oid)
			newly.append(str(obj.title))
	return newly
