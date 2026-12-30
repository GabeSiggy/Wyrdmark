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


func stop(cancel_contact: bool = true) -> void:
	if cancel_contact:
		_victim = null
	held = false
	step = 0
	last_enemy = 0

func after_ability(now: float) -> void:
	_victim = null
	next_at = maxf(next_at, now + float(CONFIG.get_meta("recovery")))


func _can_rehearse(p: Player) -> bool:
	return _rehearsal and p.first_person and p.class_id == &"barrow_knight" and not Net.is_online() and p.eye_weapon != null and p.eye_weapon.knight != null


func _contact(p: Player) -> void:
	if not is_instance_valid(_victim):
		return
	var c := p.combat
	if not _can_rehearse(p) or not p.action_camera or not p.can_act() or p.flying or p._dash_remaining > 0.0 or c.casting != null or c.aim.slot >= 0 or Settings.is_menu_open() or GameWindow.open_count > 0 or p.auras.has(&"silenced") or p.auras.has(&"resting"):
		_victim = null
		return
	var profile: Dictionary = CONFIG.get_meta(p.class_id)
	if p.model.current_pose != StringName(profile.moves[_strike]):
		_victim = null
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


func tick(p: Player) -> void:
	if is_instance_valid(_victim):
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
	var profile: Dictionary = CONFIG.get_meta(p.class_id)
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
