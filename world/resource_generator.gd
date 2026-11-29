class_name ResourceGenerator
extends RefCounted


static func add(data: WorldData, kind: String, cell: Vector2i, quantity: int, blocking: bool) -> String:
	var id := "%s:%d:%d:%d" % [kind,data.config.seed,cell.x,cell.y]
	data.resources.append({"id":id,"type":kind,"cell":cell,"quantity":quantity,"capacity":quantity,
		"available":quantity>0,"blocking":blocking})
	if blocking:
		var i := WorldGrid.index(cell,data.config.size)
		if data.buildability[i]==BuildabilityAnalyzer.BUILDABLE:
			data.buildability[i] = BuildabilityAnalyzer.RESOURCE
	return id


static func build(data: WorldData) -> void:
	var rng := data.config.random_stream(151)
	for access in data.access:
		add(data,"water",access,100,false)
	for z in range(8,data.config.size-8,8):
		for x in range(8,data.config.size-8,8):
			var cell := Vector2i(x+rng.randi_range(-3,3),z+rng.randi_range(-3,3))
			var index := WorldGrid.index(cell,data.config.size)
			if data.water[index]>0 or data.traversal[index]==0 or cell.distance_squared_to(data.starting_site)<289:
				continue
			var draw := rng.randf()
			if (data.biome[index]==6 or (data.slope[index]>.26 and data.height[index]>15.0)) and draw<.46:
				add(data,"stone",cell,rng.randi_range(40,130),true)
			elif (data.soil[index]==2 or (data.moisture[index]>126 and data.slope[index]<.18)) and draw<.24:
				add(data,"clay",cell,rng.randi_range(26,75),true)
			elif data.biome[index] in [2,3] and draw<.17:
				add(data,"forage",cell,rng.randi_range(7,23),false)
			elif data.biome[index] in [0,1] and data.slope[index]<.14 and draw<.13:
				add(data,"grazing",cell,rng.randi_range(12,36),false)
