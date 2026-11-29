class_name WorldPopulationPresentation
extends RefCounted

var data: WorldData
var terrain: Terrain3D
var asset_ids: Dictionary = {}
var plants_by_definition: Dictionary = {}
var vegetation_by_resource: Dictionary = {}
var registry := AssetRegistry.new()
var cover: ValleyGroundCover
var detail: ValleyWoodlandDetail


func _init(source: WorldData, ground: Terrain3D) -> void:
	data = source
	terrain = ground


func install() -> void:
	for plant in data.vegetation:
		var definition: String = plant.definition
		if not plants_by_definition.has(definition):
			plants_by_definition[definition] = []
		plants_by_definition[definition].append(plant)
		if not plant.resource.is_empty():
			vegetation_by_resource[plant.resource] = definition
	for definition: String in plants_by_definition:
		var spec := registry.vegetation_visual(definition)
		if spec.is_empty():
			continue
		var asset := Terrain3DMeshAsset.new()
		asset.name = definition
		# Ship the authored full-detail canopy and let Terrain3D reduce it by distance
		# through its own LOD ranges instead of showing the reduced mesh everywhere.
		asset.scene_file = load(spec.mesh)
		asset.set_lod0_range(46.0)
		asset.set_lod1_range(104.0)
		asset.set_fade_margin(7.0)
		asset.set_lod_range(asset.last_lod,670.0)
		var id := asset_ids.size()
		asset_ids[definition] = id
		terrain.assets.set_mesh_asset(id,asset)
		_update_batch(definition)
	_install_nature_props()
	if DisplayServer.get_name()!="headless":
		cover = preload("res://scenes/world/valley_ground_cover.gd").new()
		terrain.get_parent().add_child(cover)
		cover.install(data)
		detail = preload("res://scenes/world/valley_woodland_detail.gd").new()
		terrain.get_parent().add_child(detail)
		detail.install(data)


func _update_batch(definition: String) -> void:
	var id: int = asset_ids[definition]
	var transforms: Array[Transform3D] = []
	for plant in plants_by_definition[definition]:
		if not plant.resource.is_empty() and not data.resource_state(plant.resource).available:
			continue
		var scale: float = plant.scale
		transforms.append(Transform3D(Basis(Vector3.UP,plant.yaw).scaled(Vector3.ONE*scale),position_at(plant.cell)))
	terrain.instancer.clear_by_mesh(id)
	if not transforms.is_empty():
		terrain.instancer.add_transforms(id,transforms)


func update_resource(id: String, quantity: int) -> bool:
	if not data.set_resource_quantity(id,quantity):
		return false
	if vegetation_by_resource.has(id):
		_update_batch(vegetation_by_resource[id])
	return true


func position_at(cell: Vector2i) -> Vector3:
	return Vector3(float(cell.x),data.cell_height(WorldGrid.index(cell,data.config.size)),float(cell.y))


func add_demo_buildings(root: Node3D) -> void:
	for entity in data.edits.entities.values():
		var footprint: Vector2i = AssetRegistry.building(entity.definition).footprint
		_add_grid_floor(root,entity.origin,footprint)
		var visual := registry.building_visual(entity.definition)
		if visual==null:
			continue
		var model := visual.instantiate() as Node3D
		root.add_child(model)
		model.position = position_at(entity.origin+footprint/2)


