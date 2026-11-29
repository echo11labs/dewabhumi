class_name SettlementSimulation
extends RefCounted

signal resource_changed(id: String)
const CAMP := "communal"
const RULES = preload("res://resources/world/settlement_rules.tres")
const KINDS := ["timber","stone","clay","food","water"]
const STAGE_WORK := [12,16,22,26]

var world: WorldData
var construction: ConstructionManager
var navigation: SettlementNavigation
var clock := SettlementClock.new()
var state: Dictionary
var sources: Dictionary = {}
var water_banks: Dictionary = {}
var working_sources: Dictionary = {}
var paths: Dictionary = {}
var footprints: Dictionary = {}
var outgoing: Dictionary = {}
var incoming: Dictionary = {}
var job_counts: Dictionary = {}
var requests_left := 0
var tick_usec := 0
var tick_count := 0
var max_tick_usec := 0
var diagnostics := {"route_retries":0,"bounded_backoffs":0,"abandoned_jobs":0}
var notifications := NotificationManager.new()


func _init(data: WorldData, manager: ConstructionManager, headcount: int = 0) -> void:
	world = data
	construction = manager
	navigation = SettlementNavigation.new(data)
	if world.simulation.is_empty():
		_initialize(headcount if headcount>0 else int(RULES.entries.start.headcount))
	state = world.simulation
	_ensure_p05_state()
	for job: Dictionary in state.jobs.values():
		track_job(job,1)
	clock.frequency = state.config.frequency
	clock.speed = state.speed
	for resource: Dictionary in world.resources:
		var kind := "food" if resource.type=="forage" else str(resource.type)
		if kind in KINDS:
			if not sources.has(kind):
				sources[kind] = []
			sources[kind].append(resource)
	for records: Array in sources.values():
		records.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			return a.cell.distance_squared_to(world.starting_site)<b.cell.distance_squared_to(world.starting_site))
	construction.changed.connect(_on_construction)
	construction.placement_constraint = _placement_conflict
	_sync_buildings()
	AgricultureManager.sync(self)
	PastureManager.sync(self)
	if state.animals.is_empty() and int(state.tick)==0:
		LivestockManager.spawn_starting_herd(self)
	HerdManager.sync(self)
	_assign_housing()
	_survey_sources()
	navigation.prepare()


func _placement_conflict(cells: Array) -> String:
	if state.camp in cells:
		return "Keep the communal store clear."
	for worker: Dictionary in state.people.values():
		if cell(worker) in cells:
			return "Wait for villagers to clear the footprint."
	return ""


func _survey_sources() -> void:
	navigation.survey(state.camp)
	water_banks.clear()
	for deposit: Dictionary in sources.get("water",[]):
		var banks: Array[Vector2i] = []
		for dz in range(-2,3):
			for dx in range(-24,3):
				var point: Vector2i = deposit.cell+Vector2i(dx,dz)
				if not navigation.local_reach.has(point):
					continue
				for delta: Vector2i in WorldGrid.CARDINAL:
					var index := WorldGrid.index(point+delta,world.config.size)
					if index>=0 and world.water[index]>0:
						banks.append(point)
						break
		water_banks[deposit.id] = banks
	working_sources.clear()
	for kind: String in sources:
		working_sources[kind] = []
		for deposit: Dictionary in sources[kind]:
			if access(deposit.id,state.camp,true).x>=0:
				working_sources[kind].append(deposit)


func _ensure_p05_state() -> void:
	if not state.has("calendar"):
		state["calendar"] = SeasonalCalendar.make_state()
	if not state.has("fields"):
		state["fields"] = {}
	if not state.has("soil_mods"):
		state["soil_mods"] = {}
	if not state.has("animals"):
		state["animals"] = {}
	if not state.has("herds"):
		state["herds"] = {}
	if not state.has("pastures"):
		state["pastures"] = {}
	if not state.has("next_animal"):
		state["next_animal"] = 1
	if not state.has("settlement_name"):
		state["settlement_name"] = "Dewabhumi"
	if not state.has("difficulty"):
		state["difficulty"] = DifficultyConfig.get_preset("Standard")
	if not state.has("progression"):
		state["progression"] = SettlementProgression.make_state()
	if not state.has("objectives"):
		state["objectives"] = ObjectiveTracker.make_state()
	if not state.has("tutorial"):
		state["tutorial"] = TutorialManager.make_state()
	if not state.has("growth"):
		state["growth"] = PopulationGrowth.make_state()
	if not state.has("version") or int(state.version)<2:
		state.version = 2


