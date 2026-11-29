class_name NotificationManager
extends RefCounted

const MAX_HISTORY := 60
const COOLDOWN_TICKS := 120

var history: Array[Dictionary] = []
var last_sent: Dictionary = {}
var last_tick := -1


func push(severity: String, message: String, tick: int, entity_id: String = "", dedup_key: String = "") -> bool:
	var key := dedup_key if not dedup_key.is_empty() else severity+":"+message
	if last_sent.has(key) and tick-int(last_sent[key])<COOLDOWN_TICKS:
		return false
	last_sent[key] = tick
	history.push_front({
		"severity": severity,
		"message": message,
		"tick": tick,
		"entity_id": entity_id,
		"key": key,
	})
	if history.size()>MAX_HISTORY:
		history.resize(MAX_HISTORY)
	return true


func evaluate_simulation(sim: SettlementSimulation) -> void:
	var tick := int(sim.state.tick)
	if tick==last_tick:
		return
	last_tick = tick
	var analysis := FoodSustainabilityAnalyzer.analyze(sim)
	if str(analysis.risk_level) in ["High","Critical"]:
		push("warning","Food reserves low (~%.1f days remaining)." % float(analysis.days_remaining),tick,"","food_low")
	if sim.stock("water")<=sim.state.people.size():
		push("warning","Stored water is running low.",tick,"","water_low")
	for fid: String in sim.state.fields:
		var f: Dictionary = sim.state.fields[fid]
		if str(f.state)=="mature_crop":
			push("info","Field %s (%s) is ready for harvest." % [fid,str(f.crop_id)],tick,fid,"harvest_"+fid)
		for prob: String in f.get("problems",[]):
			if prob.begins_with("Seed shortage"):
				push("warning","%s on %s." % [prob,fid],tick,fid,"seed_"+fid)
			elif prob.begins_with("Out of season"):
				push("warning","%s on %s." % [prob,fid],tick,fid,"season_"+fid)
	for pid: String in sim.state.pastures:
		var p: Dictionary = sim.state.pastures[pid]
		if bool(p.get("overgrazed",false)):
			push("warning","Pasture %s is overgrazed." % pid,tick,pid,"overgraze_"+pid)
	for aid: String in sim.state.animals:
		var a: Dictionary = sim.state.animals[aid]
		if float(a.hunger)>=80.0:
			push("warning","Animal %s is hungry." % aid,tick,aid,"ahunger_"+aid)
		elif float(a.thirst)>=80.0:
			push("warning","Animal %s is thirsty." % aid,tick,aid,"athirst_"+aid)
	var housing_cap := 0
	for e: Dictionary in sim.world.edits.entities.values():
		if e.get("stage",0)==4 and AssetRegistry.building(str(e.definition)).get("category")=="housing":
			housing_cap += int(AssetRegistry.building(str(e.definition)).get("capacity",0))
	if sim.state.people.size()>housing_cap and tick>60:
		push("info","Housing shortage: %d/%d villagers housed." % [sim.state.people.size(),housing_cap],tick,"","housing_short")
