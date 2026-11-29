class_name ConstructionPresentation
extends RefCounted

var data: WorldData
var population: WorldPopulationPresentation
var root: Node3D
var nodes: Dictionary = {}

var materials: Dictionary = {}


func _init(world_data: WorldData, plants: WorldPopulationPresentation, parent: Node3D) -> void:
	data = world_data
	population = plants
	root = parent


func render(id: String) -> void:
	if nodes.has(id):
		var old: Node3D = nodes[id]
		root.remove_child(old)
		old.queue_free()
		nodes.erase(id)
	var record: Dictionary = data.edits.entities.get(id,{})
	var infrastructure: Dictionary = data.edits.infrastructure.get(id,{})
	if record.is_empty() and infrastructure.is_empty():
		return
	var container := Node3D.new()
	root.add_child(container)
	nodes[id] = container
	if not record.is_empty():
		_building(container,record)
		return
	match infrastructure.kind:
		"road":
			_land_surface(container,infrastructure.cells,"worn_path")
		"field":
			_land_surface(container,infrastructure.cells,"field_soil")
		"enclosure":
			_fence(container,infrastructure.boundary,infrastructure.access)
		"fence":
			_fence(container,infrastructure.route)
		"gate":
			_gate(container,infrastructure)
		"bridge":
			_bridge(container,infrastructure)


func _building(parent: Node3D, record: Dictionary) -> void:
	var angle: int = record.get("rotation",0)
	var footprint := PlacementValidator.footprint(AssetRegistry.building(record.definition),angle)
	var centre := Vector2(record.origin)+Vector2(footprint)*.5
	var at := ground(centre)
	var stage: int = record.get("stage",4)
	if stage>=1:
		population._add_grid_floor(parent,record.origin,footprint)
	var stage_key: String = ["planned","foundation","frame","walls","complete"][stage]
	var prefabricated := population.registry.building_visual(record.definition,stage_key)
	if prefabricated!=null:
		var instance := prefabricated.instantiate() as Node3D
		parent.add_child(instance)
		instance.position = at
		instance.rotation.y = -angle*PI*.5
		return
	var parts: Array[Transform3D] = []
	var half := Vector2(footprint)*.42
	if stage==0:
		for x in [-half.x,half.x]:
			for z in [-half.y,half.y]:
				parts.append(_box_transform(ground(centre+Vector2(x,z))+Vector3.UP*.23,Vector3(.12,.46,.12)))
		_batch(parent,parts,"#e3bf72")
		return
	parts.append(_box_transform(at+Vector3.UP*.09,Vector3(half.x*2.0,.18,half.y*2.0)))
	_batch(parent,parts,"#777166")
	if stage==1:
		return
	parts.clear()
	for x in [-half.x,half.x]:
		for z in [-half.y,half.y]:
			parts.append(_box_transform(at+Vector3(x,.96,z),Vector3(.15,1.9,.15)))
	for side in [-1.0,1.0]:
		parts.append(_box_transform(at+Vector3(half.x*side,1.86,0),Vector3(.15,.15,half.y*2.0)))
		parts.append(_box_transform(at+Vector3(0,1.86,half.y*side),Vector3(half.x*2.0,.15,.15)))
	_batch(parent,parts,"#75593b")
	if stage==3:
		parts.clear()
		for side in [-1.0,1.0]:
			parts.append(_box_transform(at+Vector3(half.x*side,.73,0),Vector3(.12,1.34,half.y*1.78)))
		parts.append(_box_transform(at+Vector3(0,.73,half.y),Vector3(half.x*1.78,1.34,.12)))
		_batch(parent,parts,"#a48760")


func _fence(parent: Node3D, route: Array, gap := Vector2i(-1,-1)) -> void:
	var pieces: Array[Transform3D] = []
	var visited := {}
	for index in route.size():
		var cell: Vector2i = route[index]
		if gap==cell or ConstructionOccupancy.has_kind(data,cell,"gate"):
			continue
		var start := ground(Vector2(cell)+Vector2.ONE*.5)
		if not visited.has(cell):
			pieces.append(_box_transform(start+Vector3.UP*.36,Vector3(.12,.78,.12)))
			visited[cell] = true
		if index+1>=route.size() or route[index+1]==gap or ConstructionOccupancy.has_kind(data,route[index+1],"gate"):
			continue
		var finish := ground(Vector2(route[index+1])+Vector2.ONE*.5)
		if start.is_equal_approx(finish):
			continue
		for height in [.26,.53]:
			pieces.append(_rail(start+Vector3.UP*height,finish+Vector3.UP*height,.09))
	_batch(parent,pieces,"#695239",population.registry.fence_visual())


