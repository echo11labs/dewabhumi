class_name BiomeGenerator
extends RefCounted

const TABLE := preload("res://resources/world/biomes.tres")


static func definition(id: int) -> Dictionary:
	return TABLE.entries[id]


static func count() -> int:
	return TABLE.entries.size()


static func build(data: WorldData, distances: PackedFloat32Array) -> void:
	var size := data.config.size
	var woodland := data.config.seeded_noise(105,.013)
	var habitat := data.config.seeded_noise(107,.033)
	for z in size:
		for x in size:
			var cell := z*size+x
			var moisture := float(data.moisture[cell])/255.0
			var elevation_proxy := (data.height[cell]-15.0)*.013
			var coverage := woodland.get_noise_2d(x,z)+habitat.get_noise_2d(x,z)*.20-elevation_proxy
			var forest := data.config.forest_coverage>.0 and coverage > lerpf(.53,-.33,data.config.forest_coverage)
			if data.water[cell]>0 or (distances[cell]<5.5 and moisture>.60):
				data.biome[cell] = 4
			elif data.slope[cell]>.47:
				data.biome[cell] = 6
			elif forest and distances[cell]<25.0 and moisture>.43:
				data.biome[cell] = 3
			elif forest:
				data.biome[cell] = 2
			elif habitat.get_noise_2d(x,z)<-.52 and moisture<.36:
				data.biome[cell] = 5
			else:
				data.biome[cell] = 1 if moisture<.24 else 0

