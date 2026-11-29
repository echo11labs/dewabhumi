class_name SettingsManager
extends RefCounted

const PATH := "user://settings.cfg"

static func defaults() -> Dictionary:
	return {
		"display": {"fullscreen":false,"vsync":true,"fps_limit":0,"ui_scale":1.0},
		"graphics": {"shadows":true,"vegetation_distance":160.0,"render_scale":1.0},
		"controls": {"camera_sensitivity":1.0,"edge_scroll":false},
		"audio": {"master":0.8,"ui":0.8,"environment":0.7,"effects":0.8},
	}


static func load_settings() -> Dictionary:
	var data := defaults()
	var cfg := ConfigFile.new()
	if cfg.load(PATH)!=OK:
		return data
	for section: String in data:
		for key: String in data[section]:
			data[section][key] = cfg.get_value(section,key,data[section][key])
	return data


static func save_settings(data: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	for section: String in data:
		for key: String in data[section]:
			cfg.set_value(section,key,data[section][key])
	return cfg.save(PATH)==OK


static func apply(data: Dictionary) -> void:
	var disp: Dictionary = data.get("display",{})
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(disp.get("fullscreen",false)) else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(disp.get("vsync",true)) else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(disp.get("fps_limit",0))
	var ui_scale := clampf(float(disp.get("ui_scale",1.0)),0.85,1.5)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.content_scale_factor = ui_scale
	AudioRouter.apply_volumes(data.get("audio",{}))