func _initialize(headcount: int) -> void:
	var config: Dictionary = RULES.entries.start.duplicate()
	config.headcount = headcount
	config.households = ceili(headcount/3.0)
	var stock := {"food":headcount*int(config.food_per_person),"water":headcount*int(config.water_per_person),
		"timber":int(config.timber),"stone":int(config.stone),"clay":int(config.clay),"tools":int(config.tools),
		"millet_seed":24,"rice_seed":24,"barley_seed":24,"manure":6}
	world.simulation = {"version":2,"config":config,"tick":0,"speed":1,"next_job":1,"next_animal":1,
		"camp":navigation.access(world.starting_site,world.starting_site),"people":{},"households":{},
		"inventories":{CAMP:SettlementInventory.make(maxi(600,headcount*18),stock)},
		"jobs":{},"sites":{},"employment":{},"priority":{"build":2,"gather":2,"haul":2},
		"gather":{"timber":true,"stone":true,"clay":true,"food":true,"water":true},
		"ledger":{},"completed":{},"initial":stock.duplicate(),"failures":{},"regrowth":{},
		"calendar":SeasonalCalendar.make_state(),"fields":{},"soil_mods":{},"animals":{},"herds":{},"pastures":{}}
	for i in headcount:
		var id := "villager-%04d" % (i+1)
		var household := "household-%03d" % (i%int(config.households)+1)
		if not world.simulation.households.has(household):
			world.simulation.households[household] = {"members":[],"home":""}
		world.simulation.households[household].members.append(id)
		var offset := Vector2i(i%5-2,(i/5)%5-2)
		var spawn: Vector2i = world.simulation.camp+offset
		if not WorldGrid.can_traverse(world,spawn):
			spawn = world.simulation.camp
		world.simulation.people[id] = {"id":id,"name":"Villager %02d" % (i+1),"household":household,
			"age":19+(i*7)%35,"position":Vector2(spawn)+Vector2.ONE*.5,
			"home":"","employment":"","activity":"Idle","job":"","hunger":16.0+float(i%9),
			"thirst":20.0+float(i%11),"energy":76.0+float(i%16),"health":100.0,
			"movement_speed":float(config.speed),"experience":0,"retry":0,"failed_target":"","reason":""}
		world.simulation.inventories[id] = SettlementInventory.make(config.carry)


func update(delta: float) -> void:
	state.speed = clock.speed
	var count := clock.frame(delta)
	if count>0:
		requests_left = maxi(5,state.people.size()/10)
	for step in count:
		tick()


func tick() -> void:
	var started := Time.get_ticks_usec()
	state.tick += 1
	SeasonalCalendar.advance(state.calendar,int(state.tick))
	if state.tick%50==0:
		_regrow()
	if state.tick%5==0:
		AgricultureManager.tick(self,5)
		LivestockManager.tick(self,5)
	if state.tick%30==0:
		FoodStorageSystem.tick_spoilage(self)
	if state.tick%15==0:
		var prog := SettlementProgression.evaluate(self)
		if bool(prog.get("advanced",false)):
			notifications.push("success","Milestone reached: %s!" % str(prog.stage.name),int(state.tick),"","stage_"+str(prog.stage.id))
		for obj_title: String in ObjectiveTracker.evaluate(self):
			notifications.push("success","Objective completed: %s" % obj_title,int(state.tick),"","obj_"+obj_title)
		var newcomer := PopulationGrowth.evaluate(self)
		if not newcomer.is_empty():
			notifications.push("info","New settler %s arrived in the settlement." % newcomer,int(state.tick),newcomer,"arrival_"+newcomer)
		TutorialManager.evaluate(self)
		notifications.evaluate_simulation(self)
	var people: Dictionary = state.people
	for id: String in people:
		var villager: Dictionary = people[id]
		if state.tick%5==0:
			_apply_needs(villager)
		SettlementWorker.advance(self,villager)
	var ids: Array = people.keys()
	if not ids.is_empty():
		for offset in mini(12,ids.size()):
			var worker: Dictionary = people[ids[(int(state.tick)*12+offset)%ids.size()]]
			if worker.job.is_empty() and worker.retry<=state.tick:
				SettlementJobs.assign(self,worker)
	var elapsed := Time.get_ticks_usec()-started
	tick_usec += elapsed
	tick_count += 1
	max_tick_usec = maxi(max_tick_usec,elapsed)


