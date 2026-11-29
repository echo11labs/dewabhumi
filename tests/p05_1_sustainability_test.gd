extends SceneTree

const YEARS := 5
const TICKS_PER_YEAR := 2880
const TICKS_PER_SEASON := 720
const TOTAL_TICKS := YEARS * TICKS_PER_YEAR


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== P05.1 FIVE-YEAR ECONOMIC SUSTAINABILITY ===")
	_run_five_year("12v_4c",12,4,1)
	_run_five_year("50v_15c",50,15,2)
	_run_five_year("100v_30c",100,30,4)
	print("=== P05.1 INDEPENDENT CROP BALANCING ===")
	for crop_id: String in CropDefinition.INITIAL_CROPS:
		_test_crop(crop_id)
	quit(0)


func _run_five_year(label: String, pop: int, cattle: int, field_count: int) -> void:
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,pop)
	if cattle>4:
		for i in range(4,cattle):
			var num := int(sim.state.get("next_animal",1))
			sim.state.next_animal = num+1
			var aid := "animal-%04d" % num
			var sex := "female" if i%2==0 else "male"
			var pos := Vector2(sim.state.camp+Vector2i(-5+(i%6),4+(i/6)))+Vector2(0.5,0.5)
			sim.state.animals[aid] = AnimalData.make(aid,"cattle",sex,pos,true,"herd-001",sex=="female" and i%4==0)
		HerdManager.sync(sim)
	var start_food := FoodStorageSystem.total_edible(sim)
	var start_seeds := FoodStorageSystem.total_seeds(sim)
	var field_ids: Array[String] = []
	var offsets := [Vector2i(10,12),Vector2i(22,12),Vector2i(10,24),Vector2i(22,24)]
	for idx in mini(field_count,offsets.size()):
		var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+offsets[idx])
		if fp.ok:
			var crop: String = CropDefinition.INITIAL_CROPS[idx%CropDefinition.INITIAL_CROPS.size()]
			AgricultureManager.assign_crop(sim,fp.id,crop)
			field_ids.append(fp.id)
	var pp := P03Fixtures.plan_near(manager,"enclosure",world.starting_site+Vector2i(-14,10))
	var pid: String = pp.id if pp.ok else ""
	var g_origin := P03Fixtures.find_site(world,"goth",world.starting_site+Vector2i(-8,10))
	if g_origin.x>=0:
		manager.build("goth",g_origin,0)
	var gr_origin := P03Fixtures.find_site(world,"granary",world.starting_site+Vector2i(12,-6))
	if gr_origin.x>=0:
		manager.build("granary",gr_origin,0)

	var first_harvest := -1
	var prev_prod := 0
	var prev_cons := 0
	var active_worker_ticks := 0
	var total_worker_ticks := 0
	var seasonal_rows: Array[String] = []

	for step in TOTAL_TICKS:
		sim.requests_left = maxi(8,pop/8)
		sim.tick()
		if first_harvest<0:
			for fid in field_ids:
				if int(sim.state.fields[fid].cycle_count)>0:
					first_harvest = sim.state.tick
					break
		if step%10==0:
			for w: Dictionary in sim.state.people.values():
				total_worker_ticks += 1
				if not w.job.is_empty():
					active_worker_ticks += 1
		if (step+1)%TICKS_PER_SEASON==0:
			var cur_prod := _sum_ledger(sim,"produce",FoodStorageSystem.ALL_FOODS)+_sum_ledger(sim,"gather",["food"])
			var cur_cons := absi(_sum_ledger(sim,"consume",FoodStorageSystem.ALL_FOODS))
			var s_prod := cur_prod-prev_prod
			var s_cons := cur_cons-prev_cons
			prev_prod = cur_prod
			prev_cons = cur_cons
			var yr: int = int(sim.state.calendar.year)
			var sn := str(sim.state.calendar.season)
			seasonal_rows.append("Y%d-%s:prod=%d,cons=%d,edible=%d,herd=%d" % [yr,sn,s_prod,s_cons,FoodStorageSystem.total_edible(sim),sim.state.animals.size()])

	var total_prod := _sum_ledger(sim,"produce",FoodStorageSystem.ALL_FOODS)+_sum_ledger(sim,"gather",["food"])
	var total_cons := absi(_sum_ledger(sim,"consume",FoodStorageSystem.ALL_FOODS))
	var total_spoil := absi(_sum_ledger(sim,"spoil",FoodStorageSystem.ALL_FOODS))
	var seed_cons := absi(_sum_ledger(sim,"consume",FoodStorageSystem.SEED_KINDS))
	var seed_rep := _sum_ledger(sim,"produce",FoodStorageSystem.SEED_KINDS)
	var milk_prod := int(sim.state.ledger.get("produce:milk",0))
	var manure_prod := int(sim.state.ledger.get("produce:manure",0))
	var avg_fert := 0.0
	for fid in field_ids:
		avg_fert += float(sim.state.fields[fid].fertility)
	avg_fert = avg_fert/maxf(1.0,float(field_ids.size()))
	var pasture_bio := float(sim.state.pastures.get(pid,{}).get("grazing_biomass",0.0))
	var avg_hunger := 0.0
	var avg_thirst := 0.0
	for w: Dictionary in sim.state.people.values():
		avg_hunger += float(w.hunger)
		avg_thirst += float(w.thirst)
	avg_hunger /= float(pop)
	avg_thirst /= float(pop)
	var labor_util := 100.0*float(active_worker_ticks)/maxf(1.0,float(total_worker_ticks))
	var deltas := sim.conservation()
	var err := 0
	for k: String in deltas:
		err += absi(int(deltas[k]))
	var end_food := FoodStorageSystem.total_edible(sim)
	var sustainable := end_food>=start_food and total_prod>=total_cons and err==0
	print("5YR %s | start_food=%d start_seeds=%d first_harvest=%d | prod=%d cons=%d spoil=%d | seed_cons=%d seed_rep=%d | milk=%d manure=%d | avg_fert=%.2f pasture_bio=%.1f herd=%d | hunger=%.1f thirst=%.1f labor=%.1f%% | open_jobs=%d err=%d end_food=%d | sustainable=%s" % [
		label,start_food,start_seeds,first_harvest,total_prod,total_cons,total_spoil,
		seed_cons,seed_rep,milk_prod,manure_prod,avg_fert,pasture_bio,sim.state.animals.size(),
		avg_hunger,avg_thirst,labor_util,sim.state.jobs.size(),err,end_food,str(sustainable)])
	print("5YR_SEASONS %s | %s" % [label," | ".join(seasonal_rows)])


