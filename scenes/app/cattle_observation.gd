extends RefCounted

# ART-01C closure: observe living cattle inside the real settlement simulation.
# This drives the same tick, needs and presentation code the game runs; nothing here
# writes to the simulation rules. It logs what the player would actually see.

const SEGMENTS := [
	{"name": "natural", "from": 0, "to": 239},
	{"name": "walking", "from": 240, "to": 479},
	{"name": "grazing", "from": 480, "to": 719},
	{"name": "drinking", "from": 720, "to": 899},
	{"name": "shelter", "from": 900, "to": 1199},
	{"name": "release", "from": 1200, "to": 1439},
]

var root: Window
var out := ""
var rows: Array[Dictionary] = []


func observe(application: Control, directory: String) -> bool:
	root = application.get_tree().root
	out = directory
	var demo: Node3D = application.get("demo")
	while demo.busy or demo.data == null:
		await application.get_tree().process_frame
	await application.call("_on_start_settlement")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var sim: SettlementSimulation = demo.simulation
	demo.world_view.size = Vector2i(1920, 1080)
	demo._fit_view()
	sim.clock.speed = 0
	var start := sim.world.starting_site
	var shelter := _build_shelter(sim, start)
	var pasture := P03Fixtures.plan_near(sim.construction, "enclosure", start + Vector2i(-18, 9))
	if pasture.ok:
		demo.construction_view.render(pasture.id)
	for step in 150:
		sim.requests_left = 4
		sim.tick()
	HerdManager.sync(sim)
	if sim.state.animals.is_empty():
		print("ART-01C CATTLE no animals present")
		return false
	var focus := str(sim.state.animals.keys()[0])
	var shelter_id := str(sim.state.animals[focus].get("shelter_id", ""))
	if shelter_id.is_empty() and not shelter.is_empty():
		shelter_id = shelter
	var shelter_center := _shelter_center(sim, shelter_id)
	var file := FileAccess.open(out.path_join("cattle-observation.csv"), FileAccess.WRITE)
	file.store_line("frame,tick,phase,animal,activity,animation,scale_y,x,z,heading_deg,velocity_deg,speed_mps,turn_dps,heading_error_deg,shelter_distance,animation_playing")
	var last := Vector3.ZERO
	var last_yaw := 0.0
	var armed := false
	var reached_shelter := false
	var entering := false
	var leaving := false
	var accumulator := 0.0
	var shots: Array[String] = []
	for frame in 1440:
		var phase := _phase_name(frame)
		var animal: Dictionary = sim.state.animals.get(focus, {})
		if animal.is_empty():
			break
		_apply_phase(sim, focus, phase, frame, shelter_center)
		if frame == 900 and not shelter_center == Vector3.ZERO:
			entering = true
		sim.requests_left = 4
		# The simulation runs at clock.frequency ticks per simulated second, not once per frame.
		var step_seconds := 1.0 / maxf(1.0, float(sim.clock.frequency))
		accumulator += root.get_process_delta_time()
		while accumulator >= step_seconds:
			sim.tick()
			accumulator -= step_seconds
		var actor: Node3D = demo.actors.animal_models.get(focus)
		if actor == null:
			continue
		demo.actors.update(1.0 / 60.0, Vector3.ZERO)
		demo.target = Vector3(actor.position.x, actor.position.y, actor.position.z)
		demo.zoom_index = 0
		demo._update_camera()
		demo.camera.size *= 0.46
		if not armed:
			last = actor.position
			last_yaw = actor.rotation.y
			armed = true
			continue
		var dt := 1.0 / 60.0
		var velocity := (actor.position - last) / dt
		var speed := velocity.length()
		var yaw := actor.rotation.y
		var turn := _delta_deg(yaw, last_yaw) / dt
		var heading_error := _delta_deg(yaw, atan2(velocity.x, velocity.z)) if speed > 0.10 else 0.0
		var distance := 0.0 if shelter_center == Vector3.ZERO else Vector2(actor.position.x, actor.position.z).distance_to(Vector2(shelter_center.x, shelter_center.z))
		var player: AnimationPlayer = demo.actors.animal_players.get(focus)
		var clip := ""
		if is_instance_valid(player):
			clip = player.current_animation
		rows.append({
			"frame": frame, "tick": int(sim.state.tick), "phase": phase, "activity": str(animal.get("activity", "")),
			"clip": clip, "speed": speed, "turn": turn, "error": heading_error, "distance": distance,
			"scale_y": actor.scale.y, "x": actor.position.x, "z": actor.position.z,
		})
		file.store_line("%d,%d,%s,%s,%s,%s,%.3f,%.3f,%.3f,%.1f,%.1f,%.3f,%.1f,%.1f,%.2f,%s" % [
			frame, int(sim.state.tick), phase, focus, str(animal.get("activity", "")), clip,
			actor.scale.y, actor.position.x, actor.position.z, rad_to_deg(yaw),
			rad_to_deg(atan2(velocity.x, velocity.z)) if speed > 0.02 else 0.0, speed, turn, heading_error,
			distance, str(is_instance_valid(player))])
		if distance > 0.0 and distance < 6.0 and str(animal.get("activity", "")) == "resting":
			reached_shelter = true
		if entering and distance > 6.0:
			entering = false
		if phase == "shelter" and frame % 60 == 0:
			var here := Vector2i(floori(animal.position.x), floori(animal.position.y))
			print("ART-01C SHELTER frame=%d pos=%s target=%s activity=%s cooldown=%d here_ok=%s next_ok=%s" % [
				frame, str(animal.position), str(animal.get("target_position", Vector2.ZERO)), str(animal.get("activity", "")),
				int(animal.get("move_cooldown", 0)), str(WorldGrid.can_traverse(sim.world, here)),
				str(WorldGrid.can_traverse(sim.world, here + Vector2i(1, 0)))])
		if phase == "release" and rows.size() > 4 and distance > float(rows[-2].distance) + 0.05:
			leaving = true
		if _should_capture(frame):
			var path := out.path_join("cattle-%04d-%s.png" % [frame, phase])
			await _save(path)
			shots.append(path.get_file())
		last = actor.position
		last_yaw = yaw
	file.close()
	var restored := await _save_load(demo, focus)
	var summary := _summarise(reached_shelter, leaving, restored)
	var report := FileAccess.open(out.path_join("cattle-observation-summary.txt"), FileAccess.WRITE)
	if report != null:
		report.store_string(str(summary.text))
		report.close()
	print("ART-01C CATTLE frames=%d focus=%s shelter=%s activities=%s walking=%d heading_err_mean=%.1f heading_err_p95=%.1f max_turn=%.0f shelter_reached=%s leaving=%s restore=%s shots=%d" % [
		sim.tick_count, focus, shelter_id, str(summary.activities), summary.walking,
		summary.heading_mean, summary.heading_p95, summary.max_turn,
		str(reached_shelter), str(leaving), str(restored), shots.size()])
	return sim.tick_count > 0 and int(summary.walking) > 120 and restored


