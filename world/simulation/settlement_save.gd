class_name SettlementSave
extends RefCounted


static func valid(value: Variant, world: WorldData) -> bool:
	if not value is Dictionary:
		return false
	if value.is_empty():
		return true
	if value.get("version") not in [1,2] or value.get("speed") not in SettlementClock.SPEEDS:
		return false
	for field in ["people","jobs","households","inventories","sites","config","ledger","initial","employment","priority","gather","completed","failures","regrowth"]:
		if not value.get(field) is Dictionary:
			return false
	if not value.get("tick") is int or not value.get("next_job") is int or not value.get("camp") is Vector2i:
		return false
	if not value.config.get("frequency") is int or int(value.config.frequency)<=0:
		return false
	if not value.inventories.has(SettlementSimulation.CAMP):
		return false
	for inventory: Dictionary in value.inventories.values():
		if not inventory.get("stock") is Dictionary or not inventory.get("capacity") is int or not inventory.get("allowed") is Array:
			return false
		for quantity: Variant in inventory.stock.values():
			if not quantity is int or quantity<=0:
				return false
		if SettlementInventory.total(inventory)>int(inventory.capacity):
			return false
	for id: String in value.people:
		var person: Dictionary = value.people[id]
		if person.get("id")!=id or not person.get("position") is Vector2 or not value.inventories.has(id):
			return false
		if WorldGrid.index(Vector2i(person.position),world.config.size)<0 or not value.households.has(person.get("household")):
			return false
		if not person.job.is_empty() and value.jobs.get(person.job,{}).get("worker")!=id:
			return false
	var outgoing := {}
	for id: String in value.jobs:
		var job: Dictionary = value.jobs[id]
		if job.get("id")!=id or value.people.get(job.get("worker"),{}).get("job")!=id:
			return false
		if not value.inventories.has(job.get("target")) or not (value.inventories.has(job.get("source")) or world.resource_by_id.has(job.get("source")) or value.get("animals",{}).has(job.get("source"))):
			return false
		if not job.get("amount") is int or job.amount<0 or job.get("phase") not in [0,1]:
			return false
		if job.get("type") not in ["gather","haul","deliver","haul_goods","build","produce","rest","drink","eat","prepare_field","deliver_seed","sow_field","harvest_field","haul_field","fertilize_field","irrigate_field","milk_cattle","collect_manure","water_pasture"]:
			return false
		if job.amount>0 and job.phase==0 and job.type not in ["produce","sow_field","milk_cattle","collect_manure"]:
			var reservation := str(job.source)+"#"+str(job.kind)
			var available := int(world.resource_state(job.source).get("quantity",0)) if world.resource_by_id.has(job.source) else SettlementInventory.quantity(value.inventories[job.source],job.kind)
			outgoing[reservation] = int(outgoing.get(reservation,0))+job.amount
			if outgoing[reservation]>available:
				return false
		if job.phase==1 and SettlementInventory.quantity(value.inventories[job.worker],job.kind)<job.amount:
			return false
	for id: String in value.regrowth:
		if world.resource_by_id.get(id,{}).get("type")!="timber" or not value.regrowth[id] is int:
			return false
	return true
