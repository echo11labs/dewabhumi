class_name SettlementJobs
extends RefCounted


static func assign(sim: SettlementSimulation, worker: Dictionary) -> void:
	var point := sim.cell(worker)
	var camp := SettlementSimulation.CAMP
	var carried: Dictionary = sim.state.inventories[worker.id].stock
	for kind: String in carried:
		var destination := _store(sim,kind)
		if not destination.is_empty():
			_open(sim,worker,"haul",destination,destination,kind,carried[kind],2,1)
			return
	for need: String in ["water","food"]:
		if (need=="water" and worker.thirst<45.0) or (need=="food" and worker.hunger<44.0):
			continue
		if need=="water":
			for store: String in _stores(sim,"water"):
				if SettlementInventory.quantity(sim.state.inventories[store],"water")>_reserved(sim,store,"water",true):
					_open(sim,worker,"drink",store,store,"water",1,10)
					return
			var w_src := _deposit(sim,worker,"water")
			if not w_src.is_empty():
				_open(sim,worker,"drink",w_src,w_src,"water",1,10)
				return
		else:
			var offer := FoodConsumptionSystem.find_food_offer(sim,_stores(sim,"food"))
			if not offer.is_empty():
				_open(sim,worker,"eat",offer.store,offer.store,offer.kind,1,10)
				return
	if worker.energy<34.0:
		var home: String = worker.home if not worker.home.is_empty() else camp
		_open(sim,worker,"rest",home,home,"",0,9)
		return
	var best := {}
	var score := -INF
	for id: String in sim.state.sites:
		var building: Dictionary = sim.world.edits.entities.get(id,{})
		if building.is_empty() or building.get("stage",4)>=4:
			continue
		var site: Dictionary = sim.state.sites[id]
		var cost: Dictionary = AssetRegistry.building(building.definition).requirements
		var rank := float(sim.state.priority.build)*20.0+float(sim.state.priority.haul)*3.0-point.distance_to(building.origin)*.15
		if site.materials_paid or has_materials(sim,id,cost):
			if _count(sim,"build",id)==0 and rank+4.0>score:
				best = {"type":"build","source":id,"target":id,"kind":"","amount":0,"duration":SettlementSimulation.STAGE_WORK[building.stage]}
				score = rank+4.0
			continue
		for kind: String in cost:
			var needed := int(cost[kind])-SettlementInventory.quantity(sim.state.inventories[id],kind)-_reserved(sim,id,kind,false)
			if needed<=0:
				continue
			for store: String in _stores(sim,kind):
				var free := SettlementInventory.quantity(sim.state.inventories[store],kind)-_reserved(sim,store,kind,true)
				if free<=0 or rank<=score:
					continue
				best = {"type":"deliver","source":store,"target":id,"kind":kind,"amount":mini(needed,mini(free,sim.state.config.carry)),"duration":1}
				score = rank
	for id: String in sim.state.employment:
		if int(sim.state.employment[id])<=0:
			continue
		var building: Dictionary = sim.world.edits.entities.get(id,{})
		if building.get("definition")!="workshop" or building.get("stage",0)!=4 or _count(sim,"produce",id)>0:
			continue
		var rank := 48.0-point.distance_to(building.origin)*.1
		if rank<=score:
			continue
		var stock: Dictionary = sim.state.inventories[id]
		var recipe: Dictionary = SettlementSimulation.RULES.entries.workshop
		var outlet := _store(sim,recipe.output)
		var output_ready := SettlementInventory.quantity(stock,recipe.output)-_reserved(sim,id,recipe.output,true)
		if output_ready>=int(recipe.batch) and not outlet.is_empty():
			best = {"type":"haul_goods","source":id,"target":outlet,"kind":recipe.output,"amount":int(recipe.batch),"duration":1}
			score = rank
		elif SettlementInventory.quantity(stock,recipe.input)>=int(recipe.input_amount) and SettlementInventory.room(stock,recipe.output)>=int(recipe.output_amount):
			best = {"type":"produce","source":id,"target":id,"kind":recipe.input,"amount":int(recipe.input_amount),"duration":int(recipe.duration)}
			score = rank
		elif SettlementInventory.quantity(stock,"timber")+_reserved(sim,id,"timber",false)<6:
			for store: String in _stores(sim,"timber"):
				var free := SettlementInventory.quantity(sim.state.inventories[store],"timber")-_reserved(sim,store,"timber",true)
				if free<4:
					continue
				best = {"type":"deliver","source":store,"target":id,"kind":"timber","amount":4,"duration":1}
				score = rank
				break
	# Agriculture jobs
	for id: String in sim.state.fields:
		var field: Dictionary = sim.state.fields[id]
		var crop_id := str(field.get("crop_id",""))
		if crop_id.is_empty():
			continue
		var def := CropDefinition.get_def(crop_id)
		if def.is_empty():
			continue
		var f_inv: Dictionary = sim.state.inventories.get(id,{})
		for f_kind: String in f_inv.get("stock",{}):
			if f_kind!=str(def.seed) or str(field.state) not in ["awaiting_seeds","sowing"]:
				var qty := SettlementInventory.quantity(f_inv,f_kind)-_reserved(sim,id,f_kind,true)
				if qty>0 and _count(sim,"haul_field",id)==0:
					var dest := _store(sim,f_kind)
					if not dest.is_empty() and 56.0>score:
						best = {"type":"haul_field","source":id,"target":dest,"kind":f_kind,"amount":mini(qty,sim.state.config.carry),"duration":1}
						score = 56.0
		var st := str(field.get("state","designated"))
		var f_rank := 52.0
		if st=="mature_crop" and _count(sim,"harvest_field",id)==0 and f_rank+8.0>score:
			best = {"type":"harvest_field","source":id,"target":id,"kind":"","amount":0,"duration":int(def.get("harvest_work",16))}
			score = f_rank+8.0
		elif st=="awaiting_preparation" and _count(sim,"prepare_field",id)==0 and f_rank>score:
			best = {"type":"prepare_field","source":id,"target":id,"kind":"","amount":0,"duration":int(def.get("prep_work",14))}
			score = f_rank
		elif st=="awaiting_seeds":
			var seed_kind := str(def.get("seed",""))
			var req := int(field.get("required_seeds",1))
			var have := SettlementInventory.quantity(f_inv,seed_kind)
			if have>=req and _count(sim,"sow_field",id)==0 and f_rank+2.0>score:
				best = {"type":"sow_field","source":id,"target":id,"kind":seed_kind,"amount":req,"duration":int(def.get("sow_work",10))}
				score = f_rank+2.0
			elif have+_reserved(sim,id,seed_kind,false)<req and f_rank+1.0>score:
				for store: String in _stores(sim,seed_kind):
					var free := SettlementInventory.quantity(sim.state.inventories[store],seed_kind)-_reserved(sim,store,seed_kind,true)
					if free>0:
						best = {"type":"deliver_seed","source":store,"target":id,"kind":seed_kind,"amount":mini(req-have-_reserved(sim,id,seed_kind,false),mini(free,sim.state.config.carry)),"duration":1}
						score = f_rank+1.0
						break
		elif float(field.get("fertility",0.5))<0.65 and not bool(field.get("fertilized",false)) and _count(sim,"fertilize_field",id)==0 and 45.0>score:
			for store: String in _stores(sim,"manure"):
				var free := SettlementInventory.quantity(sim.state.inventories[store],"manure")-_reserved(sim,store,"manure",true)
				if free>0:
					best = {"type":"fertilize_field","source":store,"target":id,"kind":"manure","amount":1,"duration":6}
					score = 45.0
					break
		elif float(field.get("moisture",0.5))<float(def.get("min_moisture",0.2)) and int(field.get("irrigation_timer",0))<=0 and _count(sim,"irrigate_field",id)==0 and 46.0>score:
			for store: String in _stores(sim,"water"):
				var free := SettlementInventory.quantity(sim.state.inventories[store],"water")-_reserved(sim,store,"water",true)
				if free>0:
					best = {"type":"irrigate_field","source":store,"target":id,"kind":"water","amount":1,"duration":6}
					score = 46.0
					break
	# Livestock herding jobs
	for aid: String in sim.state.animals:
		var animal: Dictionary = sim.state.animals[aid]
		if int(animal.get("milk_ready",0))>0 and _count_source(sim,"milk_cattle",aid)==0 and 38.0>score:
			var dest := _store(sim,"milk")
			if not dest.is_empty():
				best = {"type":"milk_cattle","source":aid,"target":dest,"kind":"milk","amount":0,"duration":8}
				score = 38.0
		elif int(animal.get("manure_ready",0))>0 and _stored(sim,"manure")<24 and _count_source(sim,"collect_manure",aid)==0 and 34.0>score:
			var dest := _store(sim,"manure")
			if not dest.is_empty():
				best = {"type":"collect_manure","source":aid,"target":dest,"kind":"manure","amount":0,"duration":6}
				score = 34.0
	for pid: String in sim.state.pastures:
		var pasture: Dictionary = sim.state.pastures[pid]
		if not bool(pasture.get("water_accessible",false)) and int(pasture.get("water_stock",0))<4 and _count(sim,"water_pasture",pid)==0 and 47.0>score:
			for store: String in _stores(sim,"water"):
				var free := SettlementInventory.quantity(sim.state.inventories[store],"water")-_reserved(sim,store,"water",true)
				if free>=4:
					best = {"type":"water_pasture","source":store,"target":pid,"kind":"water","amount":4,"duration":4}
					score = 47.0
					break
	for kind: String in SettlementSimulation.KINDS:
		if not sim.state.gather.get(kind,false):
			continue
		var desired := int(sim.state.config.headcount)*(3 if kind in ["food","water"] else 2)+12
		var stock := _stored(sim,kind)
		var waiting := _count(sim,"gather","",kind)
		if stock+waiting*int(sim.state.config.carry)>=desired:
			continue
		var destination := _store(sim,kind)
		if destination.is_empty():
			continue
		var rank := float(sim.state.priority.gather)*9.0+clampf(float(desired-stock)*.4,0,17)
		if kind in ["food","water"] and stock<maxi(3,sim.state.config.headcount/2):
			rank += 35.0
		if rank<=score:
			continue
		var source := _deposit(sim,worker,kind)
		if source.is_empty():
			continue
		var supply := int(sim.world.resource_state(source).quantity)-_reserved(sim,source,kind,true)
		best = {"type":"gather","source":source,"target":destination,"kind":kind,"amount":mini(supply,sim.state.config.carry),"duration":12 if kind=="timber" else 8}
		score = rank
	if not best.is_empty():
		_open(sim,worker,best.type,best.source,best.target,best.kind,best.amount,best.duration)
	else:
		worker.activity = "Seeking job"
		worker.retry = int(sim.state.tick)+8