func _apply_needs(worker: Dictionary) -> void:
	var c_mult := float(state.get("difficulty",{}).get("consumption_mult",1.0))
	worker.hunger = minf(100.0,worker.hunger+0.54*c_mult)
	worker.thirst = minf(100.0,worker.thirst+0.77*c_mult)
	worker.energy = maxf(0.0,worker.energy-(.38 if worker.job.is_empty() else .62))
	if worker.hunger>=98.0 or worker.thirst>=98.0:
		worker.health = maxf(20.0,worker.health-.10)
	else:
		worker.health = minf(100.0,worker.health+.16)
	var job: Dictionary = state.jobs.get(worker.job,{})
	if maxf(worker.hunger,worker.thirst)>=93.0 and job.get("type") in ["gather","build","produce","deliver","haul"] and job.get("phase")==0:
		cancel(worker,"Urgent food or water need",false)
	if not job.is_empty() and not worker.job.is_empty() and int(state.tick)-int(job.created)>int(clock.frequency*125):
		cancel(worker,"Job exceeded its retry window.")


func _on_construction(ids: PackedStringArray, terrain: PackedInt32Array) -> void:
	var changed_cells: Array[Vector2i] = []
	var connectivity_changed := false
	for id in ids:
		var building: Dictionary = world.edits.entities.get(id,{})
		if not building.is_empty() and building.get("stage",4)==0:
			changed_cells.append_array(_footprint(building))
		elif building.is_empty():
			if footprints.has(id):
				changed_cells.append_array(footprints[id])
				footprints.erase(id)
			else:
				connectivity_changed = true
	for index in terrain:
		var point := WorldGrid.coordinates(index,world.config.size)
		changed_cells.append(point)
		for delta: Vector2i in WorldGrid.CARDINAL:
			changed_cells.append(point+delta)
	if connectivity_changed:
		navigation.invalidate()
		_survey_sources()
		paths.clear()
	elif not changed_cells.is_empty():
		navigation.refresh_cells(changed_cells)
		var dirty := {}
		for point: Vector2i in changed_cells:
			dirty[point] = true
		for worker_id: String in paths.keys():
			var route: Dictionary = paths[worker_id]
			var cells: Array = route.get("cells",[])
			for idx in range(int(route.get("next",0)),cells.size()):
				if dirty.has(cells[idx]):
					paths.erase(worker_id)
					break
	_sync_buildings()
	AgricultureManager.sync(self)
	PastureManager.sync(self)
	HerdManager.sync(self)
	for id in ids:
		var building: Dictionary = world.edits.entities.get(id,{})
		if not building.is_empty() and building.get("stage",0)==4:
			var bname := str(AssetRegistry.building(str(building.definition)).get("name",building.definition))
			notifications.push("success","%s completed." % bname,int(state.tick),id,"built_"+id)
		if world.edits.entities.has(id):
			continue
		for worker: Dictionary in state.people.values():
			var job: Dictionary = state.jobs.get(worker.job,{})
			if worker.employment==id:
				worker.employment = ""
			if job.get("target")==id or job.get("source")==id:
				cancel(worker,"The work site or store was removed.")
	_assign_housing()


func _footprint(building: Dictionary) -> Array[Vector2i]:
	var extent := PlacementValidator.footprint(AssetRegistry.building(building.definition),building.get("rotation",0))
	var cells: Array[Vector2i] = []
	for y in extent.y:
		for x in extent.x:
			cells.append(Vector2i(building.origin)+Vector2i(x,y))
	return cells


func _sync_buildings() -> void:
	for id: String in world.edits.entities:
		var building: Dictionary = world.edits.entities[id]
		var definition := AssetRegistry.building(building.definition)
		if not footprints.has(id):
			footprints[id] = _footprint(building)
		if not state.inventories.has(id):
			state.inventories[id] = SettlementInventory.make(maxi(100,int(definition.capacity)))
		if building.definition=="workshop" and building.get("stage",4)==4 and not state.employment.has(id):
			state.employment[id] = 1
		if building.get("stage",4)<4 and not state.sites.has(id):
			state.sites[id] = {"labor":0,"materials_paid":false}
	for id: String in state.inventories.keys():
		if id==CAMP or state.people.has(id) or world.edits.entities.has(id) or state.fields.has(id) or state.pastures.has(id):
			continue
		var inventory: Dictionary = state.inventories[id]
		for kind: String in inventory.stock:
			record("loss",kind,-int(inventory.stock[kind]))
		state.inventories.erase(id)
		state.sites.erase(id)
		state.employment.erase(id)


