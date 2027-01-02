extends Enemy
## Solo Ring Street trial only. Specials use Enemy's threat, line of sight,
## cast interruption and stagger rules. The original Harpooner is unchanged.
const ROT := Color("a4e44a")
const BRASS := Color("ffc362")
const HOOK := Color("84edff")
var waves := 0
var prop := Node3D.new()
var warning := Label3D.new()


func _ready() -> void:
	super._ready()
	add_child(prop)
	add_child(warning)
	warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warning.font_size = 40
	warning.outline_size = 10
	warning.pixel_size = 0.006
	warning.position.y = body_height + 0.75
	warning.hide()
	match data.special:
		&"rotbelly":
			prop.position = Vector3(0,1.04,-0.16)
			var belly := SphereMesh.new()
			belly.radius = 0.63
			belly.height = 1.23
			Fx._part(prop, belly, Vector3.ZERO, Vector3.ZERO, Fx._material(Color("627932"),false))
			for j in 13:
				var bubble := SphereMesh.new()
				bubble.radius = 0.074 + (j%3)*0.025
				bubble.height = bubble.radius*2
				var axis := Vector3(sin(j*2.4), (j%5-2)*0.45, -0.85).normalized()
				Fx._part(prop, bubble, axis*0.6, Vector3.ZERO, Fx._material(ROT*0.55))
		&"bellringer":
			prop.position = Vector3(-0.48,2.34,0.15)
			var bronze := Fx._material(Color("bf812e"),false)
			bronze.metallic = 0.45
			Fx._part(prop, Fx._cone(0.04,0.04,1.6),Vector3(0,-0.54,0.23),Vector3.ZERO,bronze)
			Fx._part(prop, Fx._cone(0.13,0.32,0.48),Vector3.ZERO,Vector3.ZERO,bronze)
			Fx._part(prop, Fx._cone(0.32,0.39,0.08),Vector3(0,-0.25,0),Vector3.ZERO,Fx._material(BRASS*0.7))
			Fx._part(prop, Fx._cone(0.08,0.075,0.18),Vector3(0,-0.32,0),Vector3.ZERO,bronze)
	_initial_delay()


func _initial_delay() -> void:
	_special_timer = 0.55 if data.special == &"harpoon" else 1.25


func reset_enemy() -> void:
	super.reset_enemy()
	_initial_delay()
	prop.scale = Vector3.ONE
	warning.hide()


func _process(delta: float) -> void:
	super._process(delta)
	warning.visible = is_casting() and not is_dead
	if is_dead:
		prop.hide()
		return
	prop.show()
	var windup := 1.0 - cast_remaining / cast_total if is_casting() else 0.0
	if data.special == &"rotbelly":
		prop.scale = Vector3.ONE * (1.0 + 0.65*windup)
	elif data.special == &"bellringer":
		prop.rotation.z = sin(windup*TAU*3)*0.36


func _tell(message: String, tint: Color, sound: String) -> void:
	warning.text = message
	warning.modulate = tint
	Sfx.play(self,sound,center())
	Game.log_text(display_name + "  •  " + message)
	print("SPECIAL ",data.id," ",message)


func _special_body(p: Node3D) -> void:
	var seconds := _slowed(data.special_cast_time)
	match data.special:
		&"harpoon":
			super._special_body(p)
			if is_casting():
				_tell("HARPOON  •  Sidestep", HOOK, "harpoon_throw")
		&"bellringer":
			if waves >= 2:
				return
			_tell("TOLL  •  Interrupt", BRASS, "song_low")
			Fx.ring(get_parent(),global_position,BRASS,2.0,seconds)
			start_cast(data.special_name, seconds, true, _call_wave)
		&"rotbelly":
			if global_position.distance_to(p.global_position) > 4.1:
				_special_timer = 0.15
				return
			_tell("BURST  •  Move",ROT,"devour_inhale")
			_active_telegraph = Telegraph.circle(get_parent(),global_position,data.special_radius,seconds,_rupture,ROT)
			start_cast(data.special_name,seconds,false,Callable())


func _harpoon_hit(t: Telegraph) -> void:
	for member in _party_in(t):
		Fx.streak(get_parent(),center(),member.global_position+Vector3.UP,HOOK,0.07,0.55)
		print("SPECIAL hook landed")
	super._harpoon_hit(t)


func _call_wave() -> void:
	if is_dead or not in_combat or pack == null or waves >= 2:
		return
	waves += 1
	_release()
	Sfx.play(self,"song_high",center())
	pack.answer_bell(self)
	Game.announce("The bell calls two Wreckers!",BRASS)
	print("SPECIAL wave ",waves," total ",pack.members().size())


func _rupture(t: Telegraph) -> void:
	if is_dead or not in_combat:
		return
	_active_telegraph = null
	for member in _party_in(t):
		member.take_damage(dmg(data.special_damage), &"nature", data.special_name)
	var at := t.global_position
	var parent := get_parent()
	Sfx.play(parent,"hit_nature",center())
	Fx.spray(parent,center(),ROT,42,6.0)
	Fx.burst(parent,center(),ROT,1.5)
	# The pool outlives the body. Its footprint stays fixed even if the corpse moves.
	var pool := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = data.special_radius
	shape.bottom_radius = data.special_radius
	shape.height = 0.04
	pool.mesh = shape
	pool.material_override = Fx._material(ROT*0.56,true,0.48)
	parent.add_child(pool)
	pool.global_position = at + Vector3.UP*0.06
	var timer := pool.create_tween()
	for tick in 4:
		timer.tween_interval(1.0)
		timer.tween_callback(_poison.bind(pool))
	timer.tween_callback(pool.queue_free)
	print("SPECIAL rupture ",at)
	kill()


func _poison(pool: MeshInstance3D) -> void:
	if not is_instance_valid(pool):
		return
	Fx.ring(pool,pool.global_position,ROT,data.special_radius,0.45)
	for member in party_members():
		if member.global_position.distance_to(pool.global_position) < data.special_radius and sees(member):
			member.take_damage(180.0*Game.enemy_damage_scale(),&"nature","Bilge rot")
