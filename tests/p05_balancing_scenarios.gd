extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_scenario("A_12_no_farming",12,0,false,false,1800)
	_scenario("B_12_agriculture",12,0,true,false,2400)
	_scenario("C_12_agri_cattle",12,4,true,true,2400)
	_scenario("D_50_expanded",50,15,true,true,2400)
	_scenario("E_100_mixed",100,30,true,true,2400)
	quit(0)


func _scenario(label: String, pop: int, cattle: int, do_farm: bool, do_pasture: bool, ticks: int) -> void:
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,pop)
	if cattle==0:
		sim.state.animals.clear()
		HerdManager.sync(sim)
	elif cattle>4:
		for i in range(4,cattle):
			var num := int(sim.state.get("next_animal",1))
			sim.state.next_animal = num+1
			var aid := "animal-%04d" % num
			var sex := "female" if i%2==0 else "male"
			var pos := Vector2(sim.state.camp+Vector2i(-5+(i%6),4+(i/6)))+Vector2(0.5,0.5)
			sim.state.animals[aid] = AnimalData.make(aid,"cattle",sex,pos,true,"herd-001",sex=="female" and i%4==0)
		HerdManager.sync(sim)
	var fids: Array[String] = []
	if do_farm:
		var offsets := [Vector2i(10,12),Vector2i(22,12),Vector2i(10,24)] if pop>=50 else [Vector2i(10,12)]
		for idx in offsets.size():
			var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+offsets[idx])
			if fp.ok:
				var crop: String = CropDefinition.INITIAL_CROPS[idx%CropDefinition.INITIAL_CROPS.size()]
				AgricultureManager.assign_crop(sim,fp.id,crop)
				fids.append(fp.id)
	if do_pasture:
		P03Fixtures.plan_near(manager,"enclosure",world.starting_site+Vector2i(-14,10))
		var g_origin := P03Fixtures.find_site(world,"goth",world.starting_site+Vector2i(-8,10))
		if g_origin.x>=0:
			manager.build("goth",g_origin,0)
	var gr_origin := P03Fixtures.find_site(world,"granary",world.starting_site+Vector2i(12,-6))
	if gr_origin.x>=0:
		manager.build("granary",gr_origin,0)
	var first_harvest := -1
	for step in ticks:
		sim.requests_left = maxi(8,pop/8)
		sim.tick()
		if first_harvest<0:
			for fid in fids:
				if int(sim.state.fields[fid].cycle_count)>0:
					first_harvest = sim.state.tick
					break
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	var deltas := sim.conservation()
	var err := 0
	for k: String in deltas:
		err += absi(int(deltas[k]))
	print("SCENARIO %s | pop=%d cattle=%d | first_harvest=%d | edible=%d | seeds=%d | herd=%d | milk=%d | millet=%d | rice=%d | barley=%d | spoil=%d | days=%.1f | risk=%s | conservation_err=%d" % [
		label,pop,cattle,first_harvest,int(analysis.total_edible),int(analysis.total_seeds),
		sim.state.animals.size(),int(sim.state.ledger.get("produce:milk",0)),
		int(sim.state.ledger.get("produce:millet",0)),int(sim.state.ledger.get("produce:rice",0)),
		int(sim.state.ledger.get("produce:barley",0)),int(analysis.spoilage_losses),
		float(analysis.days_remaining),str(analysis.risk_level),err])
