class_name SettlementProgression
extends RefCounted

const STAGES := [
	{
		"id": "founding_camp",
		"index": 0,
		"name": "01 · Founding Camp",
		"description": "Temporary shelter, gathering, communal storage and survival.",
		"max_population": 15,
		"unlocks": ["jhupro","material_yard","wood_shelter","road","field","enclosure","chhapro"],
	},
	{
		"id": "pastoral_hamlet",
		"index": 1,
		"name": "02 · Pastoral Hamlet",
		"description": "Permanent households, cattle shelters, pastures and basic agriculture.",
		"max_population": 24,
		"unlocks": ["goth","granary","fence","gate"],
		"req_housing": 1,
		"req_fields": 1,
		"req_pastures": 1,
		"req_food": 60,
	},
	{
		"id": "agricultural_village",
		"index": 2,
		"name": "03 · Agricultural Village",
		"description": "Reliable food production, specialized workers, granaries and organized infrastructure.",
		"max_population": 42,
		"unlocks": ["kuti","workshop","bridge"],
		"req_housing": 2,
		"req_granary": 1,
		"req_harvests": 1,
		"req_cattle": 4,
	},
	{
		"id": "established_settlement",
		"index": 3,
		"name": "04 · Established Settlement",
		"description": "Population expansion, surplus production, specialized buildings and community development.",
		"max_population": 80,
		"unlocks": [],
		"req_housing": 4,
		"req_harvests": 3,
		"req_workshop": 1,
		"req_days": 4.0,
	},
]


static func make_state() -> Dictionary:
	return {
		"stage_index": 0,
		"stage_id": "founding_camp",
		"unlocked": STAGES[0].unlocks.duplicate(),
		"milestones": [],
	}


static func current_stage(sim: SettlementSimulation) -> Dictionary:
	var prog: Dictionary = sim.state.get("progression",{})
	var idx := clampi(int(prog.get("stage_index",0)),0,STAGES.size()-1)
	return STAGES[idx]


static func is_unlocked(sim: SettlementSimulation, building_id: String) -> bool:
	var prog: Dictionary = sim.state.get("progression",{})
	if prog.is_empty():
		return true
	return building_id in prog.get("unlocked",[])


static func unlock_requirement_text(building_id: String) -> String:
	for stage: Dictionary in STAGES:
		if building_id in stage.unlocks:
			return "Unlocks at %s" % str(stage.name)
	return "Available"


static func evaluate(sim: SettlementSimulation) -> Dictionary:
	if not sim.state.has("progression"):
		sim.state["progression"] = make_state()
	var prog: Dictionary = sim.state.progression
	var idx := clampi(int(prog.get("stage_index",0)),0,STAGES.size()-1)
	if idx>=STAGES.size()-1:
		return {"advanced":false,"stage":STAGES[idx]}
	var next_stage: Dictionary = STAGES[idx+1]
	var metrics := _metrics(sim)
	var met := true
	if metrics.completed_housing<int(next_stage.get("req_housing",0)):
		met = false
	if metrics.fields<int(next_stage.get("req_fields",0)):
		met = false
	if metrics.pastures<int(next_stage.get("req_pastures",0)):
		met = false
	if metrics.edible_food<int(next_stage.get("req_food",0)):
		met = false
	if metrics.completed_granary<int(next_stage.get("req_granary",0)):
		met = false
	if metrics.harvests<int(next_stage.get("req_harvests",0)):
		met = false
	if metrics.cattle<int(next_stage.get("req_cattle",0)):
		met = false
	if metrics.completed_workshop<int(next_stage.get("req_workshop",0)):
		met = false
	if metrics.days_remaining<float(next_stage.get("req_days",0.0)):
		met = false
	if not met:
		return {"advanced":false,"stage":STAGES[idx],"metrics":metrics}
	prog.stage_index = idx+1
	prog.stage_id = str(next_stage.id)
	for u: String in next_stage.unlocks:
		if u not in prog.unlocked:
			prog.unlocked.append(u)
	prog.milestones.append({"stage":str(next_stage.name),"tick":int(sim.state.tick)})
	return {"advanced":true,"stage":next_stage,"metrics":metrics}


static func _metrics(sim: SettlementSimulation) -> Dictionary:
	var housing := 0
	var granary := 0
	var workshop := 0
	for e: Dictionary in sim.world.edits.entities.values():
		if e.get("stage",0)==4:
			var def := str(e.definition)
			if def in ["jhupro","kuti"]:
				housing += 1
			elif def=="granary":
				granary += 1
			elif def=="workshop":
				workshop += 1
	var harvests := 0
	for f: Dictionary in sim.state.fields.values():
		harvests += int(f.get("cycle_count",0))
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	return {
		"completed_housing": housing,
		"completed_granary": granary,
		"completed_workshop": workshop,
		"fields": sim.state.fields.size(),
		"pastures": sim.state.pastures.size(),
		"harvests": harvests,
		"cattle": sim.state.animals.size(),
		"edible_food": int(analysis.total_edible),
		"days_remaining": float(analysis.days_remaining),
	}
