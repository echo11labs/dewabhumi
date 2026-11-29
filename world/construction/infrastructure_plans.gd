class_name InfrastructurePlans
extends RefCounted

const LINE_TYPES := ["road","fence","bridge"]
const AREA_TYPES := ["field","enclosure"]


static func validate(data: WorldData, kind: String, points: Array[Vector2i], width: int = 1,
		ignore: String = "") -> Dictionary:
	if points.size()>96 or points.is_empty():
		return PlacementValidator.fail("Add between one and 96 points.")
	for point in points:
		if WorldGrid.index(point,data.config.size)<0:
			return PlacementValidator.fail("A control point lies outside the valley.")
	if kind=="gate":
		if points.size()!=1 or not ConstructionOccupancy.has_kind(data,points[0],"fence") or ConstructionOccupancy.has_kind(data,points[0],"gate",ignore):
			return PlacementValidator.fail("Choose an existing fence segment without a gate.")
		return {"ok":true,"reason":"Ready to place gate.","cells":points}
	if kind=="bridge":
		return _bridge(data,points,ignore)
	if kind in AREA_TYPES:
		return _area(data,kind,points,ignore)
	if kind not in LINE_TYPES or points.size()<2 or width not in [1,3]:
		return PlacementValidator.fail("Add at least two points and choose a supported width.")
	var route := raster_line(points)
	if route.size()<2:
		return PlacementValidator.fail("The route must cover at least two cells.")
	var unique := {}
	var cells: Array[Vector2i] = []
	for point in route:
		var radius := width/2 if kind=="road" else 0
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var cell: Vector2i = point+Vector2i(x,z)
				if unique.has(cell):
					continue
				var reason := _land_error(data,cell,kind,ignore,.31 if kind=="road" else .40)
				if not reason.is_empty():
					return PlacementValidator.fail(reason)
				cells.append(cell)
				unique[cell] = true
	return {"ok":true,"reason":"Ready to build route.","cells":cells,"route":route}


static func raster_line(points: Array[Vector2i]) -> Array[Vector2i]:
	var route: Array[Vector2i] = [points[0]]
	for i in range(1,points.size()):
		var start := points[i-1]
		var end := points[i]
		var count := maxi(absi(end.x-start.x),absi(end.y-start.y))
		for step in range(1,count+1):
			var next := Vector2i(Vector2(start).lerp(Vector2(end),float(step)/count).round())
			var previous := route[-1]
			if previous.x!=next.x and previous.y!=next.y:
				route.append(Vector2i(next.x,previous.y))
			if route[-1]!=next:
				route.append(next)
	return route


static func _land_error(data: WorldData, cell: Vector2i, kind: String, ignore: String, limit: float) -> String:
	var index := WorldGrid.index(cell,data.config.size)
	if index<0:
		return "Part of the plan lies outside the valley."
	if data.water[index]>0:
		return "Use a validated bridge to cross water."
	if data.effective_slope(index)>limit:
		return "The route or plot contains steep terrain."
	if data.edits.occupancy.has(index) or PlacementValidator.blocked_resource(data,cell):
		return "A building or protected resource occupies the area."
	for id in ConstructionOccupancy.entries(data,cell):
		if id==ignore:
			continue
		var other: String = data.edits.infrastructure[id].kind
		if kind=="road" and other in ["road","gate","bridge"]:
			continue
		if kind=="road" and other=="fence" and ConstructionOccupancy.has_kind(data,cell,"gate"):
			continue
		return "The plan conflicts with existing "+other+"."
	return ""


static func _bridge(data: WorldData, points: Array[Vector2i], ignore: String) -> Dictionary:
	if points.size()!=2 or (points[0].x!=points[1].x and points[0].y!=points[1].y):
		return PlacementValidator.fail("Choose two aligned bank cells.")
	var cells := raster_line(points)
	if cells.size()<4 or cells.size()>23:
		return PlacementValidator.fail("A timber bridge needs a span of 3–22 metres.")
	var heads := [cells[0],cells[-1]]
	var bank_heights: Array[float] = []
	for end in heads:
		var i := WorldGrid.index(end,data.config.size)
		var reason := _land_error(data,end,"road",ignore,.42)
		if not reason.is_empty():
			return PlacementValidator.fail("Bridge approach: "+reason)
		bank_heights.append(data.cell_height(i))
		var direction: Vector2i = end-cells[1] if end==cells[0] else end-cells[-2]
		if not WorldGrid.can_traverse(data,end+direction):
			return PlacementValidator.fail("A bridge approach has no dry traversable exit.")
	if absf(bank_heights[0]-bank_heights[1])>1.1:
		return PlacementValidator.fail("The bridge banks differ too much in elevation.")
	var water_height := -INF
	var crossed_water := false
	var crossed_far_bank := false
	for j in range(1,cells.size()-1):
		var cell := cells[j]
		var i := WorldGrid.index(cell,data.config.size)
		for id in ConstructionOccupancy.entries(data,cell):
			if id!=ignore and (data.water[i]>0 or data.edits.infrastructure[id].kind!="road"):
				return PlacementValidator.fail("Existing infrastructure conflicts with the deck.")
		if data.water[i]==0:
			crossed_far_bank = crossed_far_bank or crossed_water
			if data.edits.occupancy.has(i) or PlacementValidator.blocked_resource(data,cell):
				return PlacementValidator.fail("An approach crosses a building or resource.")
			continue
		if crossed_far_bank:
			return PlacementValidator.fail("A bridge must span one continuous channel.")
		crossed_water = true
		water_height = maxf(water_height,HydrologyGenerator.surface_at(data,cell))
	if water_height==-INF or water_height+.34>maxf(bank_heights[0],bank_heights[1])+.78:
		return PlacementValidator.fail("The deck cannot clear the recorded water level.")
	return {"ok":true,"reason":"Ready to build crossing.","cells":cells,"deck":maxf(water_height+.36,maxf(bank_heights[0],bank_heights[1])+.17)}