static func has_materials(sim: SettlementSimulation, id: String, cost: Dictionary) -> bool:
	for kind: String in cost:
		if SettlementInventory.quantity(sim.state.inventories[id],kind)<int(cost[kind]):
			return false
	return true


static func _open(sim: SettlementSimulation, worker: Dictionary, type: String, source: String, target: String,
		kind: String, amount: int, duration: int, phase: int = 0) -> void:
	var id := "job-%08d" % sim.state.next_job
	sim.state.next_job += 1
	var job := {"id":id,"worker":worker.id,"type":type,"source":source,"target":target,
		"destination":source if phase==0 else target,"kind":kind,"amount":amount,"phase":phase,
		"duration":duration,"progress":sim.state.sites[target].labor if type=="build" else 0,"created":sim.state.tick,"reservation":true}
	sim.state.jobs[id] = job
	sim.track_job(job,1)
	worker.job = id
	worker.employment = target if type in ["build","produce","deliver","haul_goods"] else ""
	worker.activity = "Reserved"


static func _count(sim: SettlementSimulation, type: String, target: String, kind: String = "") -> int:
	var key := type
	if not target.is_empty():
		key += "|"+target
	if not kind.is_empty():
		key += "#"+kind
	return int(sim.job_counts.get(key,0))


static func _count_source(sim: SettlementSimulation, type: String, source: String) -> int:
	return int(sim.job_counts.get(type+"@"+source,0))


