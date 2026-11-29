class_name SettlementWorker
extends RefCounted


static func advance(sim: SettlementSimulation, worker: Dictionary) -> void:
	if worker.job.is_empty():
		return
	var job: Dictionary = sim.state.jobs[worker.job]
	var point := sim.cell(worker)
	var route: Dictionary = sim.paths.get(worker.id,{})
	if route.is_empty():
		if sim.requests_left<=0:
			return
		sim.requests_left -= 1
		var access := sim.access(job.destination,point,job.type=="gather" and job.phase==0)
		if access.x<0:
			sim.cancel(worker,"No accessible interaction cell.")
			return
		var path := sim.navigation.route(point,access)
		if path.is_empty():
			sim.cancel(worker,"Destination unreachable.")
			return
		route = {"cells":path,"next":1}
		sim.paths[worker.id] = route
	var cells: Array[Vector2i] = route.cells
	if int(route.next)<cells.size():
		var waypoint := cells[int(route.next)]
		if not WorldGrid.can_traverse(sim.world,waypoint):
			sim.paths.erase(worker.id)
			return
		worker.activity = "Carrying" if job.phase==1 else "Travelling"
		var destination := Vector2(waypoint)+Vector2.ONE*.5
		var position := Vector2(worker.position).move_toward(destination,float(worker.get("movement_speed",sim.state.config.speed))/sim.clock.frequency)
		worker.position = position
		if position.is_equal_approx(destination):
			route.next += 1
		return
	if job.phase==1:
		worker.activity = "Delivering"
		if job.type=="fertilize_field":
			if SettlementInventory.change(sim.state.inventories[worker.id],"manure",-1):
				sim.record("consume","manure",-1)
				var field: Dictionary = sim.state.fields.get(job.target,{})
				if not field.is_empty():
					SoilSystem.apply_manure(sim.world,sim.state,field.cells)
					field.fertilized = true
					field.fertility = float(SoilSystem.field_averages(sim.world,sim.state,field.cells).fertility)
				sim.finish(worker)
			else:
				sim.cancel(worker,"Manure delivery failed.")
			return
		elif job.type=="irrigate_field":
			if SettlementInventory.change(sim.state.inventories[worker.id],"water",-1):
				sim.record("consume","water",-1)
				var field: Dictionary = sim.state.fields.get(job.target,{})
				if not field.is_empty():
					IrrigationSystem.deliver_irrigation(sim.world,sim.state,field)
				sim.finish(worker)
			else:
				sim.cancel(worker,"Irrigation delivery failed.")
			return
		elif job.type=="water_pasture":
			var amt := SettlementInventory.quantity(sim.state.inventories[worker.id],"water")
			if amt>0 and SettlementInventory.change(sim.state.inventories[worker.id],"water",-amt):
				sim.record("consume","water",-amt)
				var pasture: Dictionary = sim.state.pastures.get(job.target,{})
				if not pasture.is_empty():
					pasture.water_stock = int(pasture.get("water_stock",0))+amt*2
				sim.finish(worker)
			else:
				sim.cancel(worker,"Pasture water delivery failed.")
			return
		if sim.transfer(worker.id,job.target,job.kind,job.amount)>0:
			if job.type=="deliver_seed":
				var field: Dictionary = sim.state.fields.get(job.target,{})
				if not field.is_empty():
					field.seeds_delivered = SettlementInventory.quantity(sim.state.inventories[job.target],job.kind)
			sim.finish(worker)
		else:
			sim.cancel(worker,"Destination storage is full or removed.")
		return
	var activities := {"gather":"Gathering","deliver":"Picking up","haul_goods":"Picking up","build":"Working","produce":"Working",
		"eat":"Eating","drink":"Drinking","rest":"Resting","prepare_field":"Preparing field","sow_field":"Sowing",
		"harvest_field":"Harvesting","deliver_seed":"Picking up seeds","haul_field":"Loading harvest",
		"fertilize_field":"Collecting manure","irrigate_field":"Fetching water","milk_cattle":"Milking",
		"collect_manure":"Collecting manure","water_pasture":"Fetching water"}
	worker.activity = activities.get(job.type,"Working")
	job.progress += 1
	if job.type=="build":
		var site: Dictionary = sim.state.sites[job.target]
		site.labor = maxi(site.labor,job.progress)
	elif job.type=="prepare_field":
		var field: Dictionary = sim.state.fields.get(job.target,{})
		if not field.is_empty():
			field.state = "soil_preparation"
			field.prep_progress = job.progress
	elif job.type=="sow_field":
		var field: Dictionary = sim.state.fields.get(job.target,{})
		if not field.is_empty():
			field.state = "sowing"
			field.sow_progress = job.progress
	elif job.type=="harvest_field":
		var field: Dictionary = sim.state.fields.get(job.target,{})
		if not field.is_empty():
			field.state = "harvesting"
			field.harvest_progress = job.progress
	if job.progress<int(job.duration):
		return
	match String(job.type):
		"gather":
			_gather(sim,worker,job)
		"deliver","haul_goods","deliver_seed","haul_field","fertilize_field","irrigate_field","water_pasture":
			var moved := sim.transfer(job.source,worker.id,job.kind,job.amount)
			_carry(sim,worker,job,moved)
		"prepare_field":
			var field: Dictionary = sim.state.fields.get(job.target,{})
			if not field.is_empty():
				field.state = "awaiting_seeds"
				sim.finish(worker)
			else:
				sim.cancel(worker,"Field was removed.")
		"sow_field":
			var field: Dictionary = sim.state.fields.get(job.target,{})
			var inv: Dictionary = sim.state.inventories.get(job.target,{})
			if not field.is_empty() and SettlementInventory.change(inv,job.kind,-int(job.amount)):
				sim.record("consume",job.kind,-int(job.amount))
				field.state = "germination"
				field.growth_progress = 0.0
				sim.finish(worker)
			else:
				sim.cancel(worker,"Seeds unavailable for sowing.")
		"harvest_field":
			var res := AgricultureManager.complete_harvest(sim,job.target)
			if int(res.get("harvest",0))>0 or int(res.get("seeds",0))>0:
				sim.finish(worker)
			else:
				sim.cancel(worker,"Field was not ready for harvest.")
		"milk_cattle":
			var animal: Dictionary = sim.state.animals.get(job.source,{})
			var amt := mini(int(animal.get("milk_ready",0)),SettlementInventory.room(sim.state.inventories[worker.id],"milk"))
			if not animal.is_empty() and amt>0:
				animal.milk_ready = int(animal.milk_ready)-amt
				SettlementInventory.change(sim.state.inventories[worker.id],"milk",amt)
				sim.record("produce","milk",amt)
				_carry(sim,worker,job,amt)
			else:
				sim.cancel(worker,"No milk ready to collect.")
		"collect_manure":
			var animal: Dictionary = sim.state.animals.get(job.source,{})
			var amt := mini(int(animal.get("manure_ready",0)),SettlementInventory.room(sim.state.inventories[worker.id],"manure"))
			if not animal.is_empty() and amt>0:
				animal.manure_ready = int(animal.manure_ready)-amt
				SettlementInventory.change(sim.state.inventories[worker.id],"manure",amt)
				sim.record("produce","manure",amt)
				_carry(sim,worker,job,amt)
			else:
				sim.cancel(worker,"No manure ready to collect.")
		"build":
			_build(sim,worker,job)
		"produce":
			_produce(sim,worker,job)
		"eat":
			if FoodConsumptionSystem.consume_unit(sim,job.source,job.kind,worker):
				sim.finish(worker)
			else:
				sim.cancel(worker,"Essential supplies ran out.")
		"drink":
			if sim.world.resource_by_id.has(job.source):
				var dep := sim.world.resource_state(job.source)
				if int(dep.get("quantity",0))>0 and sim.world.set_resource_quantity(job.source,int(dep.quantity)-1):
					sim.record("gather","water",1)
					sim.record("consume","water",-1)
					worker.thirst = maxf(0.0,worker.thirst-42.0)
					sim.finish(worker)
				else:
					sim.cancel(worker,"Freshwater source ran low.")
			else:
				var inventory: Dictionary = sim.state.inventories[job.source]
				if SettlementInventory.change(inventory,job.kind,-1):
					sim.record("consume",job.kind,-1)
					worker.thirst = maxf(0.0,worker.thirst-42.0)
					sim.finish(worker)
				else:
					sim.cancel(worker,"Essential supplies ran out.")
		"rest":
			worker.energy = minf(100.0,worker.energy+50.0)
			sim.finish(worker)


