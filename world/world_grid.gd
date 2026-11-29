class_name WorldGrid
extends RefCounted

const CARDINAL := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]


static func index(cell: Vector2i, size: int) -> int:
	if cell.x<0 or cell.y<0 or cell.x>=size or cell.y>=size:
		return -1
	return cell.y*size+cell.x


static func coordinates(offset: int, size: int) -> Vector2i:
	if offset<0 or offset>=size*size:
		return Vector2i(-1,-1)
	return Vector2i(offset%size,offset/size)


static func cell_at(world_position: Vector3) -> Vector2i:
	return Vector2i(floori(world_position.x),floori(world_position.z))


static func find_path(data: WorldData, from: Vector2i, to: Vector2i, padding: int = 36) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var size := data.config.size
	if index(from,size)<0 or index(to,size)<0:
		return result
	var border := Vector2i.ONE * maxi(0,padding)
	var lower := from.min(to)-border
	var upper := from.max(to)+border+Vector2i.ONE
	var bounds := Rect2i(lower,upper-lower).intersection(Rect2i(0,0,size,size))
	var grid := path_grid(data,bounds)
	if grid.is_point_solid(from) or grid.is_point_solid(to):
		return result
	return grid.get_id_path(from,to)


static func path_grid(data: WorldData, bounds: Rect2i) -> AStarGrid2D:
	var size := data.config.size
	var grid := AStarGrid2D.new()
	grid.region = bounds
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for z in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var point := Vector2i(x,z)
			var cell := index(point,size)
			if not can_traverse(data,point):
				grid.set_point_solid(point)
			else:
				grid.set_point_weight_scale(point,1.0 if ConstructionOccupancy.has_kind(data,point,"road") else maxf(1.33,float(data.traversal[cell])/12.0))
	return grid


static func can_traverse(data: WorldData, point: Vector2i) -> bool:
	var offset := index(point,data.config.size)
	if offset<0 or data.edits.occupancy.has(offset) or not ConstructionOccupancy.allows_traversal(data,point):
		return false
	if ConstructionOccupancy.has_kind(data,point,"bridge"):
		return true
	if data.water[offset]>0 or data.effective_slope(offset)>.68:
		return false
	return not PlacementValidator.blocked_resource(data,point)

