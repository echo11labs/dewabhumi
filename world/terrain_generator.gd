class_name TerrainGenerator
extends RefCounted


static func build(data: WorldData, drainage_map: Dictionary) -> void:
	var config := data.config
	var size := config.size
	var broad := config.seeded_noise(11,.0064)
	var hills := config.seeded_noise(13,.018)
	var fine := config.seeded_noise(17,.052)
	var distances: PackedFloat32Array = drainage_map.distances
	var surfaces: PackedFloat32Array = drainage_map.surfaces
	for z in size:
		for x in size:
			var cell := z*size+x
			var distance := distances[cell]
			var continental := minf(float(x),float(size-1-x))
			var ridge := smoothstep(84.0,8.0,continental)
			var relief := 5.8 + broad.get_noise_2d(x,z)*6.6 + hills.get_noise_2d(x,z)*(1.3+config.roughness*3.8)
			relief += ridge*(4.0+config.roughness*8.0) + fine.get_noise_2d(x,z)*.47*config.roughness
			var floodplain := smoothstep(1.0,56.0,maxf(distance,0.0))
			var ground := surfaces[cell]+lerpf(.46,relief,floodplain)
			if distance<2.0:
				var bed := surfaces[cell]-.56-minf(maxf(-distance,0.0)*.18,1.22)
				ground = lerpf(bed,ground,smoothstep(-.20,1.9,distance))
			data.height[cell] = clampf(ground,0.0,31.0)
	for z in size:
		for x in size:
			var x0 := maxi(0,x-1)
			var x1 := mini(size-1,x+1)
			var z0 := maxi(0,z-1)
			var z1 := mini(size-1,z+1)
			var dx := (data.height[z*size+x1]-data.height[z*size+x0])/float(x1-x0)
			var dz := (data.height[z1*size+x]-data.height[z0*size+x])/float(z1-z0)
			data.slope[z*size+x] = Vector2(dx,dz).length()
