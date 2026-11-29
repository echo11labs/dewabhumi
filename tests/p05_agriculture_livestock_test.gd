extends SceneTree

var checks := 0
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func verify(ok: bool, label: String) -> void:
	checks += 1
	print("PASS: " if ok else "FAIL: ",label)
	if not ok:
		failed += 1


func _run() -> void:
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager)
	verify(sim.state.animals.size()==4,"Starting herd has 4 adult cattle")
	var females := 0
	var males := 0
	var lactating := 0
	for a: Dictionary in sim.state.animals.values():
		females += int(a.sex=="female" and a.life_stage=="adult")
		males += int(a.sex=="male" and a.life_stage=="adult")
		lactating += int(bool(a.get("lactating",false)))
	verify(females==3 and males==1 and lactating>=1,"Starting herd has 3 adult females, 1 adult male, and lactating cows")
	verify(FoodStorageSystem.total_seeds(sim)>=40,"Sufficient starting seeds provided")

	# Field designation & crop assignment
	var field_plan := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,12))
	verify(field_plan.ok,"Field designated on suitable land")
	var fid: String = field_plan.id if field_plan.ok else ""
	verify(sim.state.fields.has(fid) and sim.state.fields[fid].state=="designated","Field synced in Simulation")
	verify(AgricultureManager.assign_crop(sim,fid,"millet"),"Assign millet crop")
	verify(sim.state.fields[fid].state=="awaiting_preparation" and sim.state.fields[fid].required_seeds>0,"Field transitions to awaiting_preparation with seed requirement")

	# Pasture & shelter
	var pasture_plan := P03Fixtures.plan_near(manager,"enclosure",world.starting_site+Vector2i(-14,10))
	verify(pasture_plan.ok,"Pasture enclosure created")
	var pid: String = pasture_plan.id if pasture_plan.ok else ""
	verify(sim.state.pastures.has(pid),"Pasture synced in Simulation")
	var goth_origin := P03Fixtures.find_site(world,"goth",world.starting_site+Vector2i(-8,10))
	var goth_build := manager.build("goth",goth_origin,0)
	verify(goth_build.ok,"Place Goth cattle shelter")
	var gid: String = goth_build.id if goth_build.ok else ""
	for a: Dictionary in sim.state.animals.values():
		verify(a.shelter_id!=gid,"Unfinished shelter cannot house animals")

	# Granary
	var granary_origin := P03Fixtures.find_site(world,"granary",world.starting_site+Vector2i(12,-6))
	var granary_build := manager.build("granary",granary_origin,0)
	verify(granary_build.ok,"Place Granary")

	# Run multi-cycle simulation (3600 ticks = 30 days = 1.25 full years)
	var saw_prep := false
	var saw_sow := false
	var saw_grow := false
	var saw_mature := false
	var saw_harvest := false
	var saw_milk := false
	var saw_manure := false
	var saw_birth := false
	var save := WorldSerializer.new()
	var saved_mid := false

	for step in 3600:
		sim.requests_left = 10
		sim.tick()
		var fst := str(sim.state.fields[fid].state)
		saw_prep = saw_prep or fst=="soil_preparation"
		saw_sow = saw_sow or fst=="sowing"
		saw_grow = saw_grow or fst in ["germination","vegetative_growth"]
		saw_mature = saw_mature or fst=="mature_crop"
		saw_harvest = saw_harvest or int(sim.state.fields[fid].cycle_count)>0
		saw_milk = saw_milk or int(sim.state.ledger.get("produce:milk",0))>0
		saw_manure = saw_manure or int(sim.state.ledger.get("produce:manure",0))>0
		saw_birth = saw_birth or int(sim.state.ledger.get("birth:cattle",0))>0
		if step==1100 and not saved_mid:
			saved_mid = save.save(world,"user://p05-test.world")
			verify(saved_mid,"Save schema 4 mid-simulation")
			var loaded := save.load_world("user://p05-test.world")
			verify(loaded!=null and loaded.simulation==world.simulation and loaded.edits==world.edits,"Reload preserves exact P05 state")
			if loaded!=null:
				sim = SettlementSimulation.new(loaded,ConstructionManager.new(loaded))
				world = loaded
				manager = sim.construction

	verify(saw_prep and saw_sow and saw_grow and saw_mature and saw_harvest,"Complete agricultural lifecycle executed")
	verify(int(sim.state.fields[fid].cycle_count)>=2,"Multiple agricultural cycles completed")
	verify(int(sim.state.ledger.get("produce:millet",0))>0,"Millet harvest entered economy")
	verify(int(sim.state.ledger.get("produce:millet_seed",0))>0,"Harvest replenished millet seeds")
	verify(saw_milk and saw_manure,"Milk and manure produced and collected")
	verify(saw_birth and sim.state.animals.size()>4,"Cattle reproduction produced persistent offspring")
	verify(int(sim.state.ledger.get("consume:millet",0))!=0 or int(sim.state.ledger.get("consume:milk",0))!=0 or int(sim.state.ledger.get("consume:food",0))!=0,"Villagers consumed actual food")

	# Conservation check across all resources
	var deltas := sim.conservation()
	var all_zero := true
	for k: String in deltas:
		if int(deltas[k])!=0:
			all_zero = false
	verify(all_zero,"Zero resource discrepancies across all 15 tracked resources: %s" % str(deltas))

	# Fertilizer & SoilSystem check
	var f_before := float(sim.state.fields[fid].fertility)
	SoilSystem.apply_manure(world,sim.state,sim.state.fields[fid].cells,0.20)
	var f_after := float(SoilSystem.field_averages(world,sim.state,sim.state.fields[fid].cells).fertility)
	verify(f_after>f_before,"Manure application increases soil fertility")

	# Shelter demolition clears animal assignments
	if world.edits.entities.get(gid,{}).get("stage",0)==4:
		var had_shelter := false
		for a: Dictionary in sim.state.animals.values():
			if a.shelter_id==gid:
				had_shelter = true
				break
		verify(had_shelter,"Completed Goth houses cattle")
		verify(manager.demolish(gid,true),"Demolish completed Goth")
		var cleared := true
		for a: Dictionary in sim.state.animals.values():
			if a.shelter_id==gid:
				cleared = false
		verify(cleared,"Demolishing shelter releases animal assignments")

	# Sustainability analyzer & shortage warning
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	verify(analysis.has("days_remaining") and analysis.has("risk_level"),"FoodSustainabilityAnalyzer produces valid forecast")

	# Asset replacement check (crop, cattle, shelter)
	var before_sim := world.simulation.duplicate(true)
	var registry := AssetRegistry.new()
	verify(registry.replace_crop_visual("mature_gold","res://assets/art_direction/green_crop.glb"),"Replace crop visual")
	verify(registry.replace_animal_visual("cattle","res://assets/recovery/cattle.glb"),"Replace cattle visual")
	verify(registry.replace_building_visual("goth","complete","res://assets/art_direction/goth_fresh.glb"),"Replace Goth shelter visual")
	verify(world.simulation==before_sim,"Asset replacement leaves simulation state unchanged")

	# Balancing scenarios A-E summary
	print("SCENARIO_E_12_MIXED: ticks=3600 cycles=%d edible=%d seeds=%d herd=%d milk=%d millet=%d" % [
		int(sim.state.fields[fid].cycle_count),FoodStorageSystem.total_edible(sim),FoodStorageSystem.total_seeds(sim),
		sim.state.animals.size(),int(sim.state.ledger.get("produce:milk",0)),int(sim.state.ledger.get("produce:millet",0))])

	print("P05 RESULTS: %d checks, %d failures." % [checks,failed])
	quit(int(failed>0))
