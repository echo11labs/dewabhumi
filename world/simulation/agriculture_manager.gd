class_name AgricultureManager
extends RefCounted


static func sync(sim: SettlementSimulation) -> void:
	var fields: Dictionary = sim.state.fields
	for id: String in sim.world.edits.infrastructure:
		var record: Dictionary = sim.world.edits.infrastructure[id]
		if record.get("kind")!="field":
			continue
		if not fields.has(id):
			fields[id] = CropField.make(sim.world,sim.state,record)
		else:
			var field: Dictionary = fields[id]
			if field.get("cells",[]).size()!=record.get("cells",[]).size():
				field.cells = record.cells.duplicate()
				field.boundary = record.get("points",[]).duplicate()
				field.area = field.cells.size()
				field.near_water = SoilSystem.has_freshwater_near(sim.world,field.cells)
		if not sim.state.inventories.has(id):
			sim.state.inventories[id] = SettlementInventory.make(200)
	for id: String in fields.keys():
		if not sim.world.edits.infrastructure.has(id):
			fields.erase(id)


static func assign_crop(sim: SettlementSimulation, field_id: String, crop_id: String) -> bool:
	var fields: Dictionary = sim.state.fields
	if not fields.has(field_id) or not CropDefinition.has(crop_id):
		return false
	var field: Dictionary = fields[field_id]
	var def := CropDefinition.get_def(crop_id)
	field.crop_id = crop_id
	field.fallow_requested = false
	field.prep_progress = 0
	field.sow_progress = 0
	field.growth_progress = 0.0
	field.harvest_progress = 0
	field.seeds_delivered = 0
	field.tended = false
	field.required_seeds = maxi(1,roundi(float(field.area)*float(def.get("seed_per_cell",0.25))))
	field.expected_yield = CropGrowthSystem.compute_expected_yield(field,def)
	field.state = "awaiting_preparation"
	refresh_problems(sim,field)
	return true


static func set_fallow(sim: SettlementSimulation, field_id: String, enabled: bool) -> bool:
	var fields: Dictionary = sim.state.fields
	if not fields.has(field_id):
		return false
	var field: Dictionary = fields[field_id]
	field.fallow_requested = enabled
	if enabled and str(field.state) in ["designated","harvested","awaiting_preparation"]:
		field.state = "fallow"
	elif not enabled and str(field.state)=="fallow":
		field.state = "awaiting_preparation" if not str(field.crop_id).is_empty() else "designated"
	refresh_problems(sim,field)
	return true


static func tick(sim: SettlementSimulation, step_ticks: int) -> void:
	var fields: Dictionary = sim.state.fields
	var calendar: Dictionary = sim.state.calendar
	for id: String in fields:
		var field: Dictionary = fields[id]
		IrrigationSystem.update_field(sim.world,sim.state,field,calendar)
		var st := str(field.get("state","designated"))
		if st=="fallow":
			SoilSystem.fallow_recover(sim.world,sim.state,field.cells)
		elif st=="harvested":
			if bool(field.get("fallow_requested",false)):
				field.state = "fallow"
			elif not str(field.get("crop_id","")).is_empty():
				var def := CropDefinition.get_def(str(field.crop_id))
				field.prep_progress = 0
				field.sow_progress = 0
				field.growth_progress = 0.0
				field.harvest_progress = 0
				field.seeds_delivered = 0
				field.tended = false
				field.required_seeds = maxi(1,roundi(float(field.area)*float(def.get("seed_per_cell",0.25))))
				field.state = "awaiting_preparation"
		elif st in ["germination","vegetative_growth"]:
			CropGrowthSystem.update_field(field,calendar,step_ticks)
		refresh_problems(sim,field)