static func _area(data: WorldData, kind: String, points: Array[Vector2i], ignore: String) -> Dictionary:
	if points.size()<3:
		return PlacementValidator.fail("Add at least three polygon corners.")
	var polygon := PackedVector2Array()
	var minimum := points[0]
	var maximum := minimum
	for point in points:
		if Vector2(point) in polygon:
			return PlacementValidator.fail("Each polygon corner must be distinct.")
		polygon.append(Vector2(point))
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	var dimensions := maximum-minimum
	if dimensions.x*dimensions.y>12000:
		return PlacementValidator.fail("The plot exceeds the current area limit.")
	for i in polygon.size():
		for j in range(i+2,polygon.size()):
			if i==0 and j==polygon.size()-1:
				continue
			if Geometry2D.segment_intersects_segment(polygon[i],polygon[(i+1)%polygon.size()],
					polygon[j],polygon[(j+1)%polygon.size()])!=null:
				return PlacementValidator.fail("Polygon edges intersect.")
	var cells: Array[Vector2i] = []
	var fertility := 0.0
	var moisture := 0.0
	for z in range(minimum.y,maximum.y):
		for x in range(minimum.x,maximum.x):
			if not Geometry2D.is_point_in_polygon(Vector2(x+.5,z+.5),polygon):
				continue
			var cell := Vector2i(x,z)
			var reason := _land_error(data,cell,kind,ignore,.23 if kind=="field" else .36)
			if not reason.is_empty():
				return PlacementValidator.fail(reason)
			var i := WorldGrid.index(cell,data.config.size)
			if kind=="field" and data.agriculture[i]<31:
				return PlacementValidator.fail("Some cells are unsuitable for agriculture.")
			fertility += data.fertility[i]
			moisture += data.moisture[i]
			cells.append(cell)
	if cells.size()<4:
		return PlacementValidator.fail("The polygon needs at least four usable cells.")
	var result := {"ok":true,"reason":"Ready to designate plot.","cells":cells,
		"fertility":fertility/(255.0*cells.size()),"moisture":moisture/(255.0*cells.size())}
	if kind=="enclosure":
		var loop := points.duplicate()
		loop.append(points[0])
		var boundary := raster_line(loop)
		var access := Vector2i(-1,-1)
		var inside := {}
		for cell in cells:
			inside[cell] = true
		for cell in boundary:
			var reason := _land_error(data,cell,kind,ignore,.36)
			if not reason.is_empty():
				return PlacementValidator.fail(reason)
			if not inside.has(cell):
				inside[cell] = true
				cells.append(cell)
		var fence := {}
		for cell in boundary:
			fence[cell] = true
		for cell in boundary:
			var inward := false
			var outward := false
			for direction in WorldGrid.CARDINAL:
				var adjacent: Vector2i = cell+direction
				if fence.has(adjacent):
					continue
				if inside.has(adjacent):
					inward = true
				elif WorldGrid.can_traverse(data,adjacent):
					outward = true
			if inward and outward:
				access = cell
				break
		if access.x<0:
			return PlacementValidator.fail("The enclosure needs an accessible gate cell.")
		result.boundary = boundary
		result.access = access
		result.capacity = maxi(1,int(cells.size()/18.0))
	return result


static func bridge_at(data: WorldData, cell: Vector2i) -> Array[Vector2i]:
	for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
		var heads: Array[Vector2i] = []
		for sign in [-1,1]:
			for step in range(1,23):
				var bank: Vector2i = cell+direction*sign*step
				var index := WorldGrid.index(bank,data.config.size)
				if index<0:
					break
				if data.water[index]==0:
					heads.append(bank)
					break
		if heads.size()==2:
			for extra in range(0,9):
				for left in range(0,mini(extra,4)+1):
					var right := extra-left
					if right>4:
						continue
					var expanded: Array[Vector2i] = [heads[0]-direction*left,heads[1]+direction*right]
					if validate(data,"bridge",expanded).ok:
						return expanded
	return []

