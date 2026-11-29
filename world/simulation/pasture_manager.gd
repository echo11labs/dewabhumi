class_name PastureManager
extends RefCounted


static func sync(sim: SettlementSimulation) -> void:
	var pastures: Dictionary = sim.state.pastures
	for id: String in sim.world.edits.infrastructure:
		var record: Dictionary = sim.world.edits.infrastructure[id]
		if record.get("kind")!="enclosure":
			continue
		if not pastures.has(id):
			var boundary_set := {}
			for cell: Vector2i in record.get("boundary",[]):
				boundary_set[cell] = true
			var interior: Array = []
			for cell: Vector2i in record.get("cells",[]):
				if not boundary_set.has(cell):
					interior.append(cell)
			if interior.is_empty():
				interior = record.get("cells",[]).duplicate()
			var area := interior.size()
			var max_bio := float(maxi(20,area*3))
			var water_ok := SoilSystem.has_freshwater_near(sim.world,record.get("cells",[]),12)
			pastures[id] = {
				"id": id,
				"area": area,
				"cells": record.get("cells",[]).duplicate(),
				"interior": interior,
				"boundary": record.get("boundary",[]).duplicate(),
				"access": record.get("access",Vector2i(-1,-1)),
				"grazing_biomass": max_bio*0.85,
				"max_biomass": max_bio,
				"regeneration_rate": maxf(0.18,float(area)*0.025),
				"assigned_herd": "herd-001",
				"occupancy": 0,
				"recommended_capacity": maxi(2,int(record.get("capacity",maxi(2,area/16)))),
				"water_accessible": water_ok,
				"overgrazed": false,
				"water_stock": 12 if water_ok else 0,
			}
		if not sim.state.inventories.has(id):
			sim.state.inventories[id] = SettlementInventory.make(80)
	for id: String in pastures.keys():
		if not sim.world.edits.infrastructure.has(id):
			pastures.erase(id)
			for animal: Dictionary in sim.state.animals.values():
				if animal.get("pasture_id")==id:
					animal.pasture_id = ""


static func tick(sim: SettlementSimulation) -> void:
	var season_mod := 1.25 if str(sim.state.calendar.get("season","spring"))=="monsoon" else (0.55 if str(sim.state.calendar.get("season","spring"))=="winter" else 1.0)
	for id: String in sim.state.pastures:
		var pasture: Dictionary = sim.state.pastures[id]
		var occ := 0
		for animal: Dictionary in sim.state.animals.values():
			if animal.get("pasture_id")==id:
				occ += 1
		pasture.occupancy = occ
		var max_bio := float(pasture.get("max_biomass",40.0))
		var bio := float(pasture.get("grazing_biomass",0.0))
		var regen := float(pasture.get("regeneration_rate",0.2))*season_mod
		pasture.grazing_biomass = minf(max_bio,bio+regen)
		pasture.overgrazed = occ>int(pasture.get("recommended_capacity",2)) or pasture.grazing_biomass<max_bio*0.18
		if bool(pasture.get("water_accessible",false)):
			pasture.water_stock = maxi(int(pasture.get("water_stock",0)),10)
