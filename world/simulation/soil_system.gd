class_name SoilSystem
extends RefCounted


static func base_fertility(world: WorldData, cell: Vector2i) -> float:
	var idx := WorldGrid.index(cell,world.config.size)
	if idx<0:
		return 0.0
	return float(world.fertility[idx])/255.0


static func base_moisture(world: WorldData, cell: Vector2i) -> float:
	var idx := WorldGrid.index(cell,world.config.size)
	if idx<0:
		return 0.0
	return float(world.moisture[idx])/255.0


static func base_drainage(world: WorldData, cell: Vector2i) -> float:
	var idx := WorldGrid.index(cell,world.config.size)
	if idx<0:
		return 0.0
	return float(world.drainage[idx])/255.0


static func fertility_at(world: WorldData, state: Dictionary, cell: Vector2i) -> float:
	var idx := WorldGrid.index(cell,world.config.size)
	if idx<0:
		return 0.0
	var mods: Dictionary = state.get("soil_mods",{})
	var delta: Vector2 = mods.get(idx,Vector2.ZERO)
	return clampf(float(world.fertility[idx])/255.0+delta.x,0.05,1.0)


static func moisture_at(world: WorldData, state: Dictionary, cell: Vector2i) -> float:
	var idx := WorldGrid.index(cell,world.config.size)
	if idx<0:
		return 0.0
	var mods: Dictionary = state.get("soil_mods",{})
	var delta: Vector2 = mods.get(idx,Vector2.ZERO)
	return clampf(float(world.moisture[idx])/255.0+delta.y,0.05,1.0)


static func field_averages(world: WorldData, state: Dictionary, cells: Array) -> Dictionary:
	if cells.is_empty():
		return {"fertility":0.0,"moisture":0.0,"drainage":0.0}
	var f_sum := 0.0
	var m_sum := 0.0
	var d_sum := 0.0
	for cell: Vector2i in cells:
		f_sum += fertility_at(world,state,cell)
		m_sum += moisture_at(world,state,cell)
		d_sum += base_drainage(world,cell)
	var count := float(cells.size())
	return {"fertility":f_sum/count,"moisture":m_sum/count,"drainage":d_sum/count}


static func adjust_cells(world: WorldData, state: Dictionary, cells: Array, fertility_delta: float, moisture_delta: float) -> void:
	if not state.has("soil_mods"):
		state["soil_mods"] = {}
	var mods: Dictionary = state.soil_mods
	for cell: Vector2i in cells:
		var idx := WorldGrid.index(cell,world.config.size)
		if idx<0:
			continue
		var base_f := float(world.fertility[idx])/255.0
		var base_m := float(world.moisture[idx])/255.0
		var cur: Vector2 = mods.get(idx,Vector2.ZERO)
		var next_f := clampf(base_f+cur.x+fertility_delta,0.05,1.0)-base_f
		var next_m := clampf(base_m+cur.y+moisture_delta,0.05,1.0)-base_m
		if absf(next_f)<0.001 and absf(next_m)<0.001:
			mods.erase(idx)
		else:
			mods[idx] = Vector2(next_f,next_m)


static func apply_manure(world: WorldData, state: Dictionary, cells: Array, bonus: float = 0.18) -> void:
	adjust_cells(world,state,cells,bonus,0.0)


static func consume_nutrients(world: WorldData, state: Dictionary, cells: Array, cost: float) -> void:
	adjust_cells(world,state,cells,-absf(cost),0.0)


static func fallow_recover(world: WorldData, state: Dictionary, cells: Array, rate: float = 0.012) -> void:
	if not state.has("soil_mods"):
		return
	var mods: Dictionary = state.soil_mods
	for cell: Vector2i in cells:
		var idx := WorldGrid.index(cell,world.config.size)
		if idx<0 or not mods.has(idx):
			continue
		var cur: Vector2 = mods[idx]
		if cur.x<0.0:
			cur.x = minf(0.0,cur.x+rate)
			if absf(cur.x)<0.001 and absf(cur.y)<0.001:
				mods.erase(idx)
			else:
				mods[idx] = cur


static func has_freshwater_near(world: WorldData, cells: Array, radius: int = 10) -> bool:
	var size := world.config.size
	for i in range(0,cells.size(),maxi(1,cells.size()/6)):
		var origin: Vector2i = cells[i]
		for dz in range(-radius,radius+1,2):
			for dx in range(-radius,radius+1,2):
				var idx := WorldGrid.index(origin+Vector2i(dx,dz),size)
				if idx>=0 and world.water[idx]>0:
					return true
	return false
