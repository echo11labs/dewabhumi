class_name AnimalNeedsSystem
extends RefCounted


static func update(sim: SettlementSimulation, animal: Dictionary, step_ticks: int) -> void:
	var def := AnimalDefinition.get_def(str(animal.get("species","cattle")))
	if def.is_empty():
		return
	var scale := float(step_ticks)/5.0
	animal.age_ticks = int(animal.get("age_ticks",0))+step_ticks
	if str(animal.life_stage)=="juvenile" and int(animal.age_ticks)>=int(def.get("juvenile_ticks",480)):
		animal.life_stage = "adult"
	animal.hunger = minf(100.0,float(animal.hunger)+float(def.get("hunger_rate",0.42))*scale)
	animal.thirst = minf(100.0,float(animal.thirst)+float(def.get("thirst_rate",0.52))*scale)
	var activity := str(animal.get("activity","idle"))
	var e_delta := -float(def.get("energy_rate",0.34))*scale
	if activity in ["resting","idle"]:
		e_delta = 1.6*scale
	animal.energy = clampf(float(animal.energy)+e_delta,0.0,100.0)
	var sheltered := not str(animal.get("shelter_id","")).is_empty()
	if float(animal.hunger)>=95.0 or float(animal.thirst)>=95.0:
		animal.health = maxf(15.0,float(animal.health)-(0.25 if sheltered else 0.40)*scale)
	else:
		animal.health = minf(100.0,float(animal.health)+0.20*scale)

	var pasture_id := str(animal.get("pasture_id",""))
	var pasture: Dictionary = sim.state.pastures.get(pasture_id,{})
	var shelter_id := str(animal.get("shelter_id",""))

	# State transitions
	if float(animal.thirst)>=55.0:
		if not pasture.is_empty() and int(pasture.get("water_stock",0))>0:
			animal.activity = "drinking"
			pasture.water_stock = maxi(0,int(pasture.water_stock)-1)
			animal.thirst = maxf(0.0,float(animal.thirst)-float(def.get("drink_amount",42.0)))
			return
		elif _near_water(sim,Vector2i(Vector2(animal.position).floor())):
			animal.activity = "drinking"
			animal.thirst = maxf(0.0,float(animal.thirst)-float(def.get("drink_amount",42.0)))
			return
		else:
			animal.activity = "seeking_water"
	elif float(animal.hunger)>=48.0:
		if not pasture.is_empty() and float(pasture.get("grazing_biomass",0.0))>=float(def.get("graze_biomass",1.2)):
			animal.activity = "grazing"
			pasture.grazing_biomass = maxf(0.0,float(pasture.grazing_biomass)-float(def.get("graze_biomass",1.2)))
			animal.hunger = maxf(0.0,float(animal.hunger)-float(def.get("graze_nutrition",34.0)))
			return
		elif pasture.is_empty() and _can_free_graze(sim,Vector2i(Vector2(animal.position).floor())):
			animal.activity = "grazing"
			animal.hunger = maxf(0.0,float(animal.hunger)-float(def.get("graze_nutrition",34.0))*0.65)
			return
		else:
			animal.activity = "seeking_food"
	elif float(animal.energy)<30.0:
		if not shelter_id.is_empty():
			var shelter: Dictionary = sim.world.edits.entities.get(shelter_id,{})
			if not shelter.is_empty():
				var s_pos := Vector2(shelter.origin)+Vector2(2.0,2.0)
				if Vector2(animal.position).distance_to(s_pos)<5.5:
					animal.activity = "resting"
					animal.energy = minf(100.0,float(animal.energy)+float(def.get("rest_recovery",48.0))*0.4)
					return
				animal.activity = "returning_to_shelter"
				animal.target_position = s_pos
		else:
			animal.activity = "resting"
			animal.energy = minf(100.0,float(animal.energy)+float(def.get("rest_recovery",48.0))*0.25)
			return
	else:
		if (int(sim.state.tick)+animal.id.hash())%7==0:
			animal.activity = "walking" if (int(sim.state.tick)+animal.id.hash())%2==0 else "idle"
		elif activity in ["drinking","grazing","resting"]:
			animal.activity = "idle"

	_step_move(sim,animal,pasture,def,scale)


