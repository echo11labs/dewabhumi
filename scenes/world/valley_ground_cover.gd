class_name ValleyGroundCover
extends Node3D

const STEP := 2
const VARIANTS := 3

var data: WorldData
var candidates: Dictionary = {}
var grouped: Dictionary = {}
var batches: Dictionary = {}


func install(source: WorldData) -> void:
	data = source
	candidates = scatter(source)
	for kind: String in candidates:
		for variant in VARIANTS:
			var records: Array[Dictionary] = []
			for record: Dictionary in candidates[kind]:
				if int(record.tint)%VARIANTS==variant:
					records.append(record)
			if records.is_empty():
				continue
			var batch := MultiMeshInstance3D.new()
			batch.name = kind.capitalize()+"Cover"+str(variant)
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.extra_cull_margin = 6.0
			var buffer := MultiMesh.new()
			buffer.transform_format = MultiMesh.TRANSFORM_3D
			buffer.mesh = preload("res://scenes/world/valley_plant_mesh.gd").build(kind,"growing",variant)
			batch.multimesh = buffer
			add_child(batch)
			var key := kind+"/"+str(variant)
			batches[key] = buffer
			grouped[key] = records
	refresh()


# Deterministic from the world seed. Decoration only: nothing here writes simulation state.
static func scatter(source: WorldData) -> Dictionary:
	var result := {"grass":[],"fern":[],"reed":[]}
	var rng := source.config.random_stream(619)
	var patches := source.config.seeded_noise(1273,.052)
	var size := source.config.size
	for z in range(3,size-4,STEP):
		for x in range(3,size-4,STEP):
			var cell := Vector2i(x+rng.randi_range(0,STEP-1),z+rng.randi_range(0,STEP-1))
			var index := WorldGrid.index(cell,size)
			if index<0 or source.water[index]>0 or source.slope[index]>.34 or source.blocker_by_cell.has(cell):
				continue
			var patch := patches.get_noise_2d(cell.x,cell.y)
			var bank := 0
			for direction: Vector2i in WorldGrid.CARDINAL:
				bank += int(source.water[WorldGrid.index(cell+direction,size)]>0)
				bank += int(source.water[WorldGrid.index(cell+direction*3,size)]>0)
			var kind := ""
			if bank>0 and patch>-.42 and rng.randf()<.58:
				kind = "reed"
			elif source.biome[index] in [2,3] and patch>.02 and rng.randf()<.44:
				kind = "fern"
			elif patch>-.22 and source.fertility[index]>52 and rng.randf()<.66:
				kind = "grass"
			elif bank>0 and rng.randf()<.45:
				kind = "grass"
			if not kind.is_empty():
				result[kind].append({
					"cell":cell,
					"yaw":rng.randf_range(0,TAU),
					"scale":rng.randf_range(.62,1.45),
					"tint":rng.randi_range(0,VARIANTS-1),
				})
	_riverbank(result,source)
	return result


# Reed clumps follow the authored river polylines so the bank reads as a continuous edge.
static func _riverbank(result: Dictionary, source: WorldData) -> void:
	var rng := source.config.random_stream(733)
	var size := source.config.size
	for river: Dictionary in source.rivers:
		var points: PackedVector3Array = river.points
		var widths: PackedFloat32Array = river.widths
		if points.size()<3 or widths.is_empty():
			continue
		for i in range(1,points.size()-1,2):
			var tangent := points[i+1]-points[i-1]
			var normal := Vector2(-tangent.z,tangent.x)
			if normal.length()<.001:
				continue
			normal = normal.normalized()
			var width: float = widths[mini(i,widths.size()-1)]
			for side in [-1.0,1.0]:
				for lane in 2:
					if rng.randf()>.68:
						continue
					var reach := width + .7 + lane*1.5 + rng.randf_range(0.0,.6)
					var cell := Vector2i(roundi(points[i].x+normal.x*reach*side),roundi(points[i].z+normal.y*reach*side))
					var index := WorldGrid.index(cell,size)
					if index<0 or source.water[index]>0 or source.slope[index]>.36:
						continue
					result.reed.append({
						"cell":cell,
						"yaw":rng.randf_range(0,TAU),
						"scale":rng.randf_range(.78,1.3),
						"tint":rng.randi_range(0,VARIANTS-1),
					})


func refresh() -> void:
	for key: String in batches:
		var visible: Array[Dictionary] = []
		var blocked := {}
		for record: Dictionary in grouped[key]:
			var cell: Vector2i = record.cell
			var index := WorldGrid.index(cell,data.config.size)
			var known: Variant = blocked.get(index)
			if known == null:
				known = available(data,cell)
				blocked[index] = known
			if known:
				visible.append(record)
		var kind := key.get_slice("/",0)
		var batch: MultiMesh = batches[key]
		batch.instance_count = visible.size()
		for i in visible.size():
			var record := visible[i]
			var cell: Vector2i = record.cell
			var y := data.cell_height(WorldGrid.index(cell,data.config.size))
			var scale: float = record.scale
			var basis := Basis(Vector3.UP,record.yaw).scaled(Vector3(scale,scale*(1.22 if kind=="reed" else .92),scale))
			batch.set_instance_transform(i,Transform3D(basis,Vector3(cell.x+.5,y,cell.y+.5)))


static func available(data: WorldData, cell: Vector2i) -> bool:
	var index := WorldGrid.index(cell,data.config.size)
	return index>=0 and data.water[index]==0 and not data.edits.occupancy.has(index) and ConstructionOccupancy.entries(data,cell).is_empty()
