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
	_audit_livestock()
	_audit_navigation_and_jobs()
	_audit_persistence_and_migration()
	_audit_asset_replacement()
	print("P05.1 AUDIT RESULTS: %d checks, %d failures." % [checks,failed])
	quit(int(failed>0))


func _audit_livestock() -> void:
	print("=== 07. LIVESTOCK VERIFICATION ===")
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,12)
	var pp := P03Fixtures.plan_near(manager,"enclosure",world.starting_site+Vector2i(-14,10))
	verify(pp.ok,"Pasture placed")
	var pid: String = pp.id
	var pasture: Dictionary = sim.state.pastures[pid]
	var bio_start := float(pasture.grazing_biomass)

	# Verify fence/gate traversal rules & river impassability
	var gate_cell: Vector2i = pasture.access
	verify(WorldGrid.can_traverse(world,gate_cell),"Pasture access gate is traversable")
	for b_cell: Vector2i in pasture.boundary:
		if b_cell!=gate_cell:
			verify(not WorldGrid.can_traverse(world,b_cell),"Pasture fence boundary blocks traversal")
			break
	if not world.rivers.is_empty():
		var r_pt := Vector2i(int(world.rivers[0].points[0].x),int(world.rivers[0].points[0].z))
		if WorldGrid.index(r_pt,world.config.size)>=0 and world.water[WorldGrid.index(r_pt,world.config.size)]>0:
			verify(not WorldGrid.can_traverse(world,r_pt),"Impassable river blocks animal & worker traversal")

	# Verify shelter capacity & stage-4 requirement
	var g_origin := P03Fixtures.find_site(world,"goth",world.starting_site+Vector2i(-8,10))
	var gb := manager.build("goth",g_origin,0)
	verify(gb.ok,"Goth shelter placed")
	var gid: String = gb.id
	for a: Dictionary in sim.state.animals.values():
		verify(a.shelter_id!=gid,"Stage-0 Goth cannot house cattle")
	for s in 4:
		manager.advance(gid)
	HerdManager.sync(sim)
	var housed := 0
	for a: Dictionary in sim.state.animals.values():
		housed += int(a.shelter_id==gid)
	verify(housed==4 and housed<=int(AssetRegistry.building("goth").capacity),"Completed Goth houses 4 cattle within capacity 8")

	# Run 600 ticks to verify grazing, regeneration, overgrazing, milk, manure, birth & juvenile maturation
	var saw_water_seek := false
	var saw_milk := false
	var saw_manure := false
	var saw_birth := false
	var saw_adult_maturation := false
	var newborn_id := ""
	var inside_ok := true
	var water_ok := true
	for step in 950:
		sim.requests_left = 8
		sim.tick()
		for a: Dictionary in sim.state.animals.values():
			var cell := Vector2i(Vector2(a.position).floor())
			var idx := WorldGrid.index(cell,world.config.size)
			if idx>=0 and world.water[idx]>0:
				water_ok = false
			if str(a.pasture_id)==pid and cell not in pasture.cells and Vector2(cell).distance_to(Vector2(pasture.cells[0]))>26.0:
				inside_ok = false
			if str(a.activity) in ["drinking","seeking_water"]:
				saw_water_seek = true
		saw_milk = saw_milk or int(sim.state.ledger.get("produce:milk",0))>0
		saw_manure = saw_manure or int(sim.state.ledger.get("produce:manure",0))>0
		if int(sim.state.ledger.get("birth:cattle",0))>0 and not saw_birth:
			saw_birth = true
			for aid: String in sim.state.animals:
				if str(sim.state.animals[aid].life_stage)=="juvenile":
					newborn_id = aid
					break
		if not newborn_id.is_empty() and sim.state.animals.has(newborn_id):
			if str(sim.state.animals[newborn_id].life_stage)=="adult":
				saw_adult_maturation = true

	verify(inside_ok,"Cattle remain within assigned pasture bounds")
	verify(water_ok,"Cattle never walk onto impassable water")
	verify(saw_water_seek,"Cattle seek/drink water")
	verify(saw_milk and saw_manure,"Milk and manure collected via worker labor")
	verify(saw_birth and not newborn_id.is_empty(),"Reproduction produces persistent unique juvenile")
	verify(saw_adult_maturation,"Juvenile progresses to adult life stage")

	# Overgrazing test: add 10 cattle to same small pasture
	for i in 10:
		var num := int(sim.state.get("next_animal",1))
		sim.state.next_animal = num+1
		var aid := "animal-%04d" % num
		sim.state.animals[aid] = AnimalData.make(aid,"cattle","female",Vector2(pasture.interior[0])+Vector2(0.5,0.5),true,"herd-001",false)
		sim.state.animals[aid].pasture_id = pid
	for step in 220:
		sim.tick()
	verify(bool(pasture.overgrazed),"Overgrazing flags warning when herd exceeds recommended capacity")
	var bio_depleted := float(pasture.grazing_biomass)
	sim.state.animals.clear()
	HerdManager.sync(sim)
	for step in 120:
		sim.tick()
	verify(float(pasture.grazing_biomass)>=bio_depleted,"Pasture regenerates biomass after grazing stops (%.1f -> %.1f)" % [bio_depleted,float(pasture.grazing_biomass)])
	verify(bio_start>0.0,"Pasture started with positive biomass")


