class_name IrrigationSystem
extends RefCounted


static func update_field(world: WorldData, state: Dictionary, field: Dictionary, calendar: Dictionary) -> void:
	var cells: Array = field.get("cells",[])
	if cells.is_empty():
		return
	var rainfall := SeasonalCalendar.rainfall_modifier(calendar)
	var evap := SeasonalCalendar.evaporation_rate(calendar)
	var drainage := float(field.get("drainage",0.5))
	var near_water := bool(field.get("near_water",false))
	var irrigated := bool(field.get("irrigated",false))
	var timer := int(field.get("irrigation_timer",0))
	if timer>0:
		timer = maxi(0,timer-5)
		field.irrigation_timer = timer
	var moisture_delta := (rainfall-1.0)*0.008 - evap*(0.6+drainage*0.5)
	if near_water:
		moisture_delta += 0.005
	if irrigated and timer>0:
		moisture_delta += 0.018
	var avg := SoilSystem.field_averages(world,state,cells)
	var target_moisture := clampf(float(avg.moisture)+moisture_delta,0.08,0.96)
	var actual_delta := target_moisture-float(avg.moisture)
	if absf(actual_delta)>0.0005:
		SoilSystem.adjust_cells(world,state,cells,0.0,actual_delta)
		avg = SoilSystem.field_averages(world,state,cells)
	field.moisture = float(avg.moisture)
	field.fertility = float(avg.fertility)


static func deliver_irrigation(world: WorldData, state: Dictionary, field: Dictionary, duration_ticks: int = 180) -> void:
	field.irrigated = true
	field.irrigation_timer = maxi(int(field.get("irrigation_timer",0)),duration_ticks)
	var cells: Array = field.get("cells",[])
	if not cells.is_empty():
		SoilSystem.adjust_cells(world,state,cells,0.0,0.12)
		var avg := SoilSystem.field_averages(world,state,cells)
		field.moisture = float(avg.moisture)
