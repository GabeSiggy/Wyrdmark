extends RefCounted
## Only equipped family weapons use this attack clock. Spells still use ClassCombat.
var charges := 0
var expires := 0.0
var contact := -1.0
var swing := -1
var started := -10.0
var last_impact := -10.0
var mended := 0.0
var precise := 0
var best_cleave := 0


func reset() -> void:
	charges = 0
	contact = -1.0
	swing = -1
	started = -10.0
	last_impact = -10.0
	mended = 0.0
	precise = 0
	best_cleave = 0


func ready(kit, id: String) -> bool:
	return kit.weapon_id == id and charges >= kit.weapon.limit and (id != "blades" or Game.time < expires)


func hint(id: String, data: Dictionary) -> String:
	match id:
		"wand":
			return "\nCodex %d/%d  •  Bolt echoes at full" % [charges, data.limit]
		"blades":
			return "\nCuts %d/%d  •  Arc at full" % [charges, data.limit]
		"hammer":
			return "\nSlam incoming" if contact >= 0 else "\nSoak first for a crushing slam"
	return ""


func tick(p: Player, c, kit, basic) -> void:
	var w: Dictionary = kit.weapon
	var id: String = kit.weapon_id
	var now := Game.time
	if id == "blades" and now >= expires:
		charges = 0
	if p.is_dead or not p.action_camera or p.flying or Settings.is_menu_open() or GameWindow.open_count > 0:
		basic.stop()
		reset()
		return
	if not p.can_act() or p._dash_remaining > 0 or c.casting != null or c.aim.slot >= 0 or p.auras.has(&"silenced") or p.auras.has(&"resting"):
		contact = -1.0
		return
	if contact >= 0 and now >= contact:
		contact = -1.0
		_slam(p, c, w, basic)
	if not basic.held or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or now < basic.next_at or c.queued_index >= 0:
		return
	var foe := p.targeting.aimed_enemy()
	if id != "hammer" and (foe == null or p.global_position.distance_to(foe.global_position) > w.reach + foe.body_radius):
		return
	if now >= basic.reset_at:
		basic.step = 0
	started = now
	swing += 1
	basic.next_at = now + w.interval
	basic.reset_at = now + float(basic.CONFIG.get_meta("reset_seconds"))
	p.model.play_action(&"hurl" if id == "hammer" else (&"swing_a" if swing % 2 == 0 else &"swing_b"))
	if id == "hammer":
		contact = now + w.windup
		return
	var hit: HitInfo = c.deal_damage(foe, w.spark[basic.step], &"lightning", null, w.title, true)
	if hit == null or hit.amount <= 0:
		return
	basic.beats += 1
	basic.step = (basic.step + 1) % w.spark.size()
	if id == "wand":
		var ray := foe.center() - p.camera.global_position
		if charges < w.limit - 1 and ray.length() >= w.focus_range and ray.cross(p.camera.global_basis.z).length() <= w.focus_radius:
			charges += 1
			precise += 1
			Game.log_text("Codex precision  +2")
		if p.eye_weapon and DisplayServer.get_name() != "headless":
			p.eye_weapon.arcs.strike(foe.center(), false, true)
	else:
		expires = now + w.window
		if charges == w.limit - 1:
			c.cooldowns.clear(&"static_arc")
			mended += p.receive_heal(p.max_health * w.mend)

		c.impact(foe.center(), Fx.LIGHTNING_COLOR, 0.55)
	charges = mini(w.limit, charges + 1)


func _slam(p: Player, c, w: Dictionary, basic) -> void:
	var origin := p.camera.global_position
	var targets := 0
	for foe in p.targeting.alive_enemies():
		var offset := foe.center() - origin
		if offset.length() > w.reach + foe.body_radius or rad_to_deg(offset.angle_to(-p.camera.global_basis.z)) > w.angle:
			continue
		if not foe.can_tab_to() or not p.targeting.can_see(foe) or not foe.sees(p):
			continue
		var query := PhysicsRayQueryParameters3D.create(origin, foe.center(), EnemyBase.LAYER_WORLD)
		if not p.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var wet := foe.is_soaked()
		if wet:
			c.interrupt_target(foe)
		var hit: HitInfo = c.deal_damage(foe, w.spark[basic.step] * (w.wet if wet else 1.0), &"lightning", null, w.title, true)
		if hit == null or hit.amount <= 0:
			continue
		if foe is Enemy and not foe.is_dead and not foe.is_boss and not foe.is_heavy() and not foe.auras.has(&"cc_immune"):
			foe.auras.apply(&"stunned", w.stagger)
		c.impact(foe.center(), Fx.LIGHTNING_COLOR, 1.0)
		Fx.lightning(p.get_parent(), foe.center() + Vector3.UP * 4, foe.center())
		targets += 1
	if targets > 0:
		last_impact = Game.time
		best_cleave = maxi(best_cleave, targets)
		var feel := p.get_node_or_null("Feel") as Feel
		if feel:
			feel.thunderwake()

		basic.beats += 1
		basic.step = (basic.step + 1) % w.spark.size()
