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
	verify(_legacy_world(world),"Schema 2 opens without manufacturing population or stock")
	var sim := SettlementSimulation.new(world,manager)
	verify(sim.state.people.size()==12 and sim.state.households.size()==4,"12 persistent unique people in four households")
	verify(world.edits.entities.is_empty(),"Start without permanent structures")
	var source := SettlementInventory.make(10,{"stone":6})
	var dest := SettlementInventory.make(3)
	verify(SettlementInventory.transfer(source,dest,"stone",5)==3 and SettlementInventory.total(source)==3,"Transfer obeys capacity and conserves stock")
	verify(not SettlementInventory.change(source,"stone",-4),"Negative stock forbidden")
	sim.clock.speed = 0
	sim.update(.20)
	verify(sim.state.tick==0,"Pause stops authoritative updates")
	sim.clock.speed = 4
	sim.update(.20)
	verify(sim.state.tick==4,"4× clock advances four fixed ticks")
	var planned := {}
	for kind: String in ["material_yard","jhupro","workshop"]:
		var origin := P03Fixtures.find_site(world,kind,world.starting_site+Vector2i(8+planned.size()*8,9))
		var build := manager.build(kind,origin,0)
		verify(build.ok,"Place "+kind)
		if not build.ok:
			quit(1)
			return
		planned[kind] = build.id
	for kind: String in SettlementSimulation.KINDS:
		var accessible := 0
		for deposit: Dictionary in sim.sources.get(kind,[]):
			accessible += int(sim.access(deposit.id,sim.state.camp,true).x>=0)
		print("ACCESS ",kind," ",accessible)
	var save := WorldSerializer.new()
	var initial_timber: int = sim.state.initial.timber
	var reservation_valid := true
	var saw_concurrent := false
	var checkpoints: Array[int] = [100,350,750,1500,2500]
	for index in 2500:
		sim.requests_left = 8
		sim.tick()
		if world.edits.entities[planned.workshop].stage==4:
			sim.state.employment[planned.workshop] = 1
		if index%17==0:
			var claims := {}
			for job: Dictionary in sim.state.jobs.values():
				if job.phase!=0 or job.amount<=0 or job.type=="produce":
					continue
				var key := str(job.source)+"/"+str(job.kind)
				claims[key] = int(claims.get(key,0))+int(job.amount)
				var available := int(world.resource_state(job.source).get("quantity",0)) if world.resource_by_id.has(job.source) else SettlementInventory.quantity(sim.state.inventories[job.source],job.kind)
				reservation_valid = reservation_valid and int(claims[key])<=available
			saw_concurrent = saw_concurrent or claims.size()>2
		if index in checkpoints or index==2499:
			print("TICK ",sim.state.tick," stage=",world.edits.entities[planned.jhupro].stage,
				" jobs=",sim.state.jobs.size()," complete=",sim.state.completed," failures=",sim.state.failures)
		if index==100:
			verify(save.save(world,"user://p04-test.world"),"Save with jobs in flight")
			var loaded := save.load_world("user://p04-test.world")
			verify(loaded!=null and loaded.simulation==world.simulation and loaded.edits==world.edits,"Save preserves active jobs, residents, inventories and reservations")
			if loaded==null:
				printerr(save.error)
				quit(1)
				return
			sim = SettlementSimulation.new(loaded,ConstructionManager.new(loaded))
			world = loaded
			manager = sim.construction
	verify(world.edits.entities[planned.jhupro].stage==4,"Physical deliveries and labor complete a Jhupro after reload")
	verify(world.edits.entities[planned.material_yard].stage==4,"Workers complete storage yard")
	verify(int(sim.state.completed.get("deliver",0))>0 and int(sim.state.completed.get("build",0))>=8,"Material delivery and four construction stages executed")
	verify(int(sim.state.ledger.get("gather:timber",0))>0 and initial_timber>0,"Gather actual timber")
	verify(int(sim.state.completed.get("eat",0))>0 and int(sim.state.completed.get("drink",0))>0 and int(sim.state.completed.get("rest",0))>0,"Needs use inventories and rest destinations")
	verify(int(sim.state.ledger.get("gather:water",0))>0,"Collect freshwater from a reachable riverbank")
	verify(int(sim.state.completed.get("produce",0))>0,"Workshop produces building material")
	var hosted := 0
	for worker: Dictionary in sim.state.people.values():
		hosted += int(worker.home==planned.jhupro)
	verify(hosted==3,"Whole household assigned within four-place capacity")
	verify(manager.demolish(planned.jhupro,true),"Completed home demolition succeeds")
	var remaining := 0
	for worker: Dictionary in sim.state.people.values():
		remaining += int(worker.home==planned.jhupro)
	verify(remaining==0,"Demolition clears home assignments")
	verify(saw_concurrent and reservation_valid,"Concurrent jobs never reserve more than available source stock")
	verify(sim.state.regrowth.size()>0,"Depleted timber records schedule explicit regrowth")
	var vanished: String = sim.state.regrowth.keys()[0] if not sim.state.regrowth.is_empty() else ""
	if not vanished.is_empty():
		verify(world.resource_state(vanished).quantity==0,"Tree deposit stays depleted until scheduled regrowth")
		sim.state.regrowth[vanished] = sim.state.tick
		sim._regrow()
		verify(world.resource_state(vanished).quantity>0,"Scheduled regrowth updates the authoritative standing resource")
	var fence := P03Fixtures.plan_near(manager,"fence",world.starting_site+Vector2i(-12,-8))
	if fence.ok:
		var record: Dictionary = world.edits.infrastructure[fence.id]
		var cell: Vector2i = record.route[record.route.size()/2]
		var gate := manager.plan("gate",[cell])
		verify(gate.ok and WorldGrid.can_traverse(world,cell),"Open gate available to worker routes")
		if gate.ok:
			var revision := sim.navigation.revision
			manager.toggle_gate(gate.id)
			verify(not WorldGrid.can_traverse(world,cell) and sim.navigation.revision>revision,"Closed gate invalidates cached worker routes")
	else:
		verify(false,"Find fence fixture")
	var before_visuals := world.simulation.duplicate(true)
	var registry := AssetRegistry.new()
	verify(registry.replace_building_visual("jhupro","complete","res://assets/art_direction/jhupro_dark.glb") and before_visuals==world.simulation,
		"Replacing a building GLB leaves live economy records intact")
	var planned_cancel := P03Fixtures.find_site(world,"material_yard",world.starting_site+Vector2i(18,12))
	var pending := manager.build("material_yard",planned_cancel,0)
	var had_assignment := false
	if pending.ok:
		for tick in 40:
			sim.requests_left = 8
			sim.tick()
			if sim.state.jobs.values().any(func(job: Dictionary) -> bool: return job.target==pending.id):
				had_assignment = true
				break
		manager.demolish(pending.id,true)
	verify(had_assignment and not sim.state.jobs.values().any(func(job: Dictionary) -> bool: return job.target==pending.get("id")),
		"Demolition cancels live reservations for a construction site")
	var invariant := sim.conservation()
	print("RESOURCE DELTAS ",invariant)
	verify(invariant.values().all(func(value: int) -> bool: return value==0),"All stock reconciles with explicit sources and sinks")
	for job: Dictionary in sim.state.jobs.values():
		verify(sim.state.people[job.worker].job==job.id,"No abandoned job "+job.id)
	var heads := P03Fixtures.bridge_near(world)
	if heads.size()==2:
		verify(sim.navigation.route(heads[0],heads[1]).is_empty(),"Unreachable riverbank rejected before a bridge is committed")
		var bridge := manager.plan("bridge",heads)
		verify(bridge.ok and sim.navigation.route(heads[0],heads[1]).size()>0,"Worker navigation follows validated bridge")
	else:
		verify(false,"Bridge fixture found")
	print("P04 RESULTS: ",checks," checks, ",failed," failures.")
	quit(int(failed>0))

func _legacy_world(world: WorldData) -> bool:
	var path := "user://p04-schema2-test.world"
	var payload := var_to_bytes({"base":world.base_snapshot(),"edits":world.edits})
	var saver := WorldSerializer.new()
	var writer := FileAccess.open_compressed(path,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if writer==null:
		return false
	writer.store_32(WorldSerializer.MAGIC)
	writer.store_32(2)
	writer.store_32(payload.size())
	writer.store_buffer(saver._sha256(payload))
	writer.store_buffer(payload)
	writer.close()
	var loaded := saver.load_world(path)
	return loaded!=null and loaded.simulation.is_empty() and loaded.edits==world.edits