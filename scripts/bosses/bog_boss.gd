class_name BogBoss
extends BossBase
## What Wispmire's three bosses share: a model made in Blender, and power over the bog's air. While one
## fights, it can cap how far everyone sees, put clear patches out, lift the fog or turn the floor to
## stone (W8, W14). The host decides; the status line carries it to friends (online co-op spec N28).

## The arena's lights, set by the level. A boss puts them out one by one.
var lamps: Array[ClearPatch] = []
## Buffs this boss may leave on players. They go when the fight ends.
var leaves_behind: Array[StringName] = [&"dazzled"]
var _had_air: bool = false


func _make_model() -> CharacterModel:
	var d := EnemyData.new()
	d.id = data.id
	d.body_color = body_color
	d.body_height = body_height
	d.model_height = f("model_height")
	d.weapon_tip = f("weapon_tip")
	d.rigged_model = load(String(v("model")))
	return RealTrashModel.new().build(d)


func bog() -> BogController:
	return BogController.active(get_tree())


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	# Gone from sight on every machine: the buff travels with the boss.
	var gone := auras.has(&"snuffed")
	if model != null:
		model.visible = not gone
	_name_label.visible = not gone
	if gone:
		# Otherwise a bleed's damage numbers would show everyone where the boss walks.
		dots.clear()


const DANGER: Color = Telegraph.LEGACY_KIND_COLORS[Telegraph.Kind.DANGER]


## A wind-up whose hit area `t` decides.
func _warn(t: Telegraph, cast: String, seconds: float) -> void:
	track(t)
	start_cast(cast, seconds, false, Callable())
	pose_tell(&"windup_special", {"seconds": seconds})


func _set_lamp(i: int, lit: bool) -> void:
	if i < lamps.size():
		lamps[i].active = lit
		lamps[i].visible = lit


func _all_lamps(lit: bool) -> void:
	for i in lamps.size():
		_set_lamp(i, lit)


func _clear_air() -> void:
	var b := bog()
	if b == null:
		return
	b.sight_cap = INF
	b.fog_lifted = false
	b.all_stone = false
	_all_lamps(true)


func net_info() -> Dictionary:
	var info := super.net_info()
	info["air"] = {}
	if is_engaged and not is_dead and bog() != null:
		var lit := 0
		for i in lamps.size():
			lit |= int(lamps[i].active) << i
		info["air"] = {"sight": bog().sight_cap, "lifted": bog().fog_lifted, "stone": bog().all_stone, "lit": lit}
	return info


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	var air: Dictionary = info["air"]
	if bog() == null:
		return
	if air.is_empty():
		if _had_air:
			_clear_air()
		_had_air = false
		return
	_had_air = true
	bog().sight_cap = air["sight"]
	bog().fog_lifted = air["lifted"]
	bog().all_stone = air["stone"]
	for i in lamps.size():
		_set_lamp(i, (int(air["lit"]) >> i) & 1 == 1)


func _let_go() -> void:
	for m in Party.members(get_tree()):
		for id in leaves_behind:
			if m.auras.has(id):
				m.auras.remove(id)


func _on_reset() -> void:
	_clear_air()
	_let_go()


func skip_boss() -> void:
	if not is_dead:
		_clear_air()
		_let_go()
	super.skip_boss()


func _die() -> void:
	_clear_air()
	# A last message from the host must not undo what a death leaves behind.
	_had_air = false
	if not is_puppet():
		_let_go()
	if model != null:
		model.visible = true
	super._die()
