class_name AudioRouter
extends RefCounted

const BUSES := ["UI","Environment","Effects"]


static func ensure_buses() -> void:
	for b: String in BUSES:
		if AudioServer.get_bus_index(b)<0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx,b)
	# The ambience recordings are quiet field loops; lift the shared environment bus so
	# they stay audible at the default volume settings instead of sitting near silence.
	var environment := AudioServer.get_bus_index("Environment")
	if environment>=0 and AudioServer.get_bus_effect_count(environment)==0:
		var amplify := AudioEffectAmplify.new()
		amplify.volume_db = 6.0
		AudioServer.add_bus_effect(environment,amplify)


static func apply_volumes(volumes: Dictionary) -> void:
	ensure_buses()
	_set_bus("Master",float(volumes.get("master",0.8)))
	_set_bus("UI",float(volumes.get("ui",0.8)))
	_set_bus("Environment",float(volumes.get("environment",0.7)))
	_set_bus("Effects",float(volumes.get("effects",0.8)))


static func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx<0:
		return
	var clamped := clampf(linear,0.0,1.0)
	AudioServer.set_bus_mute(idx,clamped<=0.001)
	if clamped>0.001:
		AudioServer.set_bus_volume_db(idx,linear_to_db(clamped))
