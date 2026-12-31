extends Node3D
## Local presentation only, including on guests. No authority or AI state.
const Voices := preload("voices.gd")
const HEARING := 48.
var bank: Voices
var warden: Enemy
var last := Vector3.ZERO
var travel := 0.
var left := false
var time := 0.
var chimes: Array[Node3D] = []
var hems: Array[Node3D] = []
var drips: Array[MeshInstance3D] = []
var next_bell := 0.
var next_rustle := 0.
var next_drop := 0.
var droplet := BoxMesh.new()
signal sounded(kind: StringName, at: Vector3)


func _init() -> void:
	droplet.size = Vector3(.027,.135,.027)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("94dce9")
	droplet.material = water


func start(actor: Enemy) -> void:
	warden = actor
	last = actor.global_position
	bank = Voices.new()


func gutter(at: Vector3) -> void:
	var drop := MeshInstance3D.new()
	drop.mesh = droplet
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.position = at
	drop.set_meta(&"source",at)
	add_child(drop)
	drips.append(drop)


func _play(kind: StringName, point: Vector3, reach: float, db: float, pitch: float) -> void:
	if not Sfx.tuning().sound_enabled: return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = bank.clips[kind]
	voice.max_distance = reach
	voice.unit_size = 18. if kind==&"tread" else 6.
	voice.max_db = db
	voice.volume_db = db
	voice.pitch_scale = pitch
	add_child(voice)
	voice.global_position = point
	voice.finished.connect(voice.queue_free)
	voice.play()
	sounded.emit(kind,point)


func _process(delta: float) -> void:
	if not is_instance_valid(warden) or not bank: return
	time += delta
	var eye := get_viewport().get_camera_3d()
	var here := warden.global_position
	var stride := (here-last).slide(Vector3.UP).length()
	last = here
	if not eye: return
	var ear := eye.global_position
	if warden.is_visible_in_tree() and not warden.is_dead and stride<3. and ear.distance_to(here)<HEARING:
		travel += stride
		if travel>=2.1:
			travel = fmod(travel,2.1)
			left = not left
			_play(&"tread",here+Vector3.UP*.55,HEARING,-3.,.933 if left else 1.025)
	else:
		travel = 0.
	for i in chimes.size():
		var bell := chimes[i]
		if ear.distance_squared_to(bell.global_position)>45.*45.: continue
		var old := bell.rotation.x
		var angle := .24*sin(time*2.35+i*1.29)
		bell.rotation.x = angle
		if old<0. and angle>=0. and time>next_bell and ear.distance_to(bell.global_position)<17.:
			_play(&"bell",bell.global_position,24.,-13.,.78+i*.065)
			next_bell = time+3.1
	for i in hems.size():
		var hem := hems[i]
		if ear.distance_squared_to(hem.global_position)>40.*40.: continue
		var gust := sin(time*2.8+i*.43)
		hem.rotation.x = .32*gust+.13*sin(time*5.1+i*.8)
		hem.get_child(0).rotation.x = .39*sin(time*3.1+i*.43-.85)
		if time>next_rustle and gust>.85 and ear.distance_to(hem.global_position)<10.:
			_play(&"cloth",hem.global_position,13.,-10.,1.+.1*gust)
			next_rustle = time+1.45
	for i in drips.size():
		var drop := drips[i]
		var source: Vector3 = drop.get_meta(&"source")
		if ear.distance_squared_to(source)>24.*24.:
			drop.visible = false
			continue
		var period := 1.12+.094*(i%7)
		var t := fposmod(time+i*.417,period)
		var fall := sqrt((source.y+14.)/4.905)
		drop.visible = t<fall
		drop.position = source-Vector3.UP*(4.905*minf(t,fall)**2)
		if t>=fall and t-delta<fall and time>next_drop and ear.distance_to(drop.position)<11.:
			_play(&"drop",drop.position,13.,-11.,.8+.09*(i%6))
			next_drop = time+.21
