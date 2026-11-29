extends SceneTree

const OUTPUT := "res://.local/boundary-review/"
const OLD_MODELS := [
	"res://assets/production/valley/sal.glb",
	"res://assets/production/valley/peepal.glb",
	"res://assets/production/valley/khair.glb",
	"res://assets/recovery/tree3.glb",
	"res://assets/recovery/tree4.glb",
	"res://assets/recovery/tree5.glb",
	"res://assets/recovery/tree6.glb",
	"res://assets/recovery/tree7.glb",
]

var failures := 0


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	root.size = Vector2i(1600,900)
	var demo = (load("res://scenes/world/world_demo.tscn") as PackedScene).instantiate()
	root.add_child(demo)
	var deadline := Time.get_ticks_msec() + 45000
	while not demo.ready_to_view and Time.get_ticks_msec()<deadline:
		await process_frame
	if not demo.ready_to_view:
		printerr("World did not finish loading.")
		quit(1)
		return
	demo.world_view.size = Vector2i(1600,900)
	demo._fit_view()
	demo.toolbar.hide()
	demo.preview_panel.hide()
	demo._focus_start()
	await _save("trees-after")
	demo.target = demo._camera_ground(Vector2i(290,37))
	for zoom: int in range(demo.WORLD_ZOOM.size()):
		demo.zoom_index = zoom
		demo._update_camera()
		await _save("edge-%d-after" % zoom)
	var haze: Node3D = demo.map_root.get_node("MapBoundaryHaze")
	haze.hide()
	for index in OLD_MODELS.size():
		if not demo.population.replace_vegetation_visual("tree%d" % index, OLD_MODELS[index]):
			failures += 1
	await _save("edge-before")
	demo._focus_start()
	await _save("trees-before")
	quit(int(failures>0))


func _save(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(OUTPUT+name+".png")
	failures += int(result!=OK)
	print(name," ",error_string(result))