func _add_grid_floor(root: Node3D, origin: Vector2i, footprint: Vector2i) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end := Vector2i.ONE * (data.config.size-1)
	var start := (origin-Vector2i.ONE).max(Vector2i.ZERO)
	var finish := (origin+footprint+Vector2i.ONE).min(end)
	# Sample each metre tile at half-metre intervals to follow the terrain.
	for z in range(start.y*2,finish.y*2):
		for x in range(start.x*2,finish.x*2):
			var corner := Vector2(x,z)*.5
			for offset in [Vector2.ZERO,Vector2(.5,0),Vector2(0,.5),
					Vector2(.5,0),Vector2(.5,.5),Vector2(0,.5)]:
				var point: Vector2 = corner+offset
				var height := terrain.data.get_height(Vector3(point.x,0,point.y))
				surface.set_uv(point)
				surface.add_vertex(Vector3(point.x,height+.045,point.y))
	surface.generate_normals()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "BuildingGridFloor"
	floor_mesh.mesh = surface.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://scenes/world/building_grid_floor.gdshader")
	material.set_shader_parameter("yard_center",Vector2(origin)+Vector2(footprint)*.5)
	material.set_shader_parameter("yard_radius",Vector2(footprint)*.5+Vector2.ONE*.75)
	material.set_shader_parameter("soil_texture",preload("res://assets/recovery/materials/bare_soil_albedo.png"))
	floor_mesh.material_override = material
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_mesh)



func replace_vegetation_visual(definition: String, path: String) -> bool:
	if not asset_ids.has(definition) or not ResourceLoader.exists(path,"PackedScene"):
		return false
	var candidate := load(path) as PackedScene
	if candidate==null:
		return false
	var node := candidate.instantiate()
	var found_mesh := node is MeshInstance3D or not node.find_children("*","MeshInstance3D",true,false).is_empty()
	node.free()
	if not found_mesh:
		return false
	var asset := Terrain3DMeshAsset.new()
	asset.name = definition
	asset.scene_file = candidate
	asset.set_lod_range(asset.last_lod,670.0)
	terrain.assets.set_mesh_asset(asset_ids[definition],asset)
	_update_batch(definition)
	return true


func _install_nature_props() -> void:
	if terrain==null or terrain.get_parent()==null:
		return
	var parent := terrain.get_parent()
	var groups := {
		"river_stone": {"path":"res://assets/production/nature/river_stone.glb","xforms":[]},
		"medium_rock": {"path":"res://assets/production/nature/medium_rock.glb","xforms":[]},
		"woodland_boulder": {"path":"res://assets/production/nature/woodland_boulder.glb","xforms":[]},
		"timber_debris": {"path":"res://assets/production/nature/timber_debris.glb","xforms":[]},
	}
	var size := data.config.size
	var r_step := maxi(1,data.access.size()/90)
	for i in range(0,data.access.size(),r_step):
		var c: Vector2i = data.access[i]
		var idx := WorldGrid.index(c,size)
		if idx>=0 and data.water[idx]==0:
			var yaw := float((c.x*13+c.y*29)%16)*PI/8.0
			var sc := 0.85+float((c.x+c.y)%4)*0.12
			groups["river_stone"].xforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*sc),position_at(c)+Vector3(0.4,0,0.4)))
	var b_count := 0
	var d_count := 0
	var m_count := 0
	for res: Dictionary in data.resources:
		var c: Vector2i = res.cell
		var yaw := float((c.x*17+c.y*11)%16)*PI/8.0
		if res.type=="stone" and m_count<70:
			m_count += 1
			groups["medium_rock"].xforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*0.95),position_at(c)+Vector3(0.5,0,0.5)))
		elif res.type=="timber":
			if d_count<85 and (c.x+c.y)%7==0:
				d_count += 1
				groups["timber_debris"].xforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*0.9),position_at(c)+Vector3(0.65,0,0.35)))
			elif b_count<45 and (c.x*3+c.y)%19==0:
				b_count += 1
				groups["woodland_boulder"].xforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*0.9),position_at(c)+Vector3(0.75,0,0.75)))
	for key: String in groups:
		var g: Dictionary = groups[key]
		var xforms: Array = g.xforms
		if xforms.is_empty() or not ResourceLoader.exists(str(g.path),"PackedScene"):
			continue
		var scene := load(str(g.path)) as PackedScene
		if scene==null:
			continue
		var inst := scene.instantiate()
		var mesh := _find_mesh_in(inst)
		inst.free()
		if mesh==null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i,xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "NatureProp_"+key
		mmi.multimesh = mm
		parent.add_child(mmi)


func _find_mesh_in(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var m := _find_mesh_in(child)
		if m!=null:
			return m
	return null