func _gate(parent: Node3D, record: Dictionary) -> void:
	var cell: Vector2i = record.cells[0]
	var point := ground(Vector2(cell)+Vector2.ONE*.5)
	var direction := Vector3.RIGHT
	for owner in ConstructionOccupancy.entries(data,cell):
		var fence: Dictionary = data.edits.infrastructure[owner]
		if fence.kind=="fence":
			var index: int = fence.route.find(cell)
			var neighbour: Vector2i = fence.route[index+1] if index+1<fence.route.size() else fence.route[index-1]
			direction = Vector3(neighbour.x-cell.x,0,neighbour.y-cell.y).normalized()
			break
	var hinge := point-direction*.44
	var leaf := direction.rotated(Vector3.UP,PI*.5) if record.open else direction
	var pieces: Array[Transform3D] = []
	pieces.append(_box_transform(hinge+Vector3.UP*.41,Vector3(.14,.82,.14)))
	pieces.append(_box_transform(point+direction*.44+Vector3.UP*.41,Vector3(.14,.82,.14)))
	for y in [.30,.61]:
		pieces.append(_rail(hinge+Vector3.UP*y,hinge+leaf*.86+Vector3.UP*y,.10))
	_batch(parent,pieces,"#946f42")


func _bridge(parent: Node3D, record: Dictionary) -> void:
	var start := ground(Vector2(record.points[0])+Vector2.ONE*.5)
	var end := ground(Vector2(record.points[1])+Vector2.ONE*.5)
	var direction := Vector3(end.x-start.x,0,end.z-start.z).normalized()
	var across := direction.cross(Vector3.UP)
	var span := start.distance_to(end)
	var pieces: Array[Transform3D] = []
	var count := ceili(span/.42)
	for i in count+1:
		var ratio := float(i)/count
		var at := start.lerp(end,ratio)
		at.y = lerpf(at.y+.10,record.deck,smoothstep(0,.18,minf(ratio,1.0-ratio)))
		pieces.append(_rail(at-across*.72,at+across*.72,.42,.15))
	for side in [-1.0,1.0]:
		var rail_start := start+across*.67
		var rail_end := end+across*.67
		rail_start.y = record.deck+.58
		rail_end.y = record.deck+.58
		pieces.append(_rail(rail_start,rail_end,.10))
		for i in 5:
			var post := rail_start.lerp(rail_end,float(i)/4)
			pieces.append(_box_transform(post-Vector3.UP*.32,Vector3(.12,.75,.12)))
	_batch(parent,pieces,"#876847")


func draw_cells(parent: Node3D, cells: Array, color: String, offset: float, alpha: float = 1.0) -> void:
	if cells.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in cells:
		var top := -INF
		var index := WorldGrid.index(cell,data.config.size)
		if alpha<1.0 and index>=0 and data.water[index]>0:
			top = HydrologyGenerator.surface_at(data,cell)+.055
		for delta: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var point := ground(Vector2(cell)+delta)+Vector3.UP*offset
			point.y = maxf(point.y,top)
			tool.add_vertex(point)
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = _material(color,alpha)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _land_surface(parent: Node3D, cells: Array, texture_id: String) -> void:
	var footprint := {}
	for cell in cells:
		footprint[cell] = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in cells:
		var west := not footprint.has(cell+Vector2i.LEFT)
		var east := not footprint.has(cell+Vector2i.RIGHT)
		var north := not footprint.has(cell+Vector2i.UP)
		var south := not footprint.has(cell+Vector2i.DOWN)
		for z in 2:
			for x in 2:
				for delta: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
					var offset := (Vector2(x,z)+delta)*.5
					var position := Vector2(cell)+offset
					var out := (west and offset.x==0.0) or (east and offset.x==1.0) or (north and offset.y==0.0) or (south and offset.y==1.0)
					tool.set_color(Color(1,1,1,0.0 if out else .98))
					tool.set_uv(position*.31)
					tool.add_vertex(ground(position)+Vector3.UP*.055)
	tool.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not materials.has(texture_id):
		var material := StandardMaterial3D.new()
		material.albedo_texture = preload("res://assets/production/materials/Ground054/Ground054_1K-PNG_Color.png") if texture_id=="field_soil" else load("res://assets/recovery/materials/%s_albedo.png" % texture_id)
		if texture_id=="field_soil":
			material.albedo_color = Color("#776046")
		material.vertex_color_use_as_albedo = true
		material.roughness = .96
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[texture_id] = material
	instance.material_override = materials[texture_id]
	parent.add_child(instance)


func ground(point: Vector2) -> Vector3:
	var at := Vector3(point.x,0,point.y)
	at.y = population.terrain.data.get_height(at)
	return at


func _box_transform(at: Vector3, size: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(size),at)


func _rail(start: Vector3, finish: Vector3, width: float, height: float = -1.0) -> Transform3D:
	var direction := finish-start
	var axes := Basis.looking_at(direction)
	return Transform3D(axes.scaled_local(Vector3(width,height if height>0 else width,direction.length()+.018)),
		(start+finish)*.5)


func _batch(parent: Node3D, pieces: Array[Transform3D], color: String, template: Mesh = null) -> void:
	if pieces.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _material(color,1.0)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = box if template==null else template
	batch.instance_count = pieces.size()
	for index in pieces.size():
		batch.set_instance_transform(index,pieces[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = _material(color,1.0)
	parent.add_child(instance)


func _material(color: String, alpha: float) -> StandardMaterial3D:
	var key := "%s:%f" % [color,alpha]
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color,alpha)
		material.roughness = .93
		if alpha<1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = material
	return materials[key] as StandardMaterial3D

