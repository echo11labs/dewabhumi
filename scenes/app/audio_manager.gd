class_name AudioManager
extends Node

const POOL_SIZE := 12
const UI_POOL_SIZE := 4
const MAX_DISTANCE := 46.0

const AMBIENCE := {
	"river": "res://assets/production/audio/river_field_loop.wav",
	"wind": "res://assets/audio/ambience/wind_loop.ogg",
	"birds": "res://assets/audio/ambience/birds_loop.ogg",
	"rain": "res://assets/audio/ambience/rain_loop.ogg",
	"insects": "res://assets/audio/ambience/insects_loop.ogg",
}

const SFX := {
	"footstep_dirt": "res://assets/audio/sfx/footstep_dirt.ogg",
	"footstep_grass": "res://assets/audio/sfx/footstep_grass.ogg",
	"chop": "res://assets/audio/sfx/timber_chop.ogg",
	"wood_handle": "res://assets/audio/sfx/wood_handle.ogg",
	"build": "res://assets/audio/sfx/build_impact.ogg",
	"harvest": "res://assets/audio/sfx/harvest_rustle.ogg",
	"water": "res://assets/audio/sfx/water_collect.ogg",
	"cattle_call": "res://assets/production/audio/cattle_field_call.wav",
	"cattle_step": "res://assets/audio/sfx/cattle_step.ogg",
}

const UI_SFX := {
	"click": "res://assets/audio/ui/ui_click.ogg",
	"place": "res://assets/audio/ui/ui_place.ogg",
	"invalid": "res://assets/audio/ui/ui_invalid.ogg",
	"complete": "res://assets/audio/ui/ui_complete.ogg",
	"notify": "res://assets/audio/ui/ui_notify.ogg",
}

var streams: Dictionary = {}
var ambience_players: Dictionary = {}
var pool_3d: Array[AudioStreamPlayer3D] = []
var pool_ui: Array[AudioStreamPlayer] = []
var cooldowns: Dictionary = {}
var pool_cursor := 0
var ui_cursor := 0
var activity_timer := 0.0
var listener: AudioListener3D
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 14791
	AudioRouter.ensure_buses()
	_preload_all()
	_build_pools()
	if DisplayServer.get_name()!="headless":
		get_viewport().audio_listener_enable_3d = true
		listener = AudioListener3D.new()
		add_child(listener)
		listener.make_current()


func _preload_all() -> void:
	for group: Dictionary in [AMBIENCE,SFX,UI_SFX]:
		for key: String in group:
			var path: String = group[key]
			if ResourceLoader.exists(path):
				var s := load(path) as AudioStream
				if s is AudioStreamOggVorbis and group==AMBIENCE:
					(s as AudioStreamOggVorbis).loop = true
				if s is AudioStreamWAV and group==AMBIENCE:
					var wav := s as AudioStreamWAV
					wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
					wav.loop_end = roundi(wav.get_length()*wav.mix_rate)
				streams[key] = s


func _build_pools() -> void:
	for key: String in AMBIENCE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Environment"
		p.stream = streams.get(key)
		p.volume_db = 0.0 if key in ["wind","river"] else -4.0
		add_child(p)
		ambience_players[key] = p
		if p.stream!=null and DisplayServer.get_name()!="headless":
			p.play()
	for i in POOL_SIZE:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = &"Effects"
		p3.max_distance = MAX_DISTANCE
		p3.unit_size = 14.0
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p3)
		pool_3d.append(p3)
	for i in UI_POOL_SIZE:
		var pu := AudioStreamPlayer.new()
		pu.bus = &"UI"
		add_child(pu)
		pool_ui.append(pu)


func play_ui(event_id: String) -> void:
	var s: AudioStream = streams.get(event_id)
	if s==null:
		return
	var now := Time.get_ticks_msec()
	if now-int(cooldowns.get("ui:"+event_id,0))<80:
		return
	cooldowns["ui:"+event_id] = now
	var p := pool_ui[ui_cursor%UI_POOL_SIZE]
	ui_cursor += 1
	p.stream = s
	p.pitch_scale = rng.randf_range(0.96,1.04)
	p.play()


func play_3d(event_id: String, world_pos: Vector3, camera_target: Vector3, cooldown_ms: int = 320) -> bool:
	var s: AudioStream = streams.get(event_id)
	if s==null or world_pos.distance_squared_to(camera_target)>MAX_DISTANCE*MAX_DISTANCE:
		return false
	var now := Time.get_ticks_msec()
	if now-int(cooldowns.get("3d:"+event_id,0))<cooldown_ms:
		return false
	cooldowns["3d:"+event_id] = now
	var p := pool_3d[pool_cursor%POOL_SIZE]
	pool_cursor += 1
	p.global_position = world_pos
	p.stream = s
	p.pitch_scale = rng.randf_range(0.90,1.10)
	p.volume_db = -6.0
	p.play()
	return true


func update_simulation_audio(delta: float, sim: SettlementSimulation, camera_target: Vector3) -> void:
	if sim==null:
		return
	if is_instance_valid(listener):
		listener.global_position = camera_target
	var season := str(sim.state.calendar.get("season","spring"))
	if ambience_players.has("rain"):
		var rain_p: AudioStreamPlayer = ambience_players["rain"]
		rain_p.volume_db = -12.0 if season=="monsoon" else -42.0
	if ambience_players.has("insects"):
		var ins_p: AudioStreamPlayer = ambience_players["insects"]
		ins_p.volume_db = -16.0 if season in ["spring","monsoon","autumn"] else -42.0
	# Pause & 4x-safe real-time sampling: never scales event density by sim speed
	if sim.clock.speed==0:
		return
	activity_timer -= delta
	if activity_timer>0.0:
		return
	activity_timer = 0.45
	for w: Dictionary in sim.state.people.values():
		var pos := Vector3(float(w.position.x),0.5,float(w.position.y))
		var act := str(w.activity)
		if act=="Gathering":
			var job: Dictionary = sim.state.jobs.get(w.job,{})
			var k := str(job.get("kind",""))
			if k=="timber":
				play_3d("chop",pos,camera_target,750)
			elif k=="water":
				play_3d("water",pos,camera_target,900)
		elif act=="Working":
			play_3d("build",pos,camera_target,850)
		elif act in ["Harvesting","Sowing","Preparing field"]:
			play_3d("harvest",pos,camera_target,850)
		elif act in ["Travelling","Carrying"]:
			play_3d("footstep_grass",pos,camera_target,420)
	for a: Dictionary in sim.state.animals.values():
		var apos := Vector3(float(a.position.x),0.5,float(a.position.y))
		if str(a.activity)=="walking":
			play_3d("cattle_step",apos,camera_target,1100)
		elif rng.randf()<0.08:
			play_3d("cattle_call",apos,camera_target,3200)


func active_voices() -> int:
	var count := 0
	for p in pool_3d:
		if p.playing:
			count += 1
	for p in pool_ui:
		if p.playing:
			count += 1
	for p: AudioStreamPlayer in ambience_players.values():
		if p.playing:
			count += 1
	return count
