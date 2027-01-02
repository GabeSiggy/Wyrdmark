extends RefCounted
## Local held-fire state, independent of hotbar, queue, slate and global cooldown.
const CONFIG := preload("res://data/tuning/basic_attacks.tres")
var held := false
var step := 0
var next_at := 0.0
var reset_at := 0.0
var last_enemy := 0
var beats := 0

# Opt-in solo practice. No change to shared damage rules or normal launches.
var contact_fractions: Array = CONFIG.get_meta(&"knight_contacts")
var _rehearsal := OS.get_cmdline_user_args().has("--knight-contact") and SaveFile.is_test_run()
var _victim: EnemyBase
var _strike := -1
var sweeping := false
var _previous := -1.0
var _touched := {}


func stop(cancel_contact: bool = true) -> void:
	if cancel_contact:
		_victim = null
		sweeping = false
	held = false
	step = 0
	last_enemy = 0

func after_ability(now: float) -> void:
	_victim = null
	sweeping = false
	next_at = maxf(next_at, now + float(CONFIG.get_meta("recovery")))


func _can_rehearse(p: Player) -> bool:
	return _rehearsal and p.first_person and p.class_id == &"barrow_knight" and not Net.is_online() and p.eye_weapon != null and p.eye_weapon.knight != null


func _contact(p: Player) -> void:
	if not sweeping and not is_instance_valid(_victim):
		return
	var c := p.combat
	if not _can_rehearse(p) or not p.action_camera or not p.can_act() or p.flying or p._dash_remaining > 0.0 or c.casting != null or c.aim.slot >= 0 or Settings.is_menu_open() or GameWindow.open_count > 0 or p.auras.has(&"silenced") or p.auras.has(&"resting"):
		_victim = null
		sweeping = false
		return
	var profile: Dictionary = CONFIG.get_meta(p.class_id)
	if p.model.current_pose != StringName(profile.moves[_strike]):
		_victim = null
		sweeping = false
		return
	if sweeping:
		_sweep(p,profile)
		return
	if p.model.weapon.since_swing < float(profile.interval) * contact_fractions[_strike]:
		return
	var foe := _victim
	_victim = null
	if foe.is_dead or p.targeting.aimed_enemy() != foe or p.global_position.distance_to(foe.global_position) > float(profile.reach) + foe.body_radius:
		step = 0
		last_enemy = 0
		return
	beats += 1
	c.deal_damage(foe, profile.damage[_strike], StringName(profile.school), null, profile.title, true)


func _sweep(p: Player, profile: Dictionary) -> void:
	var motion := p.eye_weapon.knight
	var offset := p.model.weapon.since_swing/float(profile.interval)-float(contact_fractions[_strike])
	if offset < -0.13:
		return
	var begin := maxf(_previous,-0.13)
	var end := minf(offset,0.13)
	var a := motion.sweep_angle(begin,_strike)
	var b := motion.sweep_angle(end,_strike)
	_previous = offset
	var origin := p.camera.global_position
	var plane := p.camera.global_basis*Basis(Vector3.BACK,motion.tilt(_strike))
	var directions := PackedVector3Array()
	var steps := maxi(1,ceili(absf(b-a)/0.035))
	for i in steps+1:
		var t := float(i)/steps
		if motion.hammer:
			# Project only the leading steel cap into the existing melee range.
			var pose := motion.hammer_pose(lerpf(begin,end,t),_strike)
			# A high target can intersect the projection during the overhead windup.
			# Wait until the bottom cap is facing down into the blow.
			if _strike==2 and pose.basis.x.y<0.84:
				continue
			var face := pose*motion.Armory.hammer_face(_strike)
			directions.append(p.camera.global_basis*face.normalized())
		else:
			var theta := lerpf(a,b,t)
			directions.append(plane*Vector3(sin(theta),0,-cos(theta)))
	for enemy in p.targeting.alive_enemies():
		if _touched.has(enemy) or not enemy.can_tab_to() or not p.targeting.can_see(enemy):
			continue
		if p.global_position.distance_to(enemy.global_position)>float(profile.reach)+enemy.body_radius:
			continue
		# Sample the portion of the arc crossed during this tick, including fast frames.
		for dir in directions:
			var foot := enemy.global_position
			var nearest := Geometry3D.get_closest_points_between_segments(origin,origin+dir*float(profile.reach),foot,foot+Vector3.UP*enemy.body_height)
			if nearest[0].distance_to(nearest[1])>enemy.body_radius+(0.10 if motion.hammer else 0.12):
				continue
			var ray := PhysicsRayQueryParameters3D.create(origin,nearest[1],EnemyBase.LAYER_WORLD,enemy.solid)
			if not p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			if _touched.is_empty():
				beats += 1
			_touched[enemy] = true
			p.combat.deal_damage(enemy,profile.damage[_strike],StringName(profile.school),null,profile.title,true)
			break
	if offset >= 0.13:
		sweeping = false