func _assign_housing() -> void:
	var remaining := {}
	for id: String in world.edits.entities:
		var building: Dictionary = world.edits.entities[id]
		var spec := AssetRegistry.building(building.definition)
		if building.get("stage",4)==4 and spec.category=="housing":
			remaining[id] = spec.capacity
	for house: Dictionary in state.households.values():
		if remaining.get(house.home,0)<house.members.size():
			house.home = ""
		if house.home.is_empty():
			for id: String in remaining:
				if remaining[id]>=house.members.size():
					house.home = id
					break
		if not house.home.is_empty():
			remaining[house.home] -= house.members.size()
		for id: String in house.members:
			state.people[id].home = house.home


func cell(worker: Dictionary) -> Vector2i:
	return Vector2i(Vector2(worker.position).floor())


func access(id: String, from: Vector2i, reachable_only: bool = false) -> Vector2i:
	if id==CAMP:
		var camp: Vector2i = state.camp
		return camp if WorldGrid.can_traverse(world,camp) else navigation.access(camp,from)
	if world.resource_by_id.has(id):
		var deposit: Dictionary = world.resource_by_id[id]
		if deposit.type=="water":
			var closest := Vector2i(-1,-1)
			var distance := INF
			for point: Vector2i in water_banks.get(id,[]):
				var score: float = point.distance_squared_to(from)
				if score<distance and WorldGrid.can_traverse(world,point):
					distance = score
					closest = point
			return closest
		if not deposit.blocking and (not reachable_only or navigation.local_reach.has(deposit.cell)) and WorldGrid.can_traverse(world,deposit.cell):
			return deposit.cell
		return navigation.access(deposit.cell,from,Vector2i.ONE,reachable_only)
	if state.fields.has(id):
		var cells: Array = state.fields[id].get("cells",[])
		var best := Vector2i(-1,-1)
		var dist := INF
		for i in range(0,cells.size(),maxi(1,cells.size()/8)):
			var pt: Vector2i = cells[i]
			if WorldGrid.can_traverse(world,pt):
				var d := pt.distance_squared_to(from)
				if d<dist:
					dist = d
					best = pt
		return best
	if state.pastures.has(id):
		var gate: Vector2i = state.pastures[id].get("access",Vector2i(-1,-1))
		if gate.x>=0 and WorldGrid.can_traverse(world,gate):
			return gate
		var cells: Array = state.pastures[id].get("interior",[])
		if not cells.is_empty():
			return navigation.access(cells[0],from)
		return Vector2i(-1,-1)
	if state.animals.has(id):
		var animal: Dictionary = state.animals[id]
		var pt := Vector2i(Vector2(animal.position).floor())
		if WorldGrid.can_traverse(world,pt):
			return pt
		return navigation.access(pt,from)
	var building: Dictionary = world.edits.entities.get(id,{})
	if building.is_empty():
		return Vector2i(-1,-1)
	return navigation.access(building.origin,from,PlacementValidator.footprint(AssetRegistry.building(building.definition),building.get("rotation",0)))


func deplete_tree(id: String) -> void:
	state.regrowth[id] = int(state.tick)+int(clock.frequency)*int(state.config.tree_regrowth_minutes)
	navigation.refresh_cells([world.resource_by_id[id].cell])
	resource_changed.emit(id)


func _regrow() -> void:
	for deposit: Dictionary in sources.get("water",[]):
		var ws := world.resource_state(deposit.id)
		var cap := int(deposit.capacity)
		var qty := int(ws.get("quantity",0))
		if qty<cap:
			var add := mini(cap-qty,maxi(4,cap/2))
			world.set_resource_quantity(deposit.id,qty+add)
	for id: String in state.regrowth.keys():
		if int(state.regrowth[id])>int(state.tick):
			continue
		var deposit: Dictionary = world.resource_by_id[id]
		if not ConstructionOccupancy.entries(world,deposit.cell).is_empty():
			continue
		if world.set_resource_quantity(id,int(deposit.capacity)):
			state.regrowth.erase(id)
			record("regrowth","timber",int(deposit.capacity))
			navigation.refresh_cells([deposit.cell])
			resource_changed.emit(id)