static func _step_move(sim: SettlementSimulation, animal: Dictionary, pasture: Dictionary, def: Dictionary, scale: float) -> void:
	var pos := Vector2(animal.position)
	var target := Vector2(animal.get("target_position",pos))
	# A shelter approach keeps its assigned target instead of wandering, otherwise the herd
	# could never actually reach the Goth it returned to. Movement speed and needs are unchanged.
	var heading_home := str(animal.get("activity",""))=="returning_to_shelter"
	if not heading_home and (pos.distance_to(target)<0.35 or int(animal.get("move_cooldown",0))<=0):
		target = _pick_target(sim,animal,pasture,pos)
		animal.target_position = target
		# Hold a wander target for about 2.5 simulated seconds. Re-picking every few ticks made
		# cattle change facing 20 times per second and overshoot into blocked cells.
		animal.move_cooldown = 45
	else:
		animal.move_cooldown = maxi(0,int(animal.get("move_cooldown",0))-1)
	if pos.distance_to(target)<0.15:
		return
	# Speeds are metres per simulated second; ticks are not seconds. Without this division a cow
	# teleported 1.75 m every tick and regularly ended up inside blocked terrain.
	var speed := float(def.get("move_speed",1.75))*scale/maxf(1.0,float(sim.clock.frequency))
	var next_pos := pos.move_toward(target,speed)
	var next_cell := Vector2i(next_pos.floor())
	# Stepping within the current cell is always allowed, otherwise an animal that ends up in a
	# blocked cell (spawn, save restore, construction under it) freezes permanently.
	var staying := next_cell==Vector2i(pos.floor())
	if staying or _cell_allowed(sim,_leash(pasture,pos),next_cell):
		animal.position = next_pos
		if str(animal.activity)=="recovering":
			animal.activity = "walking"
	else:
		if not pasture.is_empty():
			# Slide along the fence toward the gate instead of stalling against it.
			animal.target_position = _detour(sim,pasture,pos)
		elif heading_home:
			animal.target_position = _pick_target(sim,animal,{},pos)
		else:
			animal.activity = "recovering"
			animal.target_position = pos
		animal.move_cooldown = 0


static func _detour(sim: SettlementSimulation, pasture: Dictionary, pos: Vector2) -> Vector2:
	var gate: Vector2i = pasture.get("access", Vector2i(-1,-1))
	if gate.x<0:
		return pos
	var origin := Vector2i(pos.floor())
	var best := pos
	var best_distance := INF
	for dx in [-1,0,1]:
		for dz in [-1,0,1]:
			if dx==0 and dz==0:
				continue
			var cell := origin+Vector2i(dx,dz)
			if not WorldGrid.can_traverse(sim.world,cell):
				continue
			var distance := Vector2(cell).distance_squared_to(Vector2(gate))
			if distance<best_distance:
				best_distance = distance
				best = Vector2(cell)+Vector2(.5,.5)
	return best


static func _leash(pasture: Dictionary, pos: Vector2) -> Dictionary:
	# The pasture interior rule only applies while the animal is inside the fence. Applying it to an
	# animal that has stepped (or been placed) outside froze every candidate cell within its leash.
	if pasture.is_empty():
		return pasture
	var cells: Array = pasture.get("cells",[])
	if cells.is_empty() or Vector2i(pos.floor()) in cells:
		return pasture
	return {}


static func _pick_target(sim: SettlementSimulation, animal: Dictionary, pasture: Dictionary, pos: Vector2) -> Vector2:
	if not pasture.is_empty():
		var interior: Array = pasture.get("interior",[])
		var cells: Array = pasture.get("cells",[])
		# Only steer toward the pasture interior when the animal is already inside it. Otherwise a cow
		# that has left the fence line walks straight back into it and stalls against the boundary.
		var inside := cells.is_empty() or Vector2i(pos.floor()) in cells
		if not inside:
			# Head for the gate first. Walking straight at the interior stalls against the fence, and
			# a free-roaming fallback let cattle drift away from their assigned pasture entirely.
			var gate: Vector2i = pasture.get("access", Vector2i(-1, -1))
			if gate.x >= 0 and WorldGrid.can_traverse(sim.world, gate):
				return Vector2(gate) + Vector2(0.5, 0.5)
			interior = []
		if not interior.is_empty():
			var idx := absi(int(sim.state.tick)*31+animal.id.hash())%interior.size()
			return Vector2(interior[idx])+Vector2(0.5,0.5)
	var origin := Vector2i(pos.floor())
	for attempt in 6:
		var dx := ((absi(animal.id.hash()+int(sim.state.tick)+attempt*17))%7)-3
		var dz := ((absi(animal.id.hash()+int(sim.state.tick)*3+attempt*29))%7)-3
		var candidate := origin+Vector2i(dx,dz)
		if _cell_allowed(sim,_leash(pasture,pos),candidate):
			return Vector2(candidate)+Vector2(0.5,0.5)
	return pos


static func _cell_allowed(sim: SettlementSimulation, pasture: Dictionary, cell: Vector2i) -> bool:
	if not WorldGrid.can_traverse(sim.world,cell):
		return false
	if not pasture.is_empty():
		var boundary: Array = pasture.get("boundary",[])
		if cell in boundary and cell!=pasture.get("access",Vector2i(-1,-1)):
			return false
		var cells: Array = pasture.get("cells",[])
		if not cells.is_empty() and cell not in cells:
			# Allow staying inside pasture or returning to it if currently outside
			return Vector2(cell).distance_to(Vector2(cells[0]))<24.0
	return true


static func _near_water(sim: SettlementSimulation, cell: Vector2i) -> bool:
	var size := sim.world.config.size
	for dz in range(-3,4):
		for dx in range(-3,4):
			var idx := WorldGrid.index(cell+Vector2i(dx,dz),size)
			if idx>=0 and sim.world.water[idx]>0:
				return true
	return false


static func _can_free_graze(sim: SettlementSimulation, cell: Vector2i) -> bool:
	var idx := WorldGrid.index(cell,sim.world.config.size)
	if idx<0 or sim.world.water[idx]>0:
		return false
	return WorldGrid.can_traverse(sim.world,cell)
