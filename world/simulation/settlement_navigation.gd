class_name SettlementNavigation
extends RefCounted

var world: WorldData
var requests := 0
var usec := 0
var cache_hits := 0
var cache_misses := 0
var cache_evictions := 0
var fallback_queries := 0
var cache: Dictionary = {}
var revision := 0
var local_reach: Dictionary = {}
var reach_stale := true
var grid: AStarGrid2D
var anchor: Vector2i


func _init(data: WorldData) -> void:
	world = data


func invalidate() -> void:
	revision += 1
	cache.clear()
	reach_stale = true
	grid = null


func refresh_cells(cells: Array[Vector2i]) -> void:
	revision += 1
	if cells.size()>32:
		cache.clear()
	elif not cache.is_empty():
		var dirty := {}
		for point: Vector2i in cells:
			dirty[point] = true
		for key: Vector4i in cache.keys():
			var path: Array = cache[key]
			for step: Vector2i in path:
				if dirty.has(step):
					cache.erase(key)
					break
	if grid!=null:
		for point in cells:
			if grid.region.has_point(point):
				grid.set_point_solid(point,not WorldGrid.can_traverse(world,point))


func prepare() -> void:
	if grid==null:
		var lower := anchor-Vector2i.ONE*69
		var bounds := Rect2i(lower,Vector2i.ONE*139).intersection(Rect2i(0,0,world.config.size,world.config.size))
		grid = WorldGrid.path_grid(world,bounds)


func survey(origin: Vector2i) -> void:
	if not reach_stale:
		return
	reach_stale = false
	anchor = origin
	local_reach.clear()
	var pending: Array[Vector2i] = [origin]
	local_reach[origin] = true
	var cursor := 0
	while cursor<pending.size():
		var point := pending[cursor]
		cursor += 1
		for delta: Vector2i in WorldGrid.CARDINAL:
			var next := point+delta
			if local_reach.has(next) or absi(next.x-origin.x)>65 or absi(next.y-origin.y)>65:
				continue
			if WorldGrid.can_traverse(world,next):
				local_reach[next] = true
				pending.append(next)


func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var key := Vector4i(from.x,from.y,to.x,to.y)
	if cache.has(key):
		cache_hits += 1
		return cache[key]
	cache_misses += 1
	var start := Time.get_ticks_usec()
	requests += 1
	prepare()
	var path: Array[Vector2i] = []
	if grid.region.has_point(from) and grid.region.has_point(to):
		if not grid.is_point_solid(from) and not grid.is_point_solid(to):
			path = grid.get_id_path(from,to)
	else:
		fallback_queries += 1
		path = WorldGrid.find_path(world,from,to,12)
	usec += Time.get_ticks_usec()-start
	if cache.size()>=512:
		var evict := 0
		for old_key: Vector4i in cache.keys():
			cache.erase(old_key)
			evict += 1
			cache_evictions += 1
			if evict>=128:
				break
	cache[key] = path
	return path


func access(cell: Vector2i, from: Vector2i, extent: Vector2i = Vector2i.ONE, reachable_only: bool = false) -> Vector2i:
	var closest := Vector2i(-1,-1)
	var distance := INF
	for y in range(-1,extent.y+1):
		for x in range(-1,extent.x+1):
			if x>=0 and y>=0 and x<extent.x and y<extent.y:
				continue
			var point := cell+Vector2i(x,y)
			var score := point.distance_squared_to(from)
			if score<distance and (not reachable_only or local_reach.has(point)) and WorldGrid.can_traverse(world,point):
				distance = score
				closest = point
	return closest