## The hard hit on right click: every class can stop a cast with its weapon (four-spells FS13).
## It doesn't wait for the global cooldown or your own cast. A miss costs nothing.
func hard_hit(p: Player) -> bool:
	var c := p.combat
	var a := FourSpells.tuning().hard_hit
	if GameWindow.open_count > 0 or Settings.is_menu_open() or not p.can_act() or p.flying or c.aim.slot >= 0 or p.auras.has(&"resting") or p.auras.has(&"silenced"):
		return false
	if c.cooldowns.remaining(a.id) > 0.0:
		c.error.emit("Hard Hit is not ready yet")
		return false
	var profile: Dictionary = CONFIG.get_meta(p.class_id)
	var foe := p.targeting.aimed_enemy()
	if foe == null or p.global_position.distance_to(foe.global_position) > c.weapon_reach(float(profile.reach)) + FourSpells.tuning().hard_hit_reach + foe.body_radius:
		c.error.emit("Nothing in reach")
		return false
	if not Game.debug_no_cooldowns:
		c.cooldowns.start(a.id, FourSpells.cooldown(a.cooldown))
	var motion := StringName(profile.moves[2])
	if p.model != null:
		p.model.play_action(motion)
		Net.mirror_fx(&"action", [String(motion)])
	# The weapon needs a moment to come back from a blow this hard.
	after_ability(c.now())
	Fx.ring(p.get_parent(), foe.global_position, a.color, foe.body_radius + 1.2, 0.3)
	Fx.spray(p.get_parent(), foe.center(), a.color, 18, 8.0)
	Fx.sound(p.get_parent(), "slam", foe.global_position, -6.0)
	if foe.is_casting() and not c.interrupt_target(foe):
		c.error.emit("That cast can't be stopped")
	c.deal_damage(foe, a.damage, StringName(profile.school), a, "", true)
	return true


func tick(p: Player) -> void:
	if sweeping or is_instance_valid(_victim):
		_contact(p)
	if not held:
		return
	if not p.action_camera or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or GameWindow.open_count > 0 or Settings.is_menu_open() or p.is_dead or p.flying:
		stop()
		return
	var c := p.combat
	if not p.can_act() or p._dash_remaining > 0.0 or c.casting != null or c.queued_index >= 0 or c.aim.slot >= 0 or p.auras.has(&"resting") or p.auras.has(&"silenced"):
		return
	var now := c.now()
	if now < next_at:
		return
	var own := c.fire_weapon()
	if own > 0.0:
		next_at = now + own
		return
	var profile: Dictionary = CONFIG.get_meta(p.class_id)
	if _can_rehearse(p) and p.eye_weapon.knight.wide:
		if now >= reset_at:
			step = 0
		sweeping = true
		_previous = -1.0
		_touched.clear()
		_strike = step
		p.model.play_action(StringName(profile.moves[step]))
		next_at = now+float(profile.interval)
		reset_at = now+float(CONFIG.get_meta("reset_seconds"))
		step = (step+1)%profile.damage.size()
		return
	var foe := p.targeting.aimed_enemy()
	next_at = now + float(profile.interval)
	if foe == null or p.global_position.distance_to(foe.global_position) > float(profile.reach) + foe.body_radius:
		step = 0
		last_enemy = 0
		return
	if now >= reset_at or last_enemy != foe.get_instance_id():
		step = 0
	var motion := StringName(profile.moves[step])
	if p.model != null:
		p.model.play_action(motion)
		Net.mirror_fx(&"action", [String(motion)])
	last_enemy = foe.get_instance_id()
	reset_at = now + float(CONFIG.get_meta("reset_seconds"))
	if _can_rehearse(p):
		_strike = step
		_victim = foe
		step = (step + 1) % profile.damage.size()
		return
	var amount: float = profile.damage[step]
	step = (step + 1) % profile.damage.size()
	beats += 1
	c.deal_damage(foe, amount, StringName(profile.school), null, profile.title, true)
	if FourSpells.on and step == 0:
		c.weapon_string_done(foe)
