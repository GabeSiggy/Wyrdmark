extends RefCounted
## FP7. Camera displacement is in metres. The held rig lives at 15% scale.
var phase := 0.0
var weight := 0.0
var lean := 0.0
var turn := 0.0
var last_yaw := 0.0
var fall_speed := 0.0
var landing := 0.0
var land_age := 1.0
var active := false
var breath := 0.0


func reset(p: Player) -> void:
	active = false
	weight = 0
	lean = 0
	turn = 0
	fall_speed = 0
	land_age = 1
	landing = 0
	phase = 0
	if p.first_person and p.camera:
		p.camera.transform = Transform3D.IDENTITY
	if p.eye_weapon:
		p.eye_weapon.position = Vector3.ZERO
		p.eye_weapon.rotation = Vector3.ZERO


func update(p: Player, dt: float) -> void:
	var bob := Settings.data.eye_bob
	var sway := Settings.data.eye_sway
	if not p.eye_weapon.visible or p.flying or Settings.is_menu_open() or (bob == 0 and sway == 0):
		reset(p)
		return
	var yaw := p.camera_yaw + p.look_offset
	if not active:
		last_yaw = yaw
		active = true
	var yaw_rate := angle_difference(last_yaw,yaw)/maxf(dt,0.001)
	last_yaw = yaw
	turn = lerpf(turn,clampf(yaw_rate/3.0,-1,1),1.0-exp(-12.0*dt))
	var grounded := p.is_on_floor()
	var moving := grounded and p.is_moving and p._dash_remaining <= 0 and p._pull_remaining <= 0
	var velocity := p.get_real_velocity() if moving else Vector3.ZERO
	velocity.y = 0
	var speed := minf(velocity.length(),Player.SPEED*1.3)
	var stride := clampf(speed/Player.SPEED,0,1)
	var lateral := clampf(velocity.dot(p.pivot.global_basis.x)/Player.SPEED,-1,1)
	lean = lerpf(lean,lateral,1.0-exp(-10.0*dt))
	weight = move_toward(weight,stride,dt*(6.0 if grounded else 12.0))
	# One full left-right cycle per 4.2 m at normal speed.
	phase = fmod(phase+speed*dt*TAU/4.2,TAU)
	land_age += dt
	if not grounded:
		fall_speed = maxf(fall_speed,-p.velocity.y)
	elif fall_speed > 0:
		landing = smoothstep(2.5,9.0,fall_speed)
		land_age = 0
		fall_speed = 0
	if land_age >= 0.26:
		landing = 0
	var settle := landing*sin(PI*clampf(land_age/0.26,0,1))
	var side := sin(phase)*weight
	var rise := -cos(phase*2.0)*weight
	var offset := Vector3((0.006*side+0.003*lean)*sway,(0.008*rise-0.009*settle)*bob,0)
	p.camera.position = offset.limit_length(0.0095)
	# Roll only around the sightline. Never feed movement back into mouse aim.
	var bank := p.eye_weapon.knight.bank if p.eye_weapon.knight else 0.0
	p.camera.rotation.z = deg_to_rad((0.24*side-0.49*lean+0.15*turn+bank)*sway)
	var quiet := 0.32 if p.combat.casting != null or p.basic.held else 1.0
	var hand_x := (-0.024*side-0.024*lean+0.04*turn)*sway
	var hand_y := (0.017*weight*cos(phase*2.0-0.7)-0.033*settle)*bob
	breath = fmod(breath+dt*1.53,TAU)
	var ease := (1.0-weight)*sway*quiet
	p.eye_weapon.position = Vector3(hand_x+0.006*sin(breath)*ease,hand_y+0.012*cos(breath)*ease,0.005*sin(breath)*ease)*0.15*quiet
	p.eye_weapon.rotation.z = deg_to_rad((1.4*side+1.5*turn)*sway*quiet)
