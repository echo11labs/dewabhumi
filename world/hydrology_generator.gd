class_name HydrologyGenerator
extends RefCounted

# A north-to-south trunk receives a west-to-east tributary at one shared elevation.
# Each sample follows the preceding one by one metre along its principal axis.
const JOIN_ROW := 201
const SURFACE_GRADIENT := .025


static func build(data: WorldData) -> Dictionary:
	var config := data.config
	var size := config.size
	var meander := config.seeded_noise(57,.0065)
	var bank := config.seeded_noise(59,.023)
	var bends := config.random_stream(61)
	var first_bend := bends.randf_range(0.0,TAU)
	var second_bend := bends.randf_range(0.0,TAU)
	var primary := PackedVector3Array()
	var widths := PackedFloat32Array()
	for z in size:
		var x := 259.0 + 25.0*sin(z*.014+first_bend) + 20.0*sin(z*.007+second_bend)
		x += meander.get_noise_1d(z)*13.0
		if z>0:
			x = clampf(x,primary[-1].x-.78,primary[-1].x+.78)
		primary.append(Vector3(x,15.8-z*SURFACE_GRADIENT,z))
		widths.append(clampf(2.1+config.water_coverage*8.3+bank.get_noise_1d(z)*2.5,2.0,12.0))
	var join := primary[JOIN_ROW]
	var end_x := roundi(join.x)
	var tributary := PackedVector3Array()
	var branch_width := PackedFloat32Array()
	for x in end_x+1:
		var t := float(x)/end_x
		var row := lerpf(139.0,join.z,t) + sin(t*PI)*28.0*meander.get_noise_1d(x+650)
		if x>0:
			row = clampf(row,tributary[-1].z-.78,tributary[-1].z+.78)
		tributary.append(Vector3(x,join.y+(end_x-x)*.018,row))
		branch_width.append(clampf(widths[JOIN_ROW]*(.42+.09*bank.get_noise_1d(x+537)),1.15,5.0))
	tributary[end_x] = join
	data.rivers = [
		{"id":"main","points":primary,"widths":widths},
		{"id":"west","points":tributary,"widths":branch_width,"joins":"main","join_sample":JOIN_ROW}
	]
	var distances := PackedFloat32Array()
	var surfaces := PackedFloat32Array()
	distances.resize(size*size)
	surfaces.resize(size*size)
	for z in size:
		var trunk := primary[z]
		for x in size:
			var cell := z*size+x
			var distance := absf(float(x)-trunk.x)-widths[z]
			var surface := trunk.y
			if x<=end_x:
				var distance_to_branch := absf(float(z)-tributary[x].z)-branch_width[x]
				if distance_to_branch<distance:
					distance = distance_to_branch
					surface = lerpf(trunk.y,tributary[x].y,1.0-smoothstep(2.0,32.0,distance_to_branch))
			distances[cell] = distance
			surfaces[cell] = surface
			data.water[cell] = int(distance <= 0.0)
	var shortest := INF
	var fallback := Vector2i(-1,-1)
	for z in range(44,size-44,25):
		if abs(z-JOIN_ROW)<19:
			continue
		var bank_cell := Vector2i(roundi(primary[z].x+widths[z]+1.8),z)
		data.access.append(bank_cell)
		var bend := absf(primary[z+4].x-primary[z-4].x)
		var crossing := Vector2i(roundi(primary[z].x),z)
		if widths[z]<7.0 and bend<3.5:
			data.crossings.append(crossing)
		if widths[z]+bend*.25<shortest:
			shortest = widths[z]+bend*.25
			fallback = crossing
	if data.crossings.is_empty():
		data.crossings.append(fallback)
	return {"distances":distances,"surfaces":surfaces}


static func surface_at(data: WorldData, cell: Vector2i) -> float:
	var surface := -INF
	for channel in data.rivers:
		var samples: PackedVector3Array = channel.points
		var axis := cell.y if channel.id=="main" else cell.x
		if axis<0 or axis>=samples.size():
			continue
		var point := samples[axis]
		var across := absf(float(cell.x)-point.x) if channel.id=="main" else absf(float(cell.y)-point.z)
		if across<=channel.widths[axis]+1.0:
			surface = maxf(point.y,surface)
	return surface
