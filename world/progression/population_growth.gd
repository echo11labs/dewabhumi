class_name PopulationGrowth
extends RefCounted


static func make_state() -> Dictionary:
	return {"enabled":true,"last_check_tick":0,"arrivals":0}


static func evaluate(sim: SettlementSimulation) -> String:
	if not sim.state.has("growth"):
		sim.state["growth"] = make_state()
	var g: Dictionary = sim.state.growth
	if not bool(g.get("enabled",true)):
		return ""
	if int(sim.state.tick)-int(g.get("last_check_tick",0))<120:
		return ""
	g.last_check_tick = int(sim.state.tick)
	var stage := SettlementProgression.current_stage(sim)
	var max_pop := int(stage.get("max_population",15))
	var pop: int = sim.state.people.size()
	if pop>=max_pop:
		return ""
	var housing_cap := 0
	for e: Dictionary in sim.world.edits.entities.values():
		if e.get("stage",0)==4:
			var spec := AssetRegistry.building(str(e.definition))
			if spec.get("category")=="housing":
				housing_cap += int(spec.get("capacity",0))
	if pop>=housing_cap:
		return ""
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	if float(analysis.days_remaining)<4.5 or int(analysis.total_edible)<pop*3:
		return ""
	# Spawn 1 new settler into an available household/home
	var next_idx: int = pop+1
	var vid := "villager-%04d" % next_idx
	while sim.state.people.has(vid):
		next_idx += 1
		vid = "villager-%04d" % next_idx
	var hid := "household-%03d" % (sim.state.households.size()+1)
	sim.state.households[hid] = {"members":[vid],"home":""}
	var spawn: Vector2i = sim.state.camp
	sim.state.people[vid] = {
		"id":vid,"name":"Settler %02d" % next_idx,"household":hid,
		"age":20+(next_idx*5)%22,"position":Vector2(spawn)+Vector2.ONE*0.5,
		"home":"","employment":"","activity":"Idle","job":"","hunger":18.0,
		"thirst":18.0,"energy":88.0,"health":100.0,
		"movement_speed":float(sim.state.config.speed),"experience":0,"retry":0,"failed_target":"","reason":"",
	}
	sim.state.inventories[vid] = SettlementInventory.make(int(sim.state.config.carry))
	sim._assign_housing()
	g.arrivals = int(g.get("arrivals",0))+1
	return vid
