extends Node3D

const OUT_DIR := "res://docs/assets"

var cam: Camera3D


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#637c46")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d8d5c8")
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0,32.0,0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80,80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#637c46")
	plane.material = mat
	ground.mesh = plane
	add_child(ground)

	# Row 1 (z = -4): Current buildings & trees
	_place("res://assets/art_direction/jhupro_aged.glb",Vector3(-10,0,-4))
	_place("res://assets/art_direction/goth_dark.glb",Vector3(-4,0,-4))
	_place("res://assets/art_direction/granary_dark.glb",Vector3(2,0,-4))
	_place("res://assets/art_direction/chhapro_aged.glb",Vector3(8,0,-4))
	_place("res://assets/recovery/tree0.glb",Vector3(13,0,-4))

	# Row 2 (z = 4): Current actors, cattle, crops, and side-by-side stone comparison
	_place("res://assets/generated/worker0.glb",Vector3(-8,0,4))
	_place("res://assets/recovery/cattle.glb",Vector3(-5,0,4))
	_place("res://assets/recovery/seedling.glb",Vector3(-2,0,4))
	_place("res://assets/recovery/millet.glb",Vector3(0,0,4))
	_place("res://assets/art_direction/gold_crop.glb",Vector3(2,0,4))
	_place("res://assets/recovery/stubble.glb",Vector3(4,0,4))
	_place("res://assets/recovery/bank_stone.glb",Vector3(7,0,4))
	_place("res://assets/lab_candidates/boulder_01_norm.glb",Vector3(10,0,4))

	var pivot := Node3D.new()
	pivot.rotation_degrees = Vector3(-35.264,45.0,0.0)
	add_child(pivot)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 20.0
	cam.position = Vector3(0,0,45)
	pivot.add_child(cam)
	cam.current = true

	AudioRouter.ensure_buses()

	if OS.get_cmdline_user_args().has("--capture-art00"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
		pivot.position = Vector3(2,0,4)
		cam.size = 16.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT_DIR+"/comparison-closeup.png")
		pivot.position = Vector3(1,0,0)
		cam.size = 34.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT_DIR+"/comparison-wide.png")
		print("ART00_CAPTURE_OK")
		get_tree().quit()
	elif OS.get_cmdline_user_args().has("--capture-art01ab"):
		var ab_dir := "res://docs/evidence/ART-01AB"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ab_dir))
		_place("res://assets/production/nature/river_stone.glb",Vector3(-4,0,8))
		_place("res://assets/production/nature/medium_rock.glb",Vector3(-1,0,8))
		_place("res://assets/production/nature/woodland_boulder.glb",Vector3(2.5,0,8))
		_place("res://assets/production/nature/timber_debris.glb",Vector3(6,0,8))
		pivot.position = Vector3(1.5,0,7.5)
		cam.size = 11.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ab_dir+"/asset-showcase.png")
		print("ART01AB_SHOWCASE_OK")
		get_tree().quit()


func _place(path: String, pos: Vector3) -> void:
	if not ResourceLoader.exists(path,"PackedScene"):
		return
	var scene := load(path) as PackedScene
	if scene==null:
		return
	var node := scene.instantiate() as Node3D
	node.position = pos
	add_child(node)