static func _reserved(sim: SettlementSimulation, id: String, kind: String, outbound: bool) -> int:
	var index := sim.outgoing if outbound else sim.incoming
	return int(index.get(id+"#"+kind,0))


static func _deposit(sim: SettlementSimulation, worker: Dictionary, kind: String) -> String:
	var point := sim.cell(worker)
	var best := ""
	var distance := INF
	var inspected := 0
	for deposit: Dictionary in sim.working_sources.get(kind,[]):
		var state := sim.world.resource_state(deposit.id)
		if not state.available or deposit.id==worker.failed_target:
			continue
		if int(state.quantity)<=_reserved(sim,deposit.id,kind,true) or sim.access(deposit.id,point,true).x<0:
			continue
		inspected += 1
		var score: float = point.distance_squared_to(deposit.cell)
		if score<distance:
			distance = score
			best = deposit.id
		if inspected>=12:
			break
	return best


static func _stores(sim: SettlementSimulation, kind: String) -> Array[String]:
	var ids: Array[String] = [SettlementSimulation.CAMP]
	var is_granary_item := FoodStorageSystem.is_food(kind) or FoodStorageSystem.is_seed(kind)
	for id: String in sim.world.edits.entities:
		var building: Dictionary = sim.world.edits.entities[id]
		if building.get("stage",4)==4 and ((building.definition=="granary" and is_granary_item)
				or (building.definition=="material_yard" and not is_granary_item and kind!="water")):
			ids.push_front(id)
	return ids


static func _store(sim: SettlementSimulation, kind: String) -> String:
	for id: String in _stores(sim,kind):
		if SettlementInventory.room(sim.state.inventories[id],kind)>_reserved(sim,id,kind,false):
			return id
	return ""


static func _stored(sim: SettlementSimulation, kind: String) -> int:
	var total := 0
	for id: String in _stores(sim,kind):
		total += SettlementInventory.quantity(sim.state.inventories[id],kind)
	return total