func _build_shelter(sim: SettlementSimulation, start: Vector2i) -> String:
	for offset: Vector2i in [Vector2i(-9, 11), Vector2i(-13, 7), Vector2i(9, -11), Vector2i(-16, 13)]:
		var cell := P03Fixtures.find_site(sim.world, "goth", start + offset)
		if cell.x < 0:
			continue
		var site := sim.construction.build("goth", cell, 0)
		if not site.ok:
			continue
		for step in 4:
			sim.construction.advance(site.id)
		if int(sim.world.edits.entities.get(site.id, {}).get("stage", 0)) < 4:
			continue
		sim.requests_left = 0
		return str(site.id)
	return ""


func _shelter_center(sim: SettlementSimulation, id: String) -> Vector3:
	var entity: Dictionary = sim.world.edits.entities.get(id, {})
	if entity.is_empty():
		return Vector3.ZERO
	var origin: Vector2i = entity.origin
	var footprint: Vector2i = AssetRegistry.building(str(entity.definition)).footprint
	var centre := Vector2(origin) + Vector2(footprint) * 0.5
	return Vector3(centre.x, sim.world.cell_height(WorldGrid.index(Vector2i(centre.floor()), sim.world.config.size)), centre.y)


func _phase_name(frame: int) -> String:
	for segment: Dictionary in SEGMENTS:
		if frame >= int(segment.from) and frame <= int(segment.to):
			return str(segment.name)
	return "release"


