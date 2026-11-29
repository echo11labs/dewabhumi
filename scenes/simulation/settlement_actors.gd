class_name SettlementActors
extends Node3D

var simulation: SettlementSimulation
var registry: AssetRegistry
var models: Dictionary = {}
var carried: Dictionary = {}
var animal_models: Dictionary = {}
var animal_players: Dictionary = {}
var crop_batches: Dictionary = {}
var crop_stage_cache: Dictionary = {}
var crop_mesh_cache: Dictionary = {}


func install(sim: SettlementSimulation, asset_registry: AssetRegistry = null) -> void:
	simulation = sim
	registry = asset_registry if asset_registry!=null else AssetRegistry.new()
	for worker: Dictionary in sim.state.people.values():
		var scene := load("res://assets/generated/worker%d.glb" % (models.size()%5)) as PackedScene
		var actor := scene.instantiate() as Node3D
		add_child(actor)
		var bundle := MeshInstance3D.new()
		var shape := CapsuleMesh.new()
		shape.radius = .15
		shape.height = .53
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#9b774b")
		shape.material = material
		bundle.mesh = shape
		bundle.position = Vector3(.24,.60,.09)
		bundle.rotation.z = PI*.43
		actor.add_child(bundle)
		bundle.hide()
		models[worker.id] = actor
		carried[worker.id] = bundle
		actor.position = _position(worker)
	_sync_animals()
	_sync_crops()


func update(delta: float, camera_target: Vector3) -> void:
	var sample := float(simulation.state.tick)/simulation.clock.frequency
	for id: String in models:
		var worker: Dictionary = simulation.state.people[id]
		var actor: Node3D = models[id]
		var destination := _position(worker)
		if destination.distance_squared_to(camera_target)>140.0*140.0:
			actor.position = destination
			continue
		var movement := destination-actor.position
		if absf(movement.x)+absf(movement.z)>.012:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(movement.x,movement.z),minf(1.0,delta*12.0))
		actor.position = actor.position.lerp(destination,minf(1.0,delta*18.0))
		var active: bool = worker.activity in ["Travelling","Carrying","Gathering","Working"]
		var work: bool = worker.activity in ["Gathering","Working"]
		actor.rotation.x = sin(sample*(11.0 if work else 8.0)+actor.get_index())*(.13 if work else .06) if active else 0.0
		actor.scale.y = .74 if worker.activity=="Resting" else 1.0
		carried[id].visible = not simulation.state.inventories[id].stock.is_empty()
	_sync_animals(delta,camera_target,sample)
	_sync_crops()


func _sync_animals(delta: float = 0.0, camera_target: Vector3 = Vector3.ZERO, sample: float = 0.0) -> void:
	var animals: Dictionary = simulation.state.animals
	for id: String in animal_models.keys():
		if not animals.has(id):
			var dead: Node3D = animal_models[id]
			remove_child(dead)
			dead.queue_free()
			animal_models.erase(id)
			animal_players.erase(id)
	for id: String in animals:
		var animal: Dictionary = animals[id]
		if not animal_models.has(id):
			var scene := registry.animal_visual(str(animal.get("species","cattle")))
			var node := scene.instantiate() as Node3D if scene!=null else Node3D.new()
			add_child(node)
			animal_models[id] = node
			for candidate in node.find_children("*","AnimationPlayer",true,false):
				animal_players[id] = candidate
				break
			node.position = _ground_pos(Vector2(animal.position))
		var actor: Node3D = animal_models[id]
		var dest := _ground_pos(Vector2(animal.position))
		var is_juv := str(animal.get("life_stage","adult"))=="juvenile"
		var base_scale := 0.68 if is_juv else 1.0
		if delta<=0.0 or (camera_target!=Vector3.ZERO and dest.distance_squared_to(camera_target)>140.0*140.0):
			actor.position = dest
			actor.scale = Vector3.ONE*base_scale
			continue
		var movement := dest-actor.position
		var player: AnimationPlayer = animal_players.get(id)
		# Skinned cattle dominate the 250-head frame tail. Pause mixer work for animals the camera
		# cannot resolve instead of evaluating every skeleton in the valley.
		var near := camera_target==Vector3.ZERO or dest.distance_squared_to(camera_target)<58.0*58.0
		if is_instance_valid(player):
			var clip := "walk" if absf(movement.x)+absf(movement.z)>0.05 else "iddle"
			if not near:
				if player.is_playing():
					player.pause()
			elif player.current_animation!=clip and player.has_animation(clip):
				player.play(clip)
			elif not player.is_playing():
				player.play(clip)
		if absf(movement.x)+absf(movement.z)>0.012:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(movement.x,movement.z),minf(1.0,delta*8.0))
		actor.position = actor.position.lerp(dest,minf(1.0,delta*10.0))
		var act := str(animal.get("activity","idle"))
		actor.rotation.x = 0.14 if act=="grazing" else (0.18 if act=="drinking" else 0.0)
		actor.scale = Vector3(base_scale,base_scale*(0.76 if act=="resting" else 1.0),base_scale)


