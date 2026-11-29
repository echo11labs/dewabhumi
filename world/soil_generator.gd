class_name SoilGenerator
extends RefCounted


static func build(data: WorldData, distances: PackedFloat32Array) -> void:
	var size := data.config.size
	var noise := data.config.seeded_noise(81,.014)
	for z in size:
		for x in size:
			var i := z*size+x
			var damp := .49 * exp(-maxf(distances[i],0.0)/26.0)
			var grain := noise.get_noise_2d(x,z)
			var incline := data.slope[i]
			var moisture := clampf(.20+damp+grain*.25-incline*.19,0.0,1.0)
			var fertility := clampf(data.config.fertility*.63+damp*.45+grain*.29-incline*.52,0.0,1.0)
			var drain := clampf(.80-moisture*.61+incline*.32,0.0,1.0)
			data.moisture[i] = roundi(moisture*255.0)
			data.fertility[i] = roundi(fertility*255.0)
			data.drainage[i] = roundi(drain*255.0)
			data.soil[i] = 3 if incline>.45 else 2 if moisture>.61 else 1 if moisture>.33 else 0
			data.agriculture[i] = 0 if data.water[i]>0 else roundi(255.0*fertility*smoothstep(.41,.02,incline)*smoothstep(1.0,.59,moisture))