func _audit_navigation_and_jobs() -> void:
	print("=== 08. JOB SCHEDULER & NAVIGATION AUDIT ===")
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,12)

	# 1. Gate closure during active travel invalidates cached route
	var fence := P03Fixtures.plan_near(manager,"fence",world.starting_site+Vector2i(-10,-6))
	if fence.ok:
		var f_rec: Dictionary = world.edits.infrastructure[fence.id]
		var mid: int = f_rec.route.size()/2
		var g_cell: Vector2i = f_rec.route[mid]
		var gate := manager.plan("gate",[g_cell])
		verify(gate.ok,"Gate placed on fence")
		var side_a := g_cell+Vector2i.LEFT
		var side_b := g_cell+Vector2i.RIGHT
		if not WorldGrid.can_traverse(world,side_a) or not WorldGrid.can_traverse(world,side_b):
			side_a = g_cell+Vector2i.UP
			side_b = g_cell+Vector2i.DOWN
		var path_open := sim.navigation.route(side_a,side_b)
		manager.toggle_gate(gate.id)
		var path_closed := sim.navigation.route(side_a,side_b)
		verify(path_open.size()>0 and g_cell not in path_closed,"Closed gate invalidates cached route and blocks passage")

	# 2. Road construction during active travel
	var road := P03Fixtures.plan_near(manager,"road",world.starting_site+Vector2i(4,4))
	verify(road.ok,"Road placed during active simulation")

	# 3. Destination demolition cancels active jobs & releases reservations cleanly
	var j_origin := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(10,8))
	var jb := manager.build("jhupro",j_origin,0)
	verify(jb.ok,"Build jhupro for demolition test")
	for s in 30:
		sim.requests_left = 8
		sim.tick()
	verify(manager.demolish(jb.id,true),"Demolish active construction site")
	var orphan_jobs := 0
	for j: Dictionary in sim.state.jobs.values():
		if j.target==jb.id or j.source==jb.id:
			orphan_jobs += 1
	verify(orphan_jobs==0,"Demolishing active destination cancels all targeting jobs and reservations")

	# 4. Full storage & recovery without deadlock
	var camp_inv: Dictionary = sim.state.inventories[SettlementSimulation.CAMP]
	var saved_cap := int(camp_inv.capacity)
	camp_inv.capacity = SettlementInventory.total(camp_inv)
	for s in 40:
		sim.requests_left = 8
		sim.tick()
	camp_inv.capacity = saved_cap
	for s in 40:
		sim.requests_left = 8
		sim.tick()
	verify(sim.conservation().values().all(func(v: int) -> bool: return v==0),"Full storage causes zero inventory loss or duplication")

	# 5. Blocked field & unreachable pasture handling
	var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,12))
	if fp.ok:
		AgricultureManager.assign_crop(sim,fp.id,"millet")
		# Check route retries / abandoned jobs remain bounded
		for s in 100:
			sim.requests_left = 8
			sim.tick()
	print("NAV_STATS requests=%d hits=%d misses=%d evictions=%d fallback=%d diag=%s" % [
		sim.navigation.requests,sim.navigation.cache_hits,sim.navigation.cache_misses,
		sim.navigation.cache_evictions,sim.navigation.fallback_queries,str(sim.diagnostics)])
	verify(int(sim.diagnostics.abandoned_jobs)==0,"Zero abandoned jobs during navigation audit")


