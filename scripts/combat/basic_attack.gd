extends RefCounted
## Local held-fire state, independent of hotbar, queue, slate and global cooldown.
const CONFIG := preload("res://data/tuning/basic_attacks.tres")
var held := false
var step := 0
var next_at := 0.0
var reset_at := 0.0
var last_enemy := 0
var beats := 0

func stop() -> void:
	held = false
	step = 0
	last_enemy = 0

func after_ability(now: float) -> void:
	next_at = maxf(next_at, now + float(CONFIG.get_meta("recovery")))


func tick(p: Player) -> void:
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
	var amount: float = profile.damage[step]
	step = (step + 1) % profile.damage.size()
	beats += 1
	c.deal_damage(foe, amount, StringName(profile.school), null, profile.title, true)
