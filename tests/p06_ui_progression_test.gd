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
	var sim := SettlementSimulation.new(world,manager,12)

	# 1. Stage 0 unlocks & locked buildings
	verify(SettlementProgression.current_stage(sim).id=="founding_camp","Start at Founding Camp")
	verify(SettlementProgression.is_unlocked(sim,"jhupro") and SettlementProgression.is_unlocked(sim,"field"),"Essential survival buildings unlocked at start")
	verify(not SettlementProgression.is_unlocked(sim,"granary") and not SettlementProgression.is_unlocked(sim,"kuti"),"Later-stage buildings locked at start")

	# 2. Tutorial progression & skip/restart
	verify(TutorialManager.current_step(sim).id=="move_camera","Tutorial starts at step 0")
	TutorialManager.mark_action(sim,"move_camera")
	TutorialManager.mark_action(sim,"inspect_villager")
	TutorialManager.mark_action(sim,"inspect_resources")
	verify(TutorialManager.current_step(sim).id=="build_jhupro","Tutorial advances on real player actions")
	TutorialManager.skip(sim)
	verify(TutorialManager.current_step(sim).is_empty(),"Tutorial can be skipped")
	TutorialManager.restart(sim)
	verify(not TutorialManager.current_step(sim).is_empty(),"Tutorial can be restarted")

	# 3. Notification deduplication
	var n := sim.notifications
	verify(n.push("warning","Test alert",10,"","test_key"),"First notification accepted")
	verify(not n.push("warning","Test alert",20,"","test_key"),"Duplicate notification within cooldown suppressed")
	verify(n.push("warning","Test alert",140,"","test_key"),"Notification accepted after cooldown")

	# 4. Build housing, field, pasture & advance to Pastoral Hamlet
	var j_origin := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(14,8))
	var jb := manager.build("jhupro",j_origin,0)
	verify(jb.ok,"Place Jhupro")
	for s in 4:
		manager.advance(jb.id)
	var fp := P03Fixtures.plan_near(manager,"field",world.starting_site+Vector2i(10,14))
	verify(fp.ok,"Place Field")
	AgricultureManager.assign_crop(sim,fp.id,"millet")
	var pp := P03Fixtures.plan_near(manager,"enclosure",world.starting_site+Vector2i(-14,10))
	verify(pp.ok,"Place Pasture")
	for i in 30:
		sim.requests_left = 10
		sim.tick()
	verify(SettlementProgression.current_stage(sim).id=="pastoral_hamlet","Stage advances to Pastoral Hamlet on real conditions")
	verify(SettlementProgression.is_unlocked(sim,"granary") and SettlementProgression.is_unlocked(sim,"goth"),"Pastoral Hamlet unlocks Granary and Goth")
	verify("build_housing" in sim.state.objectives.completed and "next_stage" in sim.state.objectives.completed,"Objectives complete from real gameplay")

	# 5. Controlled population expansion
	var k_origin := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(20,8))
	var kb := manager.build("jhupro",k_origin,0)
	for s in 4:
		manager.advance(kb.id)
	var k2_origin := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(26,8))
	var kb2 := manager.build("jhupro",k2_origin,0)
	for s in 4:
		manager.advance(kb2.id)
	var k3_origin := P03Fixtures.find_site(world,"jhupro",world.starting_site+Vector2i(20,14))
	var kb3 := manager.build("jhupro",k3_origin,0)
	for s in 4:
		manager.advance(kb3.id)
	# Housing capacity is now 16 > 12; run 260 ticks to trigger controlled immigration
	for i in 260:
		sim.requests_left = 10
		sim.tick()
	verify(sim.state.people.size()>12,"Controlled population expansion adds persistent settler when housing & food permit")
	verify(sim.conservation().values().all(func(v: int) -> bool: return v==0),"Resource conservation intact after population growth")

	# 6. Difficulty presets & conservation
	for preset: String in ["Relaxed","Standard","Challenging"]:
		var w2 := WorldGenerator.new().generate(WorldConfig.new())
		var s2 := SettlementSimulation.new(w2,ConstructionManager.new(w2),12)
		s2.apply_difficulty(DifficultyConfig.get_preset(preset))
		for t in 40:
			s2.requests_left = 8
			s2.tick()
		verify(s2.conservation().values().all(func(v: int) -> bool: return v==0),"Difficulty preset %s conserves all resources" % preset)

	# 7. Settings persistence
	var cfg := SettingsManager.defaults()
	cfg.controls.camera_sensitivity = 1.45
	verify(SettingsManager.save_settings(cfg),"Save settings")
	var loaded_cfg := SettingsManager.load_settings()
	verify(is_equal_approx(float(loaded_cfg.controls.camera_sensitivity),1.45),"Load persisted settings")

	# 8. SaveSlotManager & corrupt save recovery
	sim.state.settlement_name = "Gopala Valley"
	var saved := SaveSlotManager.save_slot("p06_test_slot",world,sim)
	verify(bool(saved.ok),"Save named slot with metadata")
	verify(not SaveSlotManager.latest_valid_save().is_empty(),"Latest valid save detected")
	var bad_path := "user://p06-corrupt.world"
	var f := FileAccess.open(bad_path,FileAccess.WRITE)
	f.store_string("CORRUPT")
	f.close()
	var ser := WorldSerializer.new()
	verify(ser.load_world(bad_path)==null and not ser.error.is_empty(),"Corrupt save rejected safely")
	var loaded := ser.load_world(str(saved.path))
	verify(loaded!=null and str(loaded.simulation.get("settlement_name",""))=="Gopala Valley","Reloaded save preserves settlement name and progression")
	SaveSlotManager.delete_slot(str(saved.path))

	print("P06 RESULTS: %d checks, %d failures." % [checks,failed])
	quit(int(failed>0))
