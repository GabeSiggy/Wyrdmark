extends Node
## Four staged witness positions. Check both the patrol and district Foley.
var city
var knight: Player
var lens: Camera3D
var warden
var shot := 0
var clock := 0.
var live := false
var heard := {}
var first := -1.
var revealed := -1.
var failures := 0
var bell_motion := 0.
var cloth_motion := 0.
const STARTS := [Vector3(-47.45,-13.94,-2),Vector3(-112,-13.94,51),Vector3(-70,-13.94,-75),Vector3(64,-13.94,-84)]
const DURATIONS := [10.4,5.2,5.8,5.4]


func _ready() -> void:
	process_priority = 650
	await get_tree().create_timer(.5).timeout
	city = get_tree().current_scene
	knight = Net.local_player()
	lens = get_viewport().get_camera_3d()
	warden = city.watchman
	Game.debug_god_mode = true
	check(knight.first_person,"first-person camera")
	check(city.weather.drips.size()==50 and city.weather.hems.size()==66 and city.weather.chimes.size()==6,"district emitters")
	for sample in city.weather.bank.clips.values():
		check(sample.get_length()>.4 and sample.data.size()>0,"nonempty mono clip")
	place()
	await get_tree().create_timer(.3).timeout
	city.weather.sounded.connect(cue)
	live = true


func place() -> void:
	knight.global_position = STARTS[shot]
	knight.velocity = Vector3.ZERO
	knight.camera_yaw = [PI,PI,0.,-PI*.5][shot]
	knight.camera_pitch = 0.
	if shot==0:
		warden.angle = 127.
		warden.global_position = warden.waypoint()
		warden.spawn_position = warden.global_position
		city.weather.last = warden.global_position
		city.weather.travel = 0.


func check(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ",label)
	if not condition: failures+=1


func cue(kind: StringName, point: Vector3) -> void:
	if not live:return
	print("CUE ",shot," ",clock," ",kind," ",point.distance_to(lens.global_position))
	heard[kind]=true
	if shot==0 and first<0. and kind==&"tread":first=clock


func visible_warden() -> bool:
	var from := lens.global_position
	for y in [.4,2.,3.95]:
		for x in [-.75,0.,.75]:
			var point: Vector3 = warden.global_position + Vector3(x,y,0)
			if lens.is_position_in_frustum(point) and lens.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,point,EnemyBase.LAYER_WORLD)).is_empty():
				return true
	return false


func steer(target: Vector3) -> void:
	var offset := (target-knight.global_position).slide(Vector3.UP)
	if offset.length()<.26:return
	var v := offset.normalized().rotated(Vector3.UP,-knight.camera_yaw)
	if absf(v.x)>.01:Input.action_press("move_right" if v.x>0. else "move_left",absf(v.x))
	if absf(v.z)>.01:Input.action_press("move_back" if v.z>0. else "move_forward",absf(v.z))


func _process(dt: float) -> void:
	if not live:return
	clock+=dt
	for key in ["move_left","move_right","move_forward","move_back"]:Input.action_release(key)
	var yaw: float = [PI,PI,0.,-PI*.5][shot]
	var pitch := 0.
	match shot:
		0:
			if revealed<0. and visible_warden():
				revealed=clock
				print("REVEAL ",clock," ",knight.global_position)
			if clock<3.7: yaw+=.47*sin(clock*1.15)
			elif clock<4.5:steer(Vector3(-49.68,-14,-2))
			elif clock<6.1:steer(Vector3(-49.68,-14,6.8))
			else:
				steer(Vector3(-42,-14,7.8))
				var diff: Vector3 = warden.global_position-knight.global_position
				yaw=atan2(-diff.x,-diff.z)
				pitch=.085
		1:
			if clock<1.15:steer(Vector3(-112.92,-14,54))
			yaw-=1.17+.26*sin(clock*1.2)
			pitch=.16*sin(clock*1.28)-.06
		2:
			if clock<1.65:steer(Vector3(-70,-14,-82))
			pitch=.45+.19*sin(clock*1.36)
			bell_motion=maxf(bell_motion,absf(city.weather.chimes[0].rotation.x))
		3:
			if clock<1.2:steer(Vector3(67.5,-14,-84))
			pitch=.32+.15*sin(clock*1.25)
			yaw+=.32*sin(clock*1.09)
			cloth_motion=maxf(cloth_motion,absf(city.weather.hems[-1].rotation.x))
	knight.camera_yaw=lerp_angle(knight.camera_yaw,yaw,minf(1.,dt*6.))
	knight.camera_pitch=lerpf(knight.camera_pitch,pitch,minf(1.,dt*5.))
	if clock<DURATIONS[shot]:return
	shot+=1
	clock=0.
	if shot<STARTS.size():
		place()
		return
	live=false
	check(first>=0. and revealed-first>2.,"advance warning %s seconds"%(revealed-first))
	check(bell_motion>.1 and cloth_motion>.12,"hinges move")
	for key in [&"tread",&"drop",&"bell",&"cloth"]:check(heard.has(key),str(key))
	get_tree().quit(0 if failures==0 else 1)
