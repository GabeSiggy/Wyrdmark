class_name Brannoc
extends BossBase
## Boss 1: Brannoc the Wreck-Warden (dungeon spec). Tests positioning and using cover.
## Solo variant: no tethers, 2 Wreckage piles at the start.
## Duo/trio Chained Harpoon is not built yet (needs a second player).

var water: WaterZone
var sinking: bool = false
var piles_floated: int = 0
var _start_piles: Array[Vector3] = []
var _undertow_pending: float = -1.0


func _make_model() -> CharacterModel:
	return BrannocModel.new().build(body_color)


func _model() -> BrannocModel:
	return model as BrannocModel


func place_start_piles(points: Array[Vector3]) -> void:
	_start_piles = points
	_spawn_start_piles()


func _spawn_start_piles() -> void:
	for p in _start_piles:
		_spawn_pile(p)


func _spawn_pile(at: Vector3) -> Wreckage:
	var w := Wreckage.new()
	get_parent().add_child(w)
	w.global_position = Vector3(at.x, 0.0, at.z)
	w.rotation_degrees.y = randf_range(-30, 30)
	track(w)
	return w


func _start_timers() -> void:
	timers[&"hullsmash"] = f("first_hullsmash")
	timers[&"wreck_toss"] = f("first_wreck_toss")
	timers[&"harpoon_volley"] = f("first_harpoon_volley")
	timers[&"undertow"] = f("first_undertow")
	timers[&"float"] = f("float_interval")


func phase_name() -> String:
	return "Sinking Cove! Piles float away" if sinking else "The Cove's Mouth"


func _boss_tick(delta: float, p: Player) -> void:
	melee(delta, p, f("melee_damage"))
	if not sinking and health / max_health <= f("sinking_threshold"):
		sinking = true
		phase = 2
		Game.announce("Sinking Cove! The tide floods in and the wreckage starts to float away. Burn him!", Color(0.4, 0.7, 1.0))
		if water != null:
			water.set_level(f("sinking_water_level"), 3.0)
		timers[&"float"] = f("float_interval")
	if is_casting():
		return
	if every(&"hullsmash", f("hullsmash_interval")):
		face_toward(p.global_position)
		var cast := f("hullsmash_cast")
		var t := Telegraph.cone(get_parent(), global_position, forward(), f("hullsmash_range"), f("hullsmash_angle"), cast, _hullsmash_hit)
		track(t)
		_model().windup_hullsmash(cast)
		start_cast("Hullsmash", cast, false, Callable())
		return
	if every(&"wreck_toss", f("wreck_toss_interval")):
		var at := p.global_position
		var t := Telegraph.circle(get_parent(), at, f("wreck_toss_radius"), f("wreck_toss_delay"), _wreck_toss_hit)
		track(t)
		_model().toss_wreck(at, f("wreck_toss_delay"))
		return
	if every(&"harpoon_volley", f("harpoon_volley_interval")):
		Game.announce("Brannoc readies a Harpoon Volley! Hide behind a Wreckage pile!", Color(1.0, 0.5, 0.3))
		start_cast("Harpoon Volley", f("harpoon_volley_cast"), false, _harpoon_volley)
		_model().windup_harpoon(f("harpoon_volley_cast"), p)
		return
	if every(&"undertow", f("undertow_interval")):
		Game.announce("Undertow! Brannoc drags you through the water.", Color(0.4, 0.7, 1.0))
		Fx.disc(get_parent(), global_position, 12.0, Fx.WATER_COLOR, 1.0)
		_model().undertow_sweep()
		var to := (global_position - p.global_position)
		to.y = 0
		var dist := minf(to.length() - reach, f("undertow_distance"))
		if dist > 0.5:
			p.pull_toward(p.global_position + to.normalized() * dist, f("undertow_pull_seconds"))
		p.apply_soaked(f("undertow_soak_seconds"))
		return
	if sinking and every(&"float", f("float_interval")):
		var piles := get_tree().get_nodes_in_group(&"wreckage")
		if not piles.is_empty():
			var w := piles[0] as Wreckage
			w.break_apart(true)
			piles_floated += 1
			event.emit(&"wreckage_lost", {})
			Game.announce("A Wreckage pile floats away!", Color(0.6, 0.8, 1.0))


func _hullsmash_hit(t: Telegraph) -> void:
	_model().slam(global_position + forward() * 4.5)
	var p := player()
	if p != null and t.contains(p.global_position):
		p.take_damage(dmg(f("hullsmash_damage")), &"physical", "Hullsmash")


func _wreck_toss_hit(t: Telegraph) -> void:
	var p := player()
	Fx.burst(get_parent(), t.global_position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 4.0)
	if p != null and t.contains(p.global_position):
		p.take_damage(dmg(f("wreck_toss_damage")), &"physical", "Wreck Toss")
	_spawn_pile(t.global_position)


func _harpoon_volley() -> void:
	var p := player()
	if p == null or p.is_dead:
		_model().cancel_tells()
		return
	# Seven harpoons: one at you, the rest scattered around you.
	var aim := p.global_position + Vector3(0, 1.0, 0)
	var blocker: Wreckage = null
	for n in get_tree().get_nodes_in_group(&"wreckage"):
		var w := n as Wreckage
		if w.blocks(global_position, p.global_position):
			blocker = w
			break
	if blocker != null:
		aim = blocker.global_position + Vector3(0, 1.0, 0)
	var targets: Array[Vector3] = [aim]
	for i in 6:
		targets.append(p.global_position + Vector3(randf_range(-10, 10), 0.1, randf_range(-10, 10)))
	_model().throw_harpoons(targets)
	if blocker != null:
		Game.announce("The Wreckage pile takes the volley and breaks.", Color(0.8, 0.9, 0.8))
		blocker.break_apart()
		return
	p.take_damage(dmg(f("harpoon_volley_damage")), &"physical", "Harpoon Volley")


func _on_reset() -> void:
	sinking = false
	piles_floated = 0
	if water != null:
		water.set_level(f("water_level"), 1.0)
	_spawn_start_piles()
