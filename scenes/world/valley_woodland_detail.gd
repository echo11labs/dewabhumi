class_name ValleyWoodlandDetail
extends Node3D

const PROPS := {
	"sapling": "res://assets/production/valley/sapling.glb",
	"dead_tree": "res://assets/production/valley/dead_tree.glb",
	"stump": "res://assets/production/valley/stump.glb",
	"fallen_branch": "res://assets/production/valley/fallen_branch.glb",
	"litter": "res://assets/production/valley/litter.glb",
}

var data: WorldData
var candidates: Dictionary = {}
var batches: Dictionary = {}


func install(source: WorldData) -> void:
	data = source
	candidates = scatter(source)
	for kind: String in candidates:
		var mesh := _find_mesh(PROPS[kind])
		if mesh==null:
			push_warning("ValleyWoodlandDetail missing mesh for "+kind)
			continue
		var batch := MultiMeshInstance3D.new()
		batch.name = kind.capitalize()+"Detail"
		# The imported glTF material does not always flag COLOR_0 as albedo, which rendered saplings
		# and deadwood pure white inside a MultiMesh. Force the authored vertex palette explicitly.
		var palette := StandardMaterial3D.new()
		palette.vertex_color_use_as_albedo = true
		palette.roughness = .93
		palette.cull_mode = BaseMaterial3D.CULL_DISABLED
		batch.material_override = palette
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["dead_tree","sapling"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.extra_cull_margin = 6.0
		var buffer := MultiMesh.new()
		buffer.transform_format = MultiMesh.TRANSFORM_3D
		buffer.mesh = mesh
		batch.multimesh = buffer
		add_child(batch)
		batches[kind] = buffer
	refresh()


# Deterministic from the world seed. Decorative only: no resource, occupancy or inventory writes.
static func scatter(source: WorldData) -> Dictionary:
	var result := {"sapling":[],"dead_tree":[],"stump":[],"fallen_branch":[],"litter":[]}
	var rng := source.config.random_stream(1487)
	var patches := source.config.seeded_noise(2111,.041)
	var size := source.config.size
	for z in range(3,size-4,2):
		for x in range(3,size-4,2):
			var cell := Vector2i(x,z)
			var index := WorldGrid.index(cell,size)
			if index<0 or source.water[index]>0 or source.slope[index]>.36 or source.blocker_by_cell.has(cell):
				continue
			var woods := source.biome[index] in [2,3]
			var edge := false
			if not woods:
				for direction: Vector2i in WorldGrid.CARDINAL:
					if source.biome[WorldGrid.index(cell+direction*3,size)] in [2,3]:
						edge = true
						break
			if not woods and not edge:
				continue
			var patch := patches.get_noise_2d(cell.x,cell.y)
			var kind := ""
			if woods and patch>-.10 and rng.randf()<.17:
				kind = "litter"
			elif woods and rng.randf()<.0035:
				kind = "dead_tree"
			elif woods and rng.randf()<.009:
				kind = "stump"
			elif woods and rng.randf()<.022:
				kind = "fallen_branch"
			elif rng.randf()<.030:
				kind = "sapling"
			if not kind.is_empty():
				result[kind].append({
					"cell":cell,
					"yaw":rng.randf_range(0,TAU),
					"scale":rng.randf_range(.82,1.24) if kind!="litter" else rng.randf_range(.9,2.3),
				})
	return result


func refresh() -> void:
	for kind: String in batches:
		var visible: Array[Dictionary] = []
		var checked := {}
		for record: Dictionary in candidates[kind]:
			var index := WorldGrid.index(record.cell,data.config.size)
			var known: Variant = checked.get(index)
			if known==null:
				known = ValleyGroundCover.available(data,record.cell)
				checked[index] = known
			if known:
				visible.append(record)
		var batch: MultiMesh = batches[kind]
		batch.instance_count = visible.size()
		for i in visible.size():
			var record := visible[i]
			var cell: Vector2i = record.cell
			var y := data.cell_height(WorldGrid.index(cell,data.config.size))
			var scale: float = record.scale
			var basis := Basis(Vector3.UP,record.yaw).scaled(Vector3(scale,scale,scale))
			batch.set_instance_transform(i,Transform3D(basis,Vector3(cell.x+.5,y+.02,cell.y+.5)))


static func _find_mesh(path: String) -> Mesh:
	if not ResourceLoader.exists(path,"PackedScene"):
		return null
	var scene := load(path) as PackedScene
	if scene==null:
		return null
	var root := scene.instantiate()
	var found := _first_mesh(root)
	root.free()
	return found


static func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var mesh := _first_mesh(child)
		if mesh!=null:
			return mesh
	return null