func _test_crop(crop_id: String) -> void:
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,12)
	sim.state.animals.clear()
	HerdManager.sync(sim)
	var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,12))
	if not fp.ok:
		print("CROP %s | FAILED_TO_PLACE" % crop_id)
		return
	var fid: String = fp.id
	AgricultureManager.assign_crop(sim,fid,crop_id)
	var def := CropDefinition.get_def(crop_id)
	var req_seeds := int(sim.state.fields[fid].required_seeds)
	var exp_yield := int(sim.state.fields[fid].expected_yield)
	var first_harvest := -1
	for step in TICKS_PER_YEAR:
		sim.requests_left = 10
		sim.tick()
		if first_harvest<0 and int(sim.state.fields[fid].cycle_count)>0:
			first_harvest = sim.state.tick
	var actual_yield := int(sim.state.ledger.get("produce:"+str(def.harvest),0))
	var seed_rep := int(sim.state.ledger.get("produce:"+str(def.seed),0))
	var seed_cons := absi(int(sim.state.ledger.get("consume:"+str(def.seed),0)))
	var cycles := int(sim.state.fields[fid].cycle_count)
	# Verify no duplicate harvest exploit on same tick
	var dup_res := AgricultureManager.complete_harvest(sim,fid)
	print("CROP %s | seasons=%s duration=%d area=%d req_seeds=%d exp_yield=%d | first_harvest=%d cycles=%d actual_yield=%d seed_cons=%d seed_rep=%d | dup_exploit=%d" % [
		crop_id,str(def.seasons),int(def.duration),int(sim.state.fields[fid].area),req_seeds,exp_yield,
		first_harvest,cycles,actual_yield,seed_cons,seed_rep,int(dup_res.get("harvest",0))])


func _sum_ledger(sim: SettlementSimulation, event: String, kinds: Array) -> int:
	var total := 0
	for k: String in kinds:
		total += int(sim.state.ledger.get(event+":"+k,0))
	return total