func record(event: String, kind: String, amount: int) -> void:
	var key := event+":"+kind
	state.ledger[key] = int(state.ledger.get(key,0))+amount


func stock(kind: String) -> int:
	var count := 0
	for inventory: Dictionary in state.inventories.values():
		count += SettlementInventory.quantity(inventory,kind)
	return count


func track_job(job: Dictionary, direction: int) -> void:
	var kind: String = job.kind
	var type: String = job.type
	var count_keys := [type,type+"|"+str(job.target),type+"@"+str(job.source),type+"#"+kind,type+"|"+str(job.target)+"#"+kind]
	for key: String in count_keys:
		_adjust(job_counts,key,direction)
	var amount := direction*int(job.amount)
	if amount==0:
		return
	if job.phase==0:
		_adjust(outgoing,str(job.source)+"#"+kind,amount)
	if type in ["deliver","gather","haul","haul_goods","deliver_seed","haul_field"]:
		_adjust(incoming,str(job.target)+"#"+kind,amount)


func _adjust(index: Dictionary, key: String, change: int) -> void:
	var next := int(index.get(key,0))+change
	if next==0:
		index.erase(key)
	else:
		index[key] = next


func finish(worker: Dictionary) -> void:
	var job: Dictionary = state.jobs.get(worker.job,{})
	if not job.is_empty():
		state.completed[job.type] = int(state.completed.get(job.type,0))+1
		worker.experience += 1
	worker.failed_target = ""
	worker.fail_streak = 0
	cancel(worker,"",false)


func cancel(worker: Dictionary, reason: String, remember: bool = true) -> void:
	var job: Dictionary = state.jobs.get(worker.job,{})
	var backoff := 1
	if remember and not reason.is_empty():
		state.failures[reason] = int(state.failures.get(reason,0))+1
		if reason in ["No accessible interaction cell.","Destination unreachable."]:
			diagnostics.route_retries += 1
		elif reason=="Job exceeded its retry window.":
			diagnostics.abandoned_jobs += 1
		var streak := int(worker.get("fail_streak",0))+1
		worker.fail_streak = streak
		backoff = mini(18*(1<<mini(streak-1,3)),144)
		if streak>1:
			diagnostics.bounded_backoffs += 1
		worker.failed_target = "" if streak>=6 else job.get("destination","")
	worker.reason = reason
	worker.retry = int(state.tick)+backoff
	worker.activity = "Recovering" if not reason.is_empty() else "Idle"
	paths.erase(worker.id)
	if not job.is_empty():
		track_job(job,-1)
	state.jobs.erase(worker.job)
	worker.job = ""


func transfer(from: String, to: String, kind: String, amount: int) -> int:
	var moved := SettlementInventory.transfer(state.inventories.get(from,{}),state.inventories.get(to,{}),kind,amount)
	if moved>0:
		record("transfer",kind,moved)
	return moved


func apply_difficulty(diff: Dictionary) -> void:
	state.difficulty = diff.duplicate(true)
	if int(state.tick)!=0:
		return
	var f_mult := float(diff.get("starting_food_mult",1.0))
	var t_mult := float(diff.get("starting_timber_mult",1.0))
	var inv: Dictionary = state.inventories[CAMP]
	if absf(f_mult-1.0)>0.01:
		var cur_f := SettlementInventory.quantity(inv,"food")
		var next_f := maxi(10,roundi(float(cur_f)*f_mult))
		SettlementInventory.change(inv,"food",next_f-cur_f)
		state.initial["food"] = next_f
	if absf(t_mult-1.0)>0.01:
		var cur_t := SettlementInventory.quantity(inv,"timber")
		var next_t := maxi(10,roundi(float(cur_t)*t_mult))
		SettlementInventory.change(inv,"timber",next_t-cur_t)
		state.initial["timber"] = next_t


func conservation() -> Dictionary:
	var differences := {}
	var tracked := KINDS+["tools","worked_timber","millet","rice","barley","milk","millet_seed","rice_seed","barley_seed","manure"]
	for kind in tracked:
		var expected := int(state.initial.get(kind,0))
		for event in ["gather","produce","consume","construction","loss","spoil"]:
			expected += int(state.ledger.get(event+":"+kind,0))
		differences[kind] = stock(kind)-expected
	return differences
