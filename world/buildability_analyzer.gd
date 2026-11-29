class_name BuildabilityAnalyzer
extends RefCounted

enum { BUILDABLE, RESTRICTED, WATER, STEEP, OCCUPIED, RESOURCE }


static func classify(data: WorldData, cell: Vector2i) -> int:
	var i := WorldGrid.index(cell,data.config.size)
	if i<0:
		return RESTRICTED
	if data.edits.occupancy.has(i) or not ConstructionOccupancy.entries(data,cell).is_empty():
		return OCCUPIED
	if data.edits.terrain.is_empty():
		return data.buildability[i]
	var slope := data.effective_slope(i)
	if data.water[i]>0:
		return WATER
	if slope>.23:
		return STEEP
	if data.buildability[i]==RESOURCE:
		return RESOURCE
	return BUILDABLE if slope<=.15 and data.drainage[i]>92 and data.buildability[i]!=RESTRICTED else RESTRICTED


static func build(data: WorldData, distances: PackedFloat32Array) -> void:
	for i in data.water.size():
		if data.water[i]>0:
			data.buildability[i] = WATER
		elif data.slope[i]>.23:
			data.buildability[i] = STEEP
		elif distances[i]<2.5 or data.drainage[i]<92 or data.slope[i]>.15:
			data.buildability[i] = RESTRICTED
		data.traversal[i] = 0 if data.water[i]>0 or data.slope[i]>.68 else clampi(
			16+roundi(data.slope[i]*53.0)+(9 if data.biome[i]==4 else 0),16,254)


static func status(data: WorldData, cell: Vector2i) -> int:
	var index := WorldGrid.index(cell,data.config.size)
	var state := classify(data,cell)
	if index>=0 and state in [BUILDABLE,RESOURCE] and data.blocker_by_cell.has(cell):
		if data.resource_state(data.blocker_by_cell[cell]).available:
			return RESOURCE
		return BUILDABLE
	return state


static func can_place(data: WorldData, origin: Vector2i, footprint: Vector2i, restrictions: Dictionary = {}) -> bool:
	if footprint.x<=0 or footprint.y<=0:
		return false
	var low := INF
	var high := -INF
	var access := 0
	for y in range(-1,footprint.y+1):
		for x in range(-1,footprint.x+1):
			var cell := origin+Vector2i(x,y)
			var index := WorldGrid.index(cell,data.config.size)
			if x<0 or y<0 or x==footprint.x or y==footprint.y:
				if index>=0 and data.traversal[index]>0 and status(data,cell) in [BUILDABLE,RESTRICTED]:
					access += 1
				continue
			if index<0 or status(data,cell)!=BUILDABLE or data.effective_slope(index)>float(restrictions.get("max_slope",.15)):
				return false
			var height := data.cell_height(index)
			low = minf(low,height)
			high = maxf(high,height)
	return high-low<=float(restrictions.get("max_relief",.70)) and (access>0 or not restrictions.get("requires_access",true))


static func select_start(data: WorldData, distances: PackedFloat32Array) -> void:
	var size := data.config.size
	var best := -INF
	var best_fallback := -INF
	var fallback := Vector2i(-1,-1)
	for row in range(60,size-60,29):
		var channel: Vector3 = data.rivers[0].points[row]
		for side in [-1,1]:
			for spacing in [19,31,47,66]:
				var point := Vector2i(roundi(channel.x)+side*spacing,row)
				var open := 0
				var traversable := 0
				var agriculture := 0.0
				var grazing := 0
				var timber := 0
				for dz in range(-18,19,3):
					for dx in range(-18,19,3):
						var i := WorldGrid.index(point+Vector2i(dx,dz),size)
						open += int(data.buildability[i]==BUILDABLE)
						traversable += int(data.traversal[i]>0)
						agriculture += float(data.agriculture[i])/255.0
						grazing += int(data.biome[i] in [0,1] and data.slope[i]<.28)
				for dy in range(-56,57,7):
					for dx in range(-56,57,7):
						var i := WorldGrid.index(point+Vector2i(dx,dy),size)
						if i>=0:
							timber += int(data.biome[i] in [2,3])
				var centre := WorldGrid.index(point,size)
				var plaza_open := true
				for z in range(-3,4):
					for x in range(-3,4):
						plaza_open = plaza_open and data.buildability[centre+z*size+x]==BUILDABLE
				var fresh := 1.0-smoothstep(12.0,74.0,distances[centre])
				var score := 34.0*open/169.0 + 19.0*fresh + 17.0*agriculture/169.0
				score += 9.0*minf(timber/65.0,1.0)+8.0*grazing/169.0 + 13.0*traversable/169.0
				var meets := plaza_open and open>=94 and fresh>.16 and traversable>=130
				var entry := {"cell":point,"score":score,"buildable":open,"freshwater":fresh,"fertility":agriculture/169.0,
					"timber_habitat":timber,"grazing":grazing,"traversable":traversable,"qualified":meets}
				data.candidates.append(entry)
				if meets and score>best:
					best = score
					data.starting_site = point
				if plaza_open and score>best_fallback:
					best_fallback = score
					fallback = point
	if data.starting_site.x<0:
		data.starting_site = fallback

