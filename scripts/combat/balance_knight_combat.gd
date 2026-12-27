class_name BalanceKnightCombat
extends BarrowKnightCombat
## TRIAL: the Barrow Knight with a balance scale instead of three vow slots (specs/balance-knight).
## Everything not named here is the normal Knight. The Balance Stone in the Training Yard turns it on.

var bt: BalanceKnightTuning
var scale := BalanceScale.new()
var _adapted: bool = false
## The next spender before this moment gets the turn bonus (BK7).
var _turn_bonus_until: float = -1.0


func _init() -> void:
	super._init()
	bt = load("res://data/tuning/balance_knight_tuning.tres")
	scale.setup(bt)
	slate = scale
	scale.free_grave.connect(func() -> void: gain_grit(bt.free_grave_grit))


# ---------------------------------------------------------------- the bar

## The trial changes costs and tooltips on copies, so the normal Knight's files stay as they are.
func apply_loadout(l: Loadout) -> void:
	if not _adapted:
		_adapted = true
		for file: String in pool:
			var a := pool[file] as AbilityData
			var is_side_builder := a.carves_rune == &"bone" or a.carves_rune == &"blood"
			if not (a.is_spender() or is_side_builder or bt.tooltips.has(file)):
				continue
			a = a.duplicate() as AbilityData
			if a.is_spender():
				a.resource_cost = bt.spender_grit
			elif is_side_builder:
				a.resource_gain = maxf(a.resource_gain, bt.builder_grit)
			a.tooltip = bt.tooltips.get(file, a.tooltip)
			pool[file] = a
	super.apply_loadout(l)


## Turn the Scale borrows a button. The saved loadout doesn't change (BK6).
func _on_loadout_applied() -> void:
	super._on_loadout_applied()
	var at := slot_of(bt.turn_replaces)
	if at < 0:
		for i in abilities.size():
			if abilities[i] != null and abilities[i].slot_kind == "flex":
				at = i
	if at < 0:
		at = abilities.find(null)
	if at >= 0:
		abilities[at] = bt.turn_ability


func ability(id: StringName) -> AbilityData:
	return bt.turn_ability if id == bt.turn_ability.id else super.ability(id)


## Attacks that swear Grave don't touch the scale (BK2).
func rune_carved_by(a: AbilityData) -> StringName:
	var rune := super.rune_carved_by(a)
	return &"" if rune == &"grave" else rune


# ---------------------------------------------------------------- what the scale does

func _crowned() -> bool:
	return player.auras.has(&"barrow_crown")


## The Crown gives both ends of the scale at once, without either price (BK8).
func _bone_steps() -> int:
	return bt.reach if _crowned() else scale.bone_steps()


func _blood_steps() -> int:
	return bt.reach if _crowned() else scale.blood_steps()


func damage_taken_multiplier() -> float:
	var m := super.damage_taken_multiplier() * (1.0 - bt.bone_reduction_per_step * _bone_steps())
	if not _crowned():
		m *= 1.0 + bt.blood_damage_taken_per_step * scale.blood_steps()
	return m


func _class_damage_multiplier(target: EnemyBase, school: StringName) -> float:
	var m := super._class_damage_multiplier(target, school)
	return m * (1.0 + bt.level_damage_bonus) if scale.side() == &"grave" else m


func _on_dealt_damage(hit: HitInfo, target: EnemyBase) -> void:
	super._on_dealt_damage(hit, target)
	if _blood_steps() > 0:
		heal_unit(player, hit.amount * bt.blood_lifesteal_per_step * _blood_steps(), false, false)


func heal_unit(unit: Node3D, base: float, show_text: bool = true, scale_with_gear: bool = true) -> float:
	if unit == player and not _crowned():
		base *= 1.0 - bt.bone_healing_cut_per_step * scale.bone_steps()
	return super.heal_unit(unit, base, show_text, scale_with_gear)


# ---------------------------------------------------------------- spenders

func _turn_bonus_ready() -> bool:
	return now() < _turn_bonus_until


## The scale picks the special effect, and a fresh turn adds the old "one of each" bonus (BK4, BK7).
func spend_slate() -> Dictionary:
	var side := scale.side()
	var runes: Array[StringName] = bt.vows_level.duplicate()
	var triads: Array[StringName] = [side]
	if _crowned():
		runes = bt.vows_crown.duplicate()
		triads = [&"grave", &"bone", &"blood"]
	elif side == &"bone":
		runes = bt.vows_bone.duplicate()
	elif side == &"blood":
		runes = bt.vows_blood.duplicate()
	if has_passive(&"bone_armor") and &"bone" in triads:
		player.auras.apply(&"bone_armor", lt.bone_armor_seconds, mini(lt.bone_armor_max_stacks, bone_armor_stacks() + 1))
	var pat: StringName = &"weave" if _turn_bonus_ready() else &"none"
	_turn_bonus_until = -1.0
	return {"runes": runes, "pattern": pat, "triads": triads}


func _would_be_triad(rune: StringName) -> bool:
	return _crowned() or scale.side() == rune


func pattern() -> StringName:
	return &"weave" if _turn_bonus_ready() else &"triad"


# ---------------------------------------------------------------- Turn the Scale

func _check_use(a: AbilityData, target: EnemyBase) -> String:
	if a.id == bt.turn_ability.id and scale.position == 0:
		return "The scale is level: tip it first"
	return super._check_use(a, target)


func _execute_ability(a: AbilityData, target: EnemyBase) -> void:
	if a.id != bt.turn_ability.id:
		super._execute_ability(a, target)
		return
	scale.flip()
	_turn_bonus_until = now() + bt.turn_bonus_seconds
	var c := rune_color(&"bone" if scale.position < 0 else &"blood")
	Fx.ring(player.get_parent(), player.global_position, c, 2.6, 0.45)
	Fx.spray(player.get_parent(), player.center(), c, 18, 5.0, scale.position < 0)


# ---------------------------------------------------------------- HUD

func scale_title() -> String:
	if _crowned():
		return "Crowned: both sides"
	var steps := absi(scale.position)
	if steps == 0:
		return "Level"
	return "%s %d" % ["Bone" if scale.position < 0 else "Blood", steps]


## What each spender on the bar would do now.
func pattern_hint() -> String:
	var out: Array[String] = []
	for i in abilities.size():
		if abilities[i] == null or not abilities[i].is_spender():
			continue
		var names := abilities[i].pattern_names
		var text: String = "all three" if _crowned() else names.get(scale.side(), "")
		if _turn_bonus_ready():
			text += " + " + String(names.get(&"weave", ""))
		out.append("%s: %s" % [Settings.key_for(SLOT_ACTIONS[i]), text])
	return "    ".join(out)


func slot_highlighted(a: AbilityData) -> bool:
	return super.slot_highlighted(a) or (a.is_spender() and _turn_bonus_ready() and can_afford(a))


func help_notes() -> String:
	return """TRIAL: Bone soaks, Blood heals, level hits hardest
Getting hit and building give Grit; spenders cost %d
Unquiet Rest cheats death (3 min)""" % int(bt.spender_grit)