func _sync_crops() -> void:
	var fields: Dictionary = simulation.state.fields
	for id: String in crop_batches.keys():
		if not fields.has(id):
			var old: MultiMeshInstance3D = crop_batches[id]
			remove_child(old)
			old.queue_free()
			crop_batches.erase(id)
			crop_stage_cache.erase(id)
	for id: String in fields:
		var field: Dictionary = fields[id]
		var stage := CropField.visual_stage(field)
		var kind := str(field.get("crop_id",""))
		var visual_key := kind+"/"+stage
		if crop_stage_cache.get(id,"")==visual_key:
			continue
		crop_stage_cache[id] = visual_key
		if crop_batches.has(id):
			var prev: MultiMeshInstance3D = crop_batches[id]
			remove_child(prev)
			prev.queue_free()
			crop_batches.erase(id)
		if stage in ["soil","prepared"]:
			continue
		var mesh := _crop_mesh(kind,stage)
		if mesh==null:
			continue
		var cells: Array = field.get("cells",[])
		if cells.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var clusters := 3 if stage in ["mature_green","mature_gold","growing"] else 2
		mm.instance_count = cells.size()*clusters
		var scale_y := 0.74 if stage=="seedling" else (0.92 if stage=="growing" else 1.0)
		for i in cells.size():
			var cell: Vector2i = cells[i]
			var idx := WorldGrid.index(cell,simulation.world.config.size)
			var y := simulation.world.cell_height(idx) if idx>=0 else 0.0
			var jx := float((cell.x*37+cell.y*13)%10)/40.0-0.125
			var jz := float((cell.x*19+cell.y*41)%10)/40.0-0.125
			var yaw := float((cell.x*7+cell.y*23)%16)*PI/8.0
			for sample in clusters:
				var lane := .5 if clusters==1 else float(sample+1)/float(clusters+1)
				var plant_scale := Vector3(.93,scale_y, .93)
				var xform := Transform3D(Basis(Vector3.UP,yaw+sample*.61).scaled(plant_scale),
					Vector3(float(cell.x)+lane+jx*.35,y,float(cell.y)+.5+jz*.50))
				mm.set_instance_transform(i*clusters+sample,xform)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)
		crop_batches[id] = mmi


func _crop_mesh(kind: String, stage: String) -> Mesh:
	var key := kind+"/"+stage
	if crop_mesh_cache.has(key):
		return crop_mesh_cache[key]
	if kind in ["millet","rice","barley"]:
		var mesh := preload("res://scenes/world/valley_plant_mesh.gd").build(kind,stage)
		crop_mesh_cache[key] = mesh
		return mesh
	var scene := registry.crop_visual(stage)
	if scene==null:
		return null
	var root := scene.instantiate()
	var found := _find_mesh(root)
	root.free()
	crop_mesh_cache[key] = found
	return found


func _find_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var m := _find_mesh(child)
		if m!=null:
			return m
	return null


func _ground_pos(at: Vector2) -> Vector3:
	var cell := Vector2i(at.floor())
	var idx := WorldGrid.index(cell,simulation.world.config.size)
	var ground := simulation.world.cell_height(idx) if idx>=0 else 0.0
	return Vector3(at.x,ground,at.y)


func _position(worker: Dictionary) -> Vector3:
	var at: Vector2 = worker.position
	var ground := simulation.world.cell_height(WorldGrid.index(simulation.cell(worker),simulation.world.config.size))
	for id: String in ConstructionOccupancy.entries(simulation.world,simulation.cell(worker)):
		var record: Dictionary = simulation.world.edits.infrastructure[id]
		if record.kind=="bridge":
			ground = maxf(ground,float(record.deck)+.16)
	return Vector3(at.x,ground,at.y)