func _apply_phase(sim: SettlementSimulation, id: String, phase: String, frame: int, shelter: Vector3) -> void:
	var animal: Dictionary = sim.state.animals.get(id, {})
	if animal.is_empty():
		return
	for pasture: Dictionary in sim.state.pastures.values():
		pasture.grazing_biomass = maxf(float(pasture.get("grazing_biomass", 0.0)), 12.0)
		pasture.water_stock = maxi(int(pasture.get("water_stock", 0)), 12)
	match phase:
		"walking":
			animal.hunger = 6.0
			animal.thirst = 8.0
			animal.energy = 92.0
		"grazing":
			animal.hunger = 72.0
			animal.thirst = 12.0
			animal.energy = 86.0
		"drinking":
			animal.hunger = 20.0
			animal.thirst = 74.0
			animal.energy = 84.0
		"shelter":
			animal.hunger = 10.0
			animal.thirst = 10.0
			animal.energy = 6.0
			if frame == 900 and shelter != Vector3.ZERO:
				var point := _approach_point(sim, shelter, 7.0)
				animal.position = Vector2(point.x, point.z)
				animal.target_position = Vector2(shelter.x, shelter.z)
				animal.move_cooldown = 0
		"release":
			animal.hunger = 8.0
			animal.thirst = 8.0
			animal.energy = 96.0


func _approach_point(sim: SettlementSimulation, shelter: Vector3, radius: float) -> Vector3:
	for step in 24:
		var angle := TAU * float(step) / 24.0
		var point := shelter + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var cell := Vector2i(floori(point.x), floori(point.z))
		if not WorldGrid.can_traverse(sim.world, cell):
			continue
		if not ConstructionOccupancy.entries(sim.world, cell).is_empty():
			continue
		return Vector3(point.x, sim.world.cell_height(WorldGrid.index(cell, sim.world.config.size)), point.z)
	return shelter


func _should_capture(frame: int) -> bool:
	if frame in [30, 240, 480, 720, 900, 1200]:
		return true
	return frame > 0 and frame % 90 == 0


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(path)


func _save_load(demo: Node3D, focus: String) -> bool:
	var sim: SettlementSimulation = demo.simulation
	var serializer := WorldSerializer.new()
	if not serializer.save(sim.world, "user://art01c-cattle-observation.world"):
		return false
	var loaded := serializer.load_world("user://art01c-cattle-observation.world")
	if loaded == null or loaded.simulation == null:
		return false
	var before: Dictionary = sim.state.animals.get(focus, {})
	var after: Dictionary = loaded.simulation.animals.get(focus, {})
	if before.is_empty() or after.is_empty():
		return false
	if Vector2(after.position).distance_to(Vector2(before.position)) > 0.01:
		return false
	if str(after.activity) != str(before.activity):
		return false
	if not await demo._present(loaded):
		return false
	demo.actors.update(0.0, Vector3.ZERO)
	demo.target = demo.actors.animal_models[focus].position
	demo.zoom_index = 0
	demo._update_camera()
	demo.camera.size *= 0.5
	await _save(out.path_join("cattle-after-load.png"))
	return demo.actors.animal_models.has(focus)


func _summarise(reached_shelter: bool, leaving: bool, restored: bool) -> Dictionary:
	var activities := {}
	var errors: Array[float] = []
	var turns: Array[float] = []
	var walking := 0
	for row: Dictionary in rows:
		activities[row.activity] = int(activities.get(row.activity, 0)) + 1
		if float(row.speed) > 0.10:
			walking += 1
			errors.append(absf(float(row.error)))
		turns.append(absf(float(row.turn)))
	errors.sort()
	turns.sort()
	var mean := 0.0
	for value: float in errors:
		mean += value
	mean = mean / maxf(1.0, float(errors.size()))
	var text := "ART-01C cattle observation\n"
	text += "frames logged: %d\n" % rows.size()
	text += "activity frames: %s\n" % str(activities)
	text += "walking frames: %d\n" % walking
	text += "heading error mean/p95/max (deg): %.1f / %.1f / %.1f\n" % [mean, errors[int(errors.size() * 0.95)] if not errors.is_empty() else 0.0, errors[-1] if not errors.is_empty() else 0.0]
	text += "turn rate max (deg/s): %.0f\n" % (turns[-1] if not turns.is_empty() else 0.0)
	text += "animation clips: %s\n" % str(_clips())
	text += "shelter reached: %s, left shelter again: %s, save/load restored: %s\n" % [str(reached_shelter), str(leaving), str(restored)]
	text += "note: headings compare the rendered actor yaw with its measured world velocity; heading error is only sampled above 0.10 m/s.\n"
	return {"text": text, "activities": activities, "walking": walking, "heading_mean": mean,
		"heading_p95": errors[int(errors.size() * 0.95)] if not errors.is_empty() else 0.0,
		"max_turn": turns[-1] if not turns.is_empty() else 0.0}


func _clips() -> Dictionary:
	var clips := {}
	for row: Dictionary in rows:
		clips[row.clip] = int(clips.get(row.clip, 0)) + 1
	return clips


static func _delta_deg(a: float, b: float) -> float:
	return rad_to_deg(wrapf(a - b, -PI, PI))