static func complete_harvest(sim: SettlementSimulation, field_id: String) -> Dictionary:
	var field: Dictionary = sim.state.fields.get(field_id,{})
	if field.is_empty() or int(field.get("last_harvest_tick",-1))==int(sim.state.tick):
		return {"harvest":0,"seeds":0,"crop_kind":""}
	var st := str(field.get("state",""))
	if st not in ["mature_crop","harvesting"]:
		return {"harvest":0,"seeds":0,"crop_kind":""}
	var crop_id := str(field.get("crop_id",""))
	var def := CropDefinition.get_def(crop_id)
	if def.is_empty():
		return {"harvest":0,"seeds":0,"crop_kind":""}
	var moisture_mod := 1.0
	var moisture := float(field.get("moisture",0.5))
	var min_m := float(def.get("min_moisture",0.2))
	var max_m := float(def.get("max_moisture",0.85))
	if moisture<min_m:
		moisture_mod = clampf(moisture/maxf(0.05,min_m),0.2,1.0)
	elif moisture>max_m:
		moisture_mod = clampf(1.0-(moisture-max_m)/maxf(0.05,1.0-max_m),0.25,1.0)
	var fertility_mod := clampf(float(field.get("fertility",0.5))/maxf(0.1,float(def.get("min_fertility",0.2))),0.30,1.25)
	var yield_amt := CropGrowthSystem.compute_expected_yield(field,def,moisture_mod,fertility_mod)
	var seed_amt := maxi(1,roundi(float(yield_amt)*float(def.get("seed_return_ratio",0.22))))
	var harvest_kind := str(def.get("harvest",crop_id))
	var seed_kind := str(def.get("seed",crop_id+"_seed"))
	var inv: Dictionary = sim.state.inventories[field_id]
	var actual_harvest := mini(yield_amt,SettlementInventory.room(inv,harvest_kind))
	if actual_harvest>0:
		SettlementInventory.change(inv,harvest_kind,actual_harvest)
		sim.record("produce",harvest_kind,actual_harvest)
	var actual_seeds := mini(seed_amt,SettlementInventory.room(inv,seed_kind))
	if actual_seeds>0:
		SettlementInventory.change(inv,seed_kind,actual_seeds)
		sim.record("produce",seed_kind,actual_seeds)
	SoilSystem.consume_nutrients(sim.world,sim.state,field.cells,float(def.get("nutrient_cost",0.12)))
	field.harvested_yield = actual_harvest
	field.cycle_count = int(field.get("cycle_count",0))+1
	field.last_harvest_tick = int(sim.state.tick)
	field.state = "harvested"
	field.fertilized = false
	refresh_problems(sim,field)
	return {"harvest":actual_harvest,"seeds":actual_seeds,"crop_kind":harvest_kind,"seed_kind":seed_kind}


static func refresh_problems(sim: SettlementSimulation, field: Dictionary) -> void:
	var problems: Array[String] = []
	var crop_id := str(field.get("crop_id",""))
	if crop_id.is_empty():
		problems.append("No crop assigned")
		field.problems = problems
		return
	var def := CropDefinition.get_def(crop_id)
	var season := str(sim.state.calendar.get("season","spring"))
	if not CropDefinition.is_suitable_season(crop_id,season):
		problems.append("Out of season (%s)" % season)
	var moisture := float(field.get("moisture",0.5))
	if moisture<float(def.get("min_moisture",0.2)):
		problems.append("Low moisture — needs irrigation")
	elif moisture>float(def.get("max_moisture",0.85)):
		problems.append("Waterlogged soil")
	if float(field.get("fertility",0.5))<float(def.get("min_fertility",0.2)):
		problems.append("Depleted fertility — apply manure or fallow")
	if str(field.get("state",""))=="awaiting_seeds":
		var seed_kind := str(def.get("seed",""))
		var need := maxi(0,int(field.get("required_seeds",0))-int(field.get("seeds_delivered",0)))
		if need>0 and sim.stock(seed_kind)<need:
			problems.append("Seed shortage: need %d %s" % [need,seed_kind])
	field.problems = problems