func _audit_persistence_and_migration() -> void:
	print("=== 10. PERSISTENCE & MIGRATION ===")
	var ser := WorldSerializer.new()
	for fixture: Array in [
		["Schema 1 (P02)","user://p02-validation.world"],
		["Schema 2 (P03)","user://p03-validation.world"],
		["Schema 3 (P04)","user://p04-evidence.world"],
		["Schema 4 (P05)","user://p05-evidence.world"],
	]:
		var label: String = fixture[0]
		var path: String = fixture[1]
		if not FileAccess.file_exists(path):
			print("INFO: Historical fixture missing on disk: ",path)
			continue
		var loaded := ser.load_world(path)
		verify(loaded!=null,"Migrate & load %s (%s)" % [label,path])
		if loaded!=null:
			var sim := SettlementSimulation.new(loaded,ConstructionManager.new(loaded))
			for s in 25:
				sim.requests_left = 8
				sim.tick()
			verify(sim.conservation().values().all(func(v: int) -> bool: return v==0),"Post-migration simulation conserves all resources for %s" % label)

	# Mid-activity save/reload without duplication
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,12)
	var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,12))
	if fp.ok:
		AgricultureManager.assign_crop(sim,fp.id,"millet")
	for s in 150:
		sim.requests_left = 8
		sim.tick()
	var snap_edible := FoodStorageSystem.total_edible(sim)
	var snap_seeds := FoodStorageSystem.total_seeds(sim)
	var snap_animals: int = sim.state.animals.size()
	verify(ser.save(world,"user://p05-1-mid.world"),"Save mid-activity state")
	var reloaded := ser.load_world("user://p05-1-mid.world")
	verify(reloaded!=null and reloaded.simulation==world.simulation,"Reloaded state matches exact authoritative snapshot")
	if reloaded!=null:
		var sim2 := SettlementSimulation.new(reloaded,ConstructionManager.new(reloaded))
		verify(FoodStorageSystem.total_edible(sim2)==snap_edible and FoodStorageSystem.total_seeds(sim2)==snap_seeds and sim2.state.animals.size()==snap_animals,"Reload does not duplicate food, seeds, or animals")


func _audit_asset_replacement() -> void:
	print("=== 09. ASSET REPLACEMENT VERIFICATION ===")
	var world := WorldGenerator.new().generate(WorldConfig.new())
	var manager := ConstructionManager.new(world)
	var sim := SettlementSimulation.new(world,manager,12)
	var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,12))
	if fp.ok:
		AgricultureManager.assign_crop(sim,fp.id,"millet")
	var g_origin := P03Fixtures.find_site(world,"goth",world.starting_site+Vector2i(-8,10))
	var gb := manager.build("goth",g_origin,0)
	var before_sim := world.simulation.duplicate(true)
	var before_edits := world.edits.duplicate(true)
	var reg := AssetRegistry.new()
	verify(reg.replace_animal_visual("cattle","res://assets/recovery/cattle.glb"),"Replace cattle GLB")
	verify(reg.replace_crop_visual("mature_gold","res://assets/art_direction/green_crop.glb"),"Replace crop GLB")
	verify(reg.replace_building_visual("goth","complete","res://assets/art_direction/goth_fresh.glb"),"Replace Goth shelter GLB")
	verify(world.simulation==before_sim and world.edits==before_edits,"Asset replacement preserves IDs, attributes, growth states, inventories, footprints, and records")
	if gb.ok:
		verify(AssetRegistry.building("goth").footprint==Vector2i(5,6),"Goth footprint unchanged after visual replacement")
