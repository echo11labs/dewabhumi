class_name VegetationGenerator
extends RefCounted


static func build(data: WorldData, bank_distance: PackedFloat32Array) -> void:
	var rng := data.config.random_stream(201)
	var groves := data.config.seeded_noise(203,.037)
	var obstructed: Dictionary = {}
	for resource in data.resources:
		if resource.blocking:
			obstructed[resource.cell] = true
	for z in range(3,data.config.size-3,5):
		for x in range(3,data.config.size-3,5):
			var cell := Vector2i(x+rng.randi_range(-1,1),z+rng.randi_range(-1,1))
			var offset := WorldGrid.index(cell,data.config.size)
			var near_home := cell.distance_squared_to(data.starting_site)<22*22
			var local_lane := absi(cell.y-data.starting_site.y)<=2 and absi(cell.x-data.starting_site.x)<=36
			var shore_access := false
			if bank_distance[offset]<5.5:
				for point in data.access:
					if point.distance_squared_to(cell)<16:
						shore_access = true
						break
			var habitat: int = data.biome[offset]
			var density := groves.get_noise_2d(cell.x,cell.y)
			var draw := rng.randf()
			if data.water[offset]>0 or data.slope[offset]>.47 or near_home or local_lane or shore_access or obstructed.has(cell):
				continue
			var definition := ""
			var resource_id := ""
			if habitat in [2,3] and bank_distance[offset]>1.4 and draw<.56+density*.38:
				definition = "tree%d" % rng.randi_range(0,7)
				resource_id = ResourceGenerator.add(data,"timber",cell,AssetRegistry.vegetation_yield(definition),true)
			elif bank_distance[offset]<3.5 and data.moisture[offset]>120 and draw<.55:
				definition = "reeds"
			elif habitat in [2,3] and draw<.83:
				definition = "bush%d" % rng.randi_range(0,3)
			elif draw<.07:
				definition = "tuft"
			if definition.is_empty():
				continue
			data.vegetation.append({"id":"plant:%d:%d:%d" % [data.config.seed,cell.x,cell.y],
				"cell":cell,"definition":definition,"resource":resource_id,
				"scale":rng.randf_range(.72,1.13),"yaw":rng.randf_range(0.0,TAU)})