static func _gather(sim: SettlementSimulation, worker: Dictionary, job: Dictionary) -> void:
	var deposit := sim.world.resource_state(job.source)
	var inventory: Dictionary = sim.state.inventories[worker.id]
	var amount := mini(job.amount,mini(deposit.get("quantity",0),SettlementInventory.room(inventory,job.kind)))
	if amount>0 and sim.world.set_resource_quantity(job.source,int(deposit.quantity)-amount):
		SettlementInventory.change(inventory,job.kind,amount)
		sim.record("gather",job.kind,amount)
		if deposit.type=="timber" and int(deposit.quantity)==amount:
			sim.deplete_tree(job.source)
	_carry(sim,worker,job,amount)


static func _carry(sim: SettlementSimulation, worker: Dictionary, job: Dictionary, amount: int) -> void:
	if amount<=0:
		sim.cancel(worker,"Resource source has insufficient stock.")
		return
	sim.track_job(job,-1)
	job.amount = amount
	job.phase = 1
	job.destination = job.target
	sim.track_job(job,1)
	sim.paths.erase(worker.id)
	worker.activity = "Carrying"


static func _build(sim: SettlementSimulation, worker: Dictionary, job: Dictionary) -> void:
	var site: Dictionary = sim.state.sites[job.target]
	var entity: Dictionary = sim.world.edits.entities[job.target]
	if not site.materials_paid:
		var cost: Dictionary = AssetRegistry.building(entity.definition).requirements
		if not SettlementJobs.has_materials(sim,job.target,cost):
			sim.cancel(worker,"Site is still waiting for materials.",false)
			return
		for kind: String in cost:
			SettlementInventory.change(sim.state.inventories[job.target],kind,-int(cost[kind]))
			sim.record("construction",kind,-int(cost[kind]))
		site.materials_paid = true
	site.labor = 0
	if sim.construction.advance(job.target):
		sim.finish(worker)
	else:
		sim.cancel(worker,"Site can no longer advance.")


static func _produce(sim: SettlementSimulation, worker: Dictionary, job: Dictionary) -> void:
	var inventory: Dictionary = sim.state.inventories[job.target]
	var recipe: Dictionary = SettlementSimulation.RULES.entries.workshop
	if SettlementInventory.quantity(inventory,recipe.input)>=int(recipe.input_amount) and SettlementInventory.room(inventory,recipe.output)>=int(recipe.output_amount):
		SettlementInventory.change(inventory,recipe.input,-int(recipe.input_amount))
		SettlementInventory.change(inventory,recipe.output,int(recipe.output_amount))
		sim.record("consume",recipe.input,-int(recipe.input_amount))
		sim.record("produce",recipe.output,int(recipe.output_amount))
		sim.finish(worker)
	else:
		sim.cancel(worker,"Workshop is missing inputs or output space.")
