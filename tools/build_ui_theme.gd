extends SceneTree

## Regenerates res://resources/ui/dewabhumi_theme.tres from scenes/ui/dewabhumi_theme.gd.
## Run: godot --headless --path . --script res://tools/build_ui_theme.gd
## The generated resource is the single source of styling at runtime; the script
## remains the editable source for palette constants and future type variations.


func _initialize() -> void:
	var out_dir := "res://resources/ui"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var theme: Theme = DewabhumiTheme.build()
	var path := out_dir + "/dewabhumi_theme.tres"
	var err := ResourceSaver.save(theme, path)
	if err != OK:
		push_error("THEME_SAVE_FAILED %d" % err)
		quit(1)
		return
	print("THEME_SAVED %s default_font_size=%d variations=8" % [path, theme.default_font_size])
	quit(0)
