class_name TutorialManager
extends RefCounted

const STEPS := [
	{"id":"move_camera","title":"1. Camera Controls","prompt":"Pan with WASD or middle-mouse drag, and scroll to zoom."},
	{"id":"inspect_villager","title":"2. Inspect Villagers","prompt":"Click a villager or choose one in the inspector to view needs and jobs."},
	{"id":"inspect_resources","title":"3. Starting Supplies","prompt":"Check Food, Timber, Stone, and Water on the top HUD."},
	{"id":"build_jhupro","title":"4. Build Housing","prompt":"Open Housing in the bottom toolbar and place a Jhupro."},
	{"id":"observe_delivery","title":"5. Watch Construction","prompt":"Workers automatically deliver timber/clay and build the Jhupro."},
	{"id":"designate_field","title":"6. Designate Field","prompt":"Open Agriculture, place a Field polygon, and press Enter."},
	{"id":"assign_crop","title":"7. Assign a Crop","prompt":"Select your field and choose Millet, Rice, or Barley."},
	{"id":"establish_pasture","title":"8. Cattle Pasture","prompt":"Open Livestock and enclose a Pasture for your starting cattle."},
	{"id":"food_overview","title":"9. Food Sustainability","prompt":"Open Settlement Management -> Economy/Food to monitor reserves."},
	{"id":"complete","title":"10. Ready to Govern","prompt":"Your settlement is underway! Reach Pastoral Hamlet to unlock new buildings."},
]


static func make_state() -> Dictionary:
	return {"step":0,"skipped":false,"completed":false,"flags":{}}


static func current_step(sim: SettlementSimulation) -> Dictionary:
	var tut: Dictionary = sim.state.get("tutorial",make_state())
	if bool(tut.get("skipped",false)) or bool(tut.get("completed",false)):
		return {}
	var idx := clampi(int(tut.get("step",0)),0,STEPS.size()-1)
	return STEPS[idx]


static func mark_action(sim: SettlementSimulation, action: String) -> void:
	if not sim.state.has("tutorial"):
		sim.state["tutorial"] = make_state()
	sim.state.tutorial.flags[action] = true
	evaluate(sim)


static func skip(sim: SettlementSimulation) -> void:
	if not sim.state.has("tutorial"):
		sim.state["tutorial"] = make_state()
	sim.state.tutorial.skipped = true


static func restart(sim: SettlementSimulation) -> void:
	sim.state["tutorial"] = make_state()


static func evaluate(sim: SettlementSimulation) -> void:
	if not sim.state.has("tutorial"):
		sim.state["tutorial"] = make_state()
	var tut: Dictionary = sim.state.tutorial
	if bool(tut.get("skipped",false)) or bool(tut.get("completed",false)):
		return
	var flags: Dictionary = tut.get("flags",{})
	var step := int(tut.get("step",0))
	var has_jhupro := false
	for e: Dictionary in sim.world.edits.entities.values():
		if e.definition in ["jhupro","kuti"]:
			has_jhupro = true
			break
	var has_crop := false
	for f: Dictionary in sim.state.fields.values():
		if not str(f.get("crop_id","")).is_empty():
			has_crop = true
			break
	var done_map := [
		bool(flags.get("move_camera",false)),
		bool(flags.get("inspect_villager",false)),
		bool(flags.get("inspect_resources",false)),
		has_jhupro,
		int(sim.state.completed.get("deliver",0))>=1 or int(sim.state.completed.get("build",0))>=1,
		not sim.state.fields.is_empty(),
		has_crop,
		not sim.state.pastures.is_empty(),
		bool(flags.get("food_overview",false)),
		false,
	]
	while step<STEPS.size()-1 and bool(done_map[step]):
		step += 1
	tut.step = step
	if step>=STEPS.size()-1 and bool(flags.get("ack_complete",false)):
		tut.completed = true
