class_name P03Fixtures
extends RefCounted


static func find_site(data: WorldData, definition: String, nearby: Vector2i, rotation: int = 0,
		radius: int = 37) -> Vector2i:
	for distance in range(0,radius+1,2):
		for z in range(-distance,distance+1,2):
			for x in range(-distance,distance+1,2):
				if maxi(absi(x),absi(z))!=distance:
					continue
				var cell := nearby+Vector2i(x,z)
				if PlacementValidator.building(data,definition,cell,rotation).ok:
					return cell
	return Vector2i(-1,-1)


static func plan_near(manager: ConstructionManager, kind: String, near: Vector2i) -> Dictionary:
	var data := manager.data
	for z in range(-18,19,2):
		for x in range(-18,19,2):
			var corner := near+Vector2i(x,z)
			var points: Array[Vector2i] = []
			match kind:
				"field","enclosure": points.assign([corner,corner+Vector2i(8,0),corner+Vector2i(8,6),corner+Vector2i(0,7)])
				"road": points.assign([corner,corner+Vector2i(7,0),corner+Vector2i(12,4)])
				"fence": points.assign([corner,corner+Vector2i(8,0),corner+Vector2i(8,4)])
			var valid := InfrastructurePlans.validate(data,kind,points)
			if valid.ok:
				return manager.plan(kind,points)
	return PlacementValidator.fail("No fixture plot found.")


static func bridge_near(data: WorldData) -> Array[Vector2i]:
	var order := data.crossings.duplicate()
	order.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
		return a.distance_squared_to(data.starting_site)<b.distance_squared_to(data.starting_site))
	for crossing: Vector2i in order:
		for delta in range(-6,7):
			var row := crossing.y+delta
			var point: Vector3 = data.rivers[0].points[row]
			var plan := InfrastructurePlans.bridge_at(data,Vector2i(roundi(point.x),row))
			if plan.size()==2:
				return plan
	return []
