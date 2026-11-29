class_name BenchDiagnostics
extends RefCounted

# Temporary diagnostic switches for ART-01C performance isolation. They are read only
# from command-line user args and are never enabled during normal gameplay.


static func requested() -> Array[String]:
	var found: Array[String] = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--diag-"):
			found.append(arg.trim_prefix("--diag-"))
	return found


static func apply(demo: Node3D) -> Array[String]:
	var wanted := requested()
	var applied: Array[String] = []
	var population: Variant = demo.get("population")
	if wanted.has("no-cover") and population != null and is_instance_valid(population.cover):
		population.cover.visible = false
		applied.append("no-cover")
	if wanted.has("no-detail") and population != null and is_instance_valid(population.detail):
		population.detail.visible = false
		applied.append("no-detail")
	if wanted.has("simple-cattle"):
		var actors: Variant = demo.get("actors")
		if actors != null and not actors.animal_models.is_empty():
			_simplify_cattle(actors)
			applied.append("simple-cattle")
	if wanted.has("no-shadows"):
		for node: Node in demo.find_children("*", "DirectionalLight3D", true, false):
			var sun := node as DirectionalLight3D
			sun.shadow_enabled = false
			applied.append("no-shadows")
			break
	if wanted.has("no-audio"):
		AudioServer.set_bus_mute(0, true)
		applied.append("no-audio")
	return applied


static func _simplify_cattle(actors: Variant) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#d8d4c8")
	mesh.material = material
	for id: String in actors.animal_models.keys():
		var old: Node3D = actors.animal_models[id]
		var replacement := MeshInstance3D.new()
		replacement.mesh = mesh
		replacement.name = "SimpleCattle"
		replacement.rotation.x = PI * 0.5
		replacement.position = old.position
		replacement.scale = old.scale
		actors.add_child(replacement)
		actors.remove_child(old)
		old.queue_free()
		actors.animal_models[id] = replacement
	actors.animal_players.clear()
