class_name ClassCombat
extends Node
## The combat frame every class shares (classes spec "Core combat rules"): global cooldown,
## cooldowns, cast bar, spell queue, the Rune Slate, damage and healing, and the meter.
## Each class (StormcallerCombat, BarrowKnightCombat, OghamSeerCombat) extends this and adds
## its own resource, abilities and Slate effects. Numbers come from res://data/.

signal error(text: String)
signal ability_used(ability: AbilityData)
## Fired for every hit the player lands (damage meter, feats).
signal dealt_damage(hit: HitInfo, target: EnemyBase)
## Healing this player really did, on anyone.
signal healed(amount: float)
## This player stopped an enemy's cast.
signal interrupted

## Keys for the 12 bar slots, in Loadout order (see scripts/core/input_setup.gd).
const SLOT_ACTIONS: Array[StringName] = Loadout.SLOT_ACTIONS

signal loadout_changed

## Set by each class in _init(); the rest comes from res://data/classes/<class_id>.tres.
var class_id: StringName = &""
var class_data: ClassData
var class_title: String = ""
## Rune types this class carves.
var rune_types: Array[StringName] = []
## Weave rule: false = any full mix counts (Stormcaller, two rune types);
## true = one of each rune is needed (Barrow Knight, Ogham Seer).
var weave_needs_one_of_each: bool = false

var tuning: CombatTuning
## Numbers for loadout pool abilities and passives (data/tuning/loadout_tuning.tres).
var lt: LoadoutTuning
## Numbers for the Slate spenders (data/tuning/spender_tuning.tres).
var sp: SpenderTuning
## The bar: always 12 entries in Loadout slot order, null where a slot is empty (B1).
var abilities: Array[AbilityData] = []
## Slotted passives (ability ids). Class code asks has_passive() (B2).
var passive_ids: Array[StringName] = []
## Every ability the class can slot, by file name (the loadout pool).
var pool: Dictionary = {}
var loadout: Loadout
var slate := RuneSlate.new()
var cooldowns := CooldownTracker.new()
var player: Player

var casting: AbilityData = null
var cast_remaining: float = 0.0
var cast_total: float = 0.0
var cast_target: EnemyBase = null
var cast_point: Vector3 = Vector3.ZERO

var _last_attack_time: float = -100.0
## Bar slot waiting to fire when the current cast or GCD ends (-1 = none).
var queued_index: int = -1
var _rune_fade_timer: float = 0.0
## Holding a key shows where the ability will land (combat look spec CL4).
var aim := AbilityAim.new()
## Set when the ability going off drew its own zone, so _execute() doesn't stamp a second one.
var _zone_drawn: bool = false
## When each enemy last showed a hit (CL24): instance id -> time.
var _hit_shown: Dictionary = {}

# Damage and healing meter
var meter_total: float = 0.0
var meter_heal_total: float = 0.0
var meter_start: float = -1.0
var meter_last: float = -1.0


func _ready() -> void:
	player = get_parent() as Player
	tuning = load("res://data/tuning/combat_tuning.tres")
	lt = load("res://data/tuning/loadout_tuning.tres")
	sp = load("res://data/tuning/spender_tuning.tres")
	class_data = ClassData.of(class_id)
	class_title = class_data.title
	rune_types = class_data.rune_types
	for file in class_data.pool:
		var a := load("res://data/abilities/%s/%s.tres" % [class_data.ability_dir, file]) as AbilityData
		assert(a != null, "Missing ability file " + file)
		pool[file] = a
	apply_loadout(Game.loadout_book(class_id).current())
	aim.name = "Aim"
	aim.combat = self
	add_child(aim)
	_class_ready()


## file -> slot kind, for Loadout checks.
func pool_kinds() -> Dictionary:
	return Loadout.kinds_of(pool)


## Puts a loadout on the bar (B2). Cooldowns are kept by ability id, so they carry over (C20).
## Swap timing (C19) is checked by the caller: see Player.loadout_swap_blocked().
func apply_loadout(l: Loadout) -> void:
	loadout = l.copy()
	abilities.clear()
	for f in loadout.bar():
		abilities.append(pool.get(f) as AbilityData if f != "" else null)
	passive_ids.clear()
	for f in loadout.passives():
		if f != "" and pool.has(f):
			passive_ids.append((pool[f] as AbilityData).id)
	queued_index = -1
	_on_loadout_applied()
	loadout_changed.emit()


## A class hook after the bar changes (passives that change resource caps).
func _on_loadout_applied() -> void:
	pass


func has_passive(id: StringName) -> bool:
	return passive_ids.has(id)


## True when the ability is on the bar right now (combos need both halves slotted, C21).
func is_slotted(id: StringName) -> bool:
	return slot_of(id) >= 0 or has_passive(id)


## The ability with this id from the class pool (slotted or not).
func ability(id: StringName) -> AbilityData:
	for f: String in pool:
		var a := pool[f] as AbilityData
		if a.id == id:
			return a
	return null


func now() -> float:
	return Game.time


func recently_attacked() -> bool:
	return now() - _last_attack_time < tuning.out_of_combat_seconds


func gcd_length() -> float:
	return CooldownTracker.gcd_length(tuning.base_gcd, haste(), tuning.gcd_floor)


func haste() -> float:
	return tuning.haste + player.gear.haste()


# ---------------------------------------------------------------- things each class fills in

func _class_ready() -> void:
	pass


## Per-frame class upkeep (Grit decay, Pebbles regrowing, Ogham Stones).
func _class_process(_delta: float) -> void:
	pass


## Main resource for the HUD bar and costs.
func resource_value() -> float:
	return 0.0


func resource_max() -> float:
	return 1.0


func resource_name() -> String:
	return ""


func resource_color() -> Color:
	return Color(0.25, 0.45, 0.95)


func _set_resource(_v: float) -> void:
	pass


func fill_resource() -> void:
	_set_resource(resource_max())


## A second line under the resource bar (the Seer's Stone Pouch). Empty for none.
func extra_resource_text() -> String:
	return ""


## True when the ability's cost can be paid right now.
func can_afford(a: AbilityData) -> bool:
	return resource_value() >= resource_cost_of(a)


func _pay(a: AbilityData) -> void:
	_set_resource(clampf(resource_value() - resource_cost_of(a) + resource_gain_of(a), 0.0, resource_max()))


## Cost and gain after passives (Stormcharged Skin, Tidecaller).
func resource_cost_of(a: AbilityData) -> float:
	return a.resource_cost


func resource_gain_of(a: AbilityData) -> float:
	return a.resource_gain


## Range after passives (Long Shackle).
func ability_range(a: AbilityData) -> float:
	return a.max_range


## The rune an ability carves after passives (Long Shackle carves Grave).
func rune_carved_by(a: AbilityData) -> StringName:
	return a.carves_rune


## Class-only reasons an ability can't be used now. Return "" when it can.
func _check_use(_a: AbilityData, _target: EnemyBase) -> String:
	return ""


## Cast time right now, before Haste. Passives change it (Static makes a Bolt instant).
func cast_time_for(a: AbilityData) -> float:
	return a.cast_time


## Passives can let a cast go on while moving (Gale Runner).
func castable_while_moving(a: AbilityData) -> bool:
	return a.castable_while_moving


## Single enemy shots sample the current aim.
func _needs_enemy_target(a: AbilityData) -> bool:
	return a.targeting == AbilityData.Targeting.TARGETED or a.targeting == AbilityData.Targeting.SLATE_SPENDER


## Does the ability's work. Cost, cooldown and carving are handled around it.
func _execute_ability(_a: AbilityData, _target: EnemyBase) -> void:
	pass


## Called after every hit the player lands (Leeching Strike, Living Stone).
func _on_dealt_damage(_hit: HitInfo, _target: EnemyBase) -> void:
	pass


## Short letter and colour for a rune on the HUD Slate.
func rune_letter(r: StringName) -> String:
	return String(r).substr(0, 1).to_upper()


func rune_color(_r: StringName) -> Color:
	return Color(0.6, 0.6, 0.7)


## What this class's builders make, in the words of the ability screen.
func built_word() -> String:
	return "vow"


func rune_display_name(r: StringName) -> String:
	return String(r).capitalize()


## Text over the Slate: what the full Slate would do with each spender on your bar (SP3).
func pattern_hint() -> String:
	if slate.is_empty():
		return "Tally"
	var pat := pattern()
	if pat == &"none":
		return ""
	var key: StringName = slate.runes[0] if pat == &"triad" else &"weave"
	var out: Array[String] = []
	for i in abilities.size():
		if abilities[i] != null and abilities[i].pattern_names.has(key):
			out.append("%s: %s" % [Settings.key_for(SLOT_ACTIONS[i]), abilities[i].pattern_names[key]])
	return "    ".join(out)


func pattern() -> StringName:
	return slate.pattern(weave_needs_one_of_each)


## The class's lines in the CONTROLS help panel: the current bar, then class notes.
func help_text() -> String:
	var lines: Array[String] = []
	for i in abilities.size():
		if abilities[i] != null:
			lines.append("%s %s" % [Settings.key_for(SLOT_ACTIONS[i]), abilities[i].display_name])
	var row: Array[String] = []
	var out: Array[String] = []
	for l in lines:
		row.append(l)
		if row.size() == 2:
			out.append("   ".join(row))
			row.clear()
	if not row.is_empty():
		out.append("   ".join(row))
	var passive_names: Array[String] = []
	for id in passive_ids:
		passive_names.append(ability(id).display_name)
	if not passive_names.is_empty():
		out.append("Passives: " + ", ".join(passive_names))
	var notes := help_notes()
	if notes != "":
		out.append(notes)
	return "\n".join(out)


## " (key)" for an ability on the bar, using the player's own binding, or "" when it isn't slotted.
func key_hint(id: StringName) -> String:
	var i := slot_of(id)
	return " (%s)" % Settings.key_for(SLOT_ACTIONS[i]) if i >= 0 else ""


## What the Training Yard suggests in the four-spell trial, or "" for the general tip.
func yard_hint() -> String:
	return ""


## Class rules worth a reminder in the help panel.
func help_notes() -> String:
	return ""


## Extra lines in the meter panel.
func meter_lines() -> Array[String]:
	return []


## Highlight a bar slot (a major cooldown running). Default: none.
func slot_highlighted(_a: AbilityData) -> bool:
	return false


# A class with its own way to attack, aim or fall fills these in (specs/stephens-reiver).

## Left click. Returns the seconds until the next one, or 0 for the normal weapon string.
func fire_weapon() -> float:
	return 0.0


## How far the weapon and the hard hit reach.
func weapon_reach(normal: float) -> float:
	return normal


## Right click in the four-spell trial: the hard hit (four-spells FS13).
func right_button(pressed: bool) -> void:
	if pressed:
		player.basic.hard_hit(player)


## How much closer things look now.
func zoom_now() -> float:
	return 1.0


func speed_multiplier() -> float:
	return 1.0


## Your speed up or down after one step of falling.
func fall(speed: float, pull: float) -> float:
	return speed - pull


# Lone Path (classes spec C10): the party-size bonus for this class. Index = party size - 1.
func lone_path_damage_bonus() -> float:
	return 0.0


func lone_path_damage_reduction() -> float:
	return 0.0


func lone_path_heal_bonus() -> float:
	return 0.0


## Threat per point of damage, times this (group roles spec G1). The tank overrides it.
func threat_multiplier() -> float:
	return 1.0


## Multiplier on the player's max health (the tank has more). [Guess] per class tuning.
func max_health_multiplier() -> float:
	return 1.0


## Multiplier on damage the player takes from class buffs (Rain Ward, Bone Wall, Barkskin Ward).
func damage_taken_multiplier() -> float:
	return 1.0


## Multiplier on healing the player receives (Unquiet Rest doubles it).
func healing_taken_multiplier() -> float:
	return 1.0


## After damage lands on the player (Grit, Death's Toll's memory).
func on_damage_taken(_amount: float) -> void:
	pass


## The player would die. Return true to stop it (Unquiet Rest). Solo, a stopped death never
## fails the encounter (classes spec C11): the player simply doesn't die.
func prevent_death() -> bool:
	return false


## The player knockback hook: return true to shrug it off (a Triad of Rowan stone).
func ignores_knockback() -> bool:
	return false


## Rest (C): refill the class resource a little each second.
func rest_tick(_delta: float) -> void:
	pass


func resource_rested() -> bool:
	return true


## Which bar slot a bot or test should use for an ability id (-1 if missing).
func slot_of(id: StringName) -> int:
	for i in abilities.size():
		if abilities[i] != null and abilities[i].id == id:
			return i
	return -1


## The first bar slot holding an ability of this kind (-1 if none). Any ability can sit on any key
## (U1), so nothing may assume which slot that is.
func slot_of_kind(kind: StringName) -> int:
	for i in abilities.size():
		if abilities[i] != null and abilities[i].slot_kind == kind:
			return i
	return -1


## The bar slot of the class's everyday spender, or -1 with no spender. That is the slotted one that
## comes first in the pool, not on the bar: a starting bar has the melee or ranged one before it (SP42).
func main_spender_slot() -> int:
	for file: String in class_data.pool:
		var a := pool[file] as AbilityData
		if a.is_spender() and slot_of(a.id) >= 0:
			return slot_of(a.id)
	return -1


# ---------------------------------------------------------------- input and loop

func _unhandled_input(event: InputEvent) -> void:
	# A controller steers the open window, so its buttons mustn't also cast (ability-screen U18).
	if GameWindow.open_count > 0 and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	for i in mini(SLOT_ACTIONS.size(), abilities.size()):
		if abilities[i] != null and event.is_action_pressed(SLOT_ACTIONS[i]):
			if not aim.press(i):
				try_use(i)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released(SLOT_ACTIONS[i]):
			aim.release(i)
	if aim.slot >= 0 and event.is_action_pressed(&"clear_target"):
		aim.cancel()
		get_viewport().set_input_as_handled()


## How long what you built stays after a fight.
func _rune_fade_seconds() -> float:
	return tuning.rune_fade_seconds


func _process(delta: float) -> void:
	cooldowns.tick(delta)
	_try_queued()
	# Runes fade a while after leaving combat.
	if player.in_combat():
		_rune_fade_timer = 0.0
	else:
		_rune_fade_timer += delta
		if _rune_fade_timer >= _rune_fade_seconds() and not slate.is_empty():
			slate.clear()
	_class_process(delta)
	if casting != null:
		if player.is_moving and not castable_while_moving(casting):
			interrupt_own_cast("moved")
		elif not player.can_act() or (player.auras.has(&"silenced") and not casting.usable_while_silenced):
			interrupt_own_cast("stopped")
		else:
			cast_remaining -= delta
			if cast_remaining <= 0.0:
				var a := casting
				var t := cast_target
				if _needs_enemy_target(a) and not (SaveFile.is_test_run() and player.targeting.current_target != null):
					t = player.targeting.aimed_enemy()
					if t != null and player.global_position.distance_to(t.global_position) > ability_range(a) + t.body_radius:
						t = null
				casting = null
				cast_target = null
				if t != null and (not is_instance_valid(t) or t.is_dead):
					t = null
				if _needs_enemy_target(a) and t == null:
					error.emit("Your target is gone")
				else:
					_execute(a, t)


func _try_queued() -> void:
	if queued_index < 0 or casting != null:
		return
	if queued_index >= abilities.size() or abilities[queued_index] == null:
		queued_index = -1
		return
	var a := abilities[queued_index]
	if cooldowns.is_ready(a.id, a.on_gcd):
		var i := queued_index
		queued_index = -1
		try_use(i)


## True if pressing this ability now should queue it instead of failing (WoW-style spell queue).
func _should_queue(a: AbilityData) -> bool:
	var wait := cooldowns.remaining(a.id)
	if a.on_gcd:
		wait = maxf(wait, cooldowns.gcd_remaining)
	if casting != null:
		wait = maxf(wait, cast_remaining)
	return wait > 0.0 and wait <= tuning.spell_queue_window


func interrupt_own_cast(reason: String) -> void:
	queued_index = -1
	if casting == null:
		return
	casting = null
	cast_target = null
	error.emit("Cast stopped (%s)" % reason)


func on_player_died() -> void:
	aim.cancel()
	casting = null
	for id: StringName in _follow_zones.keys():
		end_follow_zone(id)
	slate.clear()


func reset_for_respawn() -> void:
	for id: StringName in _follow_zones.keys():
		end_follow_zone(id)
	cooldowns.reset_all()
	slate.clear()


# ---------------------------------------------------------------- using abilities

## Tries to use the ability in bar slot `index`. Returns true if it started or fired.
func try_use(index: int) -> bool:
	if index < 0 or index >= abilities.size() or abilities[index] == null:
		return false
	var a := abilities[index]
	if not player.can_act():
		error.emit("You can't do that right now")
		return false
	if HollowSpells.is_locked(player.auras, index):
		error.emit("Síofra holds that ability")
		return false
	if player.auras.has(&"silenced") and not a.usable_while_silenced:
		error.emit("Silenced")
		return false
	# Off-GCD abilities (interrupt, dash, defensives) fire even mid-cast without stopping it.
	var instant_off_gcd := not a.on_gcd and a.cast_time <= 0.0 and cooldowns.remaining(a.id) <= 0.0
	if (casting != null and not instant_off_gcd) or not cooldowns.is_ready(a.id, a.on_gcd):
		if _should_queue(a):
			queued_index = index
			return false
		error.emit("Already casting" if casting != null else "Not ready yet")
		return false
	if not can_afford(a):
		error.emit("Not enough " + _cost_word(a))
		return false
	var target: EnemyBase = null
	if a.is_spender():
		if not can_spend():
			error.emit("Your Tally is empty")
			return false
		if player.carrying == &"name_rune":
			error.emit("You can't read the Tally while carrying a Broken Vow")
			return false
	if _needs_enemy_target(a):
		target = player.targeting.resolve_enemy()
		if target == null:
			error.emit("No target")
			return false
		if player.global_position.distance_to(target.global_position) > ability_range(a) + target.body_radius:
			error.emit("Out of range")
			return false

	var why := _check_use(a, target)
	if why != "":
		error.emit(why)
		return false
	if a.targeting == AbilityData.Targeting.GROUND:
		cast_point = player.targeting.ground_point(a.max_range)
	var cast_time := cast_time_for(a)
	if cast_time > 0.0:
		if player.is_moving and not castable_while_moving(a):
			error.emit("Can't cast while moving")
			return false
		casting = a
		cast_total = cast_time / (1.0 + haste())
		cast_remaining = cast_total
		cast_target = target
		if a.on_gcd:
			cooldowns.start_gcd(gcd_length())
		return true
	if a.on_gcd:
		cooldowns.start_gcd(gcd_length())
	_execute(a, target)
	return true


## Whether there is something to spend now. The charge Stormcaller of the four-spell trial always can.
func can_spend() -> bool:
	return not slate.is_empty()


func _cost_word(a: AbilityData) -> String:
	if a.ammo_cost > 0 and resource_value() >= a.resource_cost:
		return rune_display_name(a.ammo) + "s"
	return resource_name()


func _execute(a: AbilityData, target: EnemyBase) -> void:
	if not can_afford(a):
		error.emit("Not enough " + _cost_word(a))
		return
	_pay(a)
	if not Game.debug_no_cooldowns:
		cooldowns.start(a.id, FourSpells.cooldown(a.cooldown))
	_last_attack_time = now()
	player.basic.after_ability(now())
	var zone := zone_of(a)
	var at := player.global_position
	if zone != null and zone.anchor == AbilityZone.Anchor.POINT:
		at = cast_point
	elif zone != null and zone.anchor == AbilityZone.Anchor.TARGET and target != null:
		at = target.global_position
	if zone != null and zone.shape == AbilityZone.Shape.LINE:
		zone.reach = clear_length(at, player.facing(), zone.reach)
	var forward := player.facing()
	_zone_drawn = false
	_execute_ability(a, target)
	if zone != null and not _zone_drawn:
		ZoneMark.stamp(player.get_parent(), zone, magic_of(a), zone_color(a), a.id, at, forward, ZoneMark.tuning().cast_mark_seconds)
	var vow := rune_carved_by(a)
	slate.carve(vow)
	if vow != &"":
		_weapon_vow = vow
	ability_used.emit(a)


## The vow the weapon repeats in the four-spell trial: the last one a spell swore.
var _weapon_vow: StringName = &""


## Four-spells FS4: the third hit of the weapon's string builds, so no spell has to. It swears the
## vow your last spell swore. Classes with something else to build override this.
func weapon_string_done(_target: EnemyBase) -> void:
	if not rune_types.is_empty():
		slate.carve(_weapon_vow if _weapon_vow != &"" else rune_types[0])


# ---------------------------------------------------------------- zones on the ground (combat look spec)

## The ground this ability would cover right now, or null (CL2). Classes override it where a class
## number or the Slate decides the size.
func zone_of(a: AbilityData) -> AbilityZone:
	return AbilityZone.from_data(a)


## The kind of magic an ability shows: its signs on the ground and the mark its hits leave.
func magic_of(a: AbilityData) -> StringName:
	return a.magic if a.magic != &"" else HitLook.kind_of(a.school)


func zone_color(a: AbilityData) -> Color:
	return a.color.lightened(0.15)


## Puts a lasting zone on the ground, with the ability's mark around it (CL1).
func place_zone(zone: GroundZone, a: AbilityData, at: Vector3) -> void:
	zone.magic = magic_of(a)
	zone.ability_id = a.id
	_zone_drawn = true
	player.get_parent().add_child(zone)
	zone.global_position = at


## Shows a hit in the look the player chose (CL20). One per enemy at a time, so poison and
## fast spells never cover anyone.
func _show_hit(target: EnemyBase, hit: HitInfo, a: AbilityData) -> void:
	var id := target.get_instance_id()
	if now() - float(_hit_shown.get(id, -10.0)) < ZoneMark.tuning().hit_seconds_apart:
		return
	if _hit_shown.size() > 60:
		_hit_shown.clear()
	_hit_shown[id] = now()
	var kind := HitLook.kind_of(hit.school)
	if a != null and a.magic != &"" and hit.school == a.school:
		kind = a.magic
	HitLook.show_hit(player.get_parent(), kind, target.center(), target.global_position.y, player.hand_position(), not hit.is_small, hit.is_crit)


## The old ball of light on someone hit. The new looks draw the hit themselves.
func impact(at: Vector3, color: Color, radius: float, seconds: float = 0.4) -> void:
	if HitLook.style() == HitLook.Style.TODAY:
		Fx.burst(player.get_parent(), at, color, radius, seconds)


# ---------------------------------------------------------------- damage and healing

## Extra damage multiplier from the class for this hit (the Stormcaller's Soaked bonus).
func _class_damage_multiplier(_target: EnemyBase, _school: StringName) -> float:
	return 1.0


## A class shield that only soaks some schools (the Barrow Knight's Shroud). Returns what is left.
func absorb_school_damage(amount: float, _school: StringName) -> float:
	return amount


## True when the class makes this hit a sure critical (the Stormcaller's Waterspout).
func _forces_crit(_target: EnemyBase, _school: StringName) -> bool:
	return false


## How much harder a critical hit is (Solid Blue makes it smaller).
func crit_multiplier() -> float:
	return tuning.crit_multiplier


## What Mastery adds to a heal, as a share (gearing spec R18.3). The Knight and the Seer use it here.
func mastery_heal_bonus(_unit: Node3D) -> float:
	return 0.0


## Everything worn gear adds to one hit, except crits (gearing spec R18, R19).
func _gear_multiplier(target: EnemyBase, school: StringName) -> float:
	var g := player.gear
	var soaked := target.is_soaked()
	var bog := BogController.active(get_tree())
	var on_peat := bog != null and bog.is_grounded(target.global_position)
	var m := 1.0 + g.power_bonus()
	m *= 1.0 + g.element_bonus(school, soaked, on_peat, player.auras.value(VowEffects.EMBER))
	if soaked:
		m *= 1.0 + g.effect("soaked_power")
	return m


## Deals damage from the player to an enemy, adding gear, Lone Path, class bonuses and crits.
## Aimed abilities mark the hit as aimed (it breaks Ward Glyphs).
func deal_damage(target: EnemyBase, base: float, school: StringName, a: AbilityData, ability_name: String = "", is_aimed: bool = false) -> HitInfo:
	if target == null or target.is_dead:
		return null
	var amount := base * Game.debug_damage_multiplier * player.gear_power() * (1.0 + lone_path_damage_bonus())
	amount *= _gear_multiplier(target, school)
	amount *= _class_damage_multiplier(target, school)
	if a != null:
		amount *= FourSpells.power(class_id)
	# Síofra's Fair Bargain (Wispmire spec W12).
	amount *= 1.0 + player.auras.value(&"fair_bargain")
	# Grave Warcry (G15): only physical hits get stronger.
	if school == &"physical":
		amount *= player.party_buff("physical_damage")
	var hit := HitInfo.new()
	hit.is_crit = _forces_crit(target, school) or randf() < tuning.crit_chance + player.gear.crit_chance()
	if hit.is_crit:
		amount *= crit_multiplier() + player.auras.value(VowEffects.REBORN)
	hit.amount = amount
	hit.school = school
	hit.source = player
	hit.is_aimed = is_aimed or (a != null and a.is_aimed())
	if a != null:
		hit.ability_id = a.id
		hit.ability_name = a.display_name if ability_name == "" else ability_name
		hit.is_small = a.is_builder_or_filler
	else:
		hit.ability_name = ability_name
		hit.is_small = true
	var before := target.health
	target.take_hit(hit)
	if hit.amount > 0 and hit.ability_id != &"old_hands":
		_red_return(target, minf(before, hit.amount))
	_record_meter(hit.amount, 0.0)
	_last_attack_time = now()
	_show_hit(target, hit, a)
	dealt_damage.emit(hit, target)
	_on_dealt_damage(hit, target)
	return hit


## Stops the target's cast if it can be stopped. Every class ability that interrupts goes through here.
func interrupt_target(target: EnemyBase) -> bool:
	if not target.interrupt():
		return false
	interrupted.emit()
	return true


## Heals the player (or a training ally). Flat heals scale with gear like damage does; heals that
## are already a share of max health or of damage dealt pass scale_with_gear = false.
## Returns the healing actually done (overhealing doesn't count).
func heal_unit(unit: Node3D, base: float, show_text: bool = true, scale_with_gear: bool = true) -> float:
	return _heal_capped(unit, base, show_text, scale_with_gear, INF)

func _heal_capped(unit: Node3D, base: float, show_text: bool, scale_with_gear: bool, ceiling: float) -> float:
	if unit == null or not is_instance_valid(unit):
		return 0.0
	var amount := base * (1.0 + mastery_heal_bonus(unit))
	if scale_with_gear:
		amount *= player.gear_power() * (1.0 + player.gear.power_bonus())
		# Heals have no critical chance of their own, only what gear gives (R18.4).
		if randf() < player.gear.crit_chance():
			amount *= tuning.crit_multiplier
	var on := unit.get(&"auras") as AuraSet
	if on != null and on.has(&"soaked"):
		amount *= 1.0 + player.gear.effect("soaked_power")
	if unit == player:
		amount *= 1.0 + lone_path_heal_bonus()
	var done := 0.0
	if unit.has_method(&"receive_heal"):
		done = unit.call(&"receive_heal", minf(amount, ceiling), show_text)
	_record_meter(0.0, done)
	# Healing makes a little threat on every enemy in the fight (group roles spec G2).
	Net.report_heal(player, done)
	if done > 0.0:
		if show_text:
			HitLook.show_hit(player.get_parent(), &"healing", unit_center(unit), unit.global_position.y, unit_center(unit), false, false)
		healed.emit(done)
		break_seal(unit)
	return done


## A heal or a ward from an ally breaks Hrafnkel's Bindrune Seal (dungeon spec D22).
func break_seal(unit: Node3D) -> void:
	var on := unit.get(&"auras") as AuraSet
	if unit == player or on == null or not on.has(&"bindrune_seal"):
		return
	on.remove(&"bindrune_seal")
	Fx.burst(player.get_parent(), unit_center(unit), Color(1.0, 0.9, 0.4), 1.5)
	Game.announce("You broke the Binding Oath!", Color(1.0, 0.9, 0.5))


## The player plus any friendly units nearby (training allies now, party members later).
func friendly_units() -> Array[Node3D]:
	var list: Array[Node3D] = [player]
	for n in get_tree().get_nodes_in_group(&"allies"):
		var u := n as Node3D
		if u != null and u != player and u.visible:
			list.append(u)
	return list


static func unit_health_fraction(u: Node3D) -> float:
	var mh: float = u.get(&"max_health")
	return (u.get(&"health") as float) / maxf(mh, 1.0)


static func unit_is_dead(u: Node3D) -> bool:
	return u.get(&"is_dead") == true


static func unit_center(u: Node3D) -> Vector3:
	return u.call(&"center")


## Living friendly unit with the lowest health fraction (the player if alone).
func lowest_health_friend() -> Node3D:
	var best: Node3D = player
	var best_frac := 2.0
	for u in friendly_units():
		# Without a name, a friend can't be found by a targeted heal (Wispmire spec, Name Thief).
		if unit_is_dead(u) or (u != player and (u.get(&"auras") as AuraSet).has(&"name_stolen")):
			continue
		var f := unit_health_fraction(u)
		if f < best_frac:
			best_frac = f
			best = u
	return best


## Enemies in a cone in front of the player.
func enemies_in_cone(range_m: float, angle_degrees: float, limit: int = 0) -> Array[EnemyBase]:
	var origin := player.global_position
	var fwd := player.facing()
	var found: Array[EnemyBase] = []
	for e in player.targeting.alive_enemies():
		var to := e.global_position - origin
		to.y = 0.0
		if to.length() > range_m + e.body_radius:
			continue
		if to.length() > 0.8 and rad_to_deg(fwd.angle_to(to.normalized())) > angle_degrees * 0.5:
			continue
		found.append(e)
	found.sort_custom(func(x: EnemyBase, y: EnemyBase) -> bool:
		return origin.distance_to(x.global_position) < origin.distance_to(y.global_position))
	if limit > 0 and found.size() > limit:
		found.resize(limit)
	return found


## How far a flat line reaches before it hits a wall.
func clear_length(from: Vector3, dir: Vector3, length: float) -> float:
	var eye := from + Vector3(0, 1.3, 0)
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + dir * length, EnemyBase.LAYER_WORLD)
	var wall := player.get_world_3d().direct_space_state.intersect_ray(ray)
	return length if wall.is_empty() else eye.distance_to(wall["position"])


## Every enemy on a flat line, `width` metres either side of it, up to the first wall. Nearest first.
func enemies_on_line(from: Vector3, dir: Vector3, length: float, width: float) -> Array[EnemyBase]:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	length = clear_length(from, flat, length)
	var found: Array[EnemyBase] = []
	for e in player.targeting.alive_enemies():
		var to := e.global_position - from
		to.y = 0.0
		var along := to.dot(flat)
		if along >= 0.0 and along <= length + e.body_radius and (to - flat * along).length() <= width + e.body_radius:
			found.append(e)
	found.sort_custom(func(x: EnemyBase, y: EnemyBase) -> bool:
		return from.distance_to(x.global_position) < from.distance_to(y.global_position))
	return found


func enemies_within(at: Vector3, radius_m: float) -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for e in player.targeting.alive_enemies():
		var d := Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length()
		if d <= radius_m + e.body_radius * 0.5:
			found.append(e)
	return found


# ---------------------------------------------------------------- tools for spenders (SP4 to SP6)

## Zones made by spenders that follow something, by ability id. Only one of each at a time.
var _follow_zones: Dictionary = {}


## A zone that moves with `who` and calls `pulse` every `a.tick_seconds`. A new one replaces the old.
## Your own zones also show as a buff with the ability's id, so the HUD counts them down.
func start_follow_zone(a: AbilityData, who: Node3D, radius_m: float, seconds: float, pulse: Callable, look: StringName, on_lost: Callable = Callable(), outlined: bool = true) -> GroundZone:
	end_follow_zone(a.id)
	var zone := GroundZone.new()
	zone.follow = who
	zone.follows = true
	zone.on_lost = on_lost
	zone.look = look
	zone.radius = radius_m
	# A hair longer than a whole number of pulses, so rounding never drops the last one.
	zone.duration = seconds + 0.05
	zone.pulse_seconds = a.tick_seconds
	zone.color = a.color
	zone.on_pulse = pulse
	# Some only cover ground with the right vows (Hanging Storm): then there is nothing to outline.
	zone.outlined = radius_m > 0.0 and outlined
	place_zone(zone, a, who.global_position)
	_follow_zones[a.id] = zone
	Net.mirror_zone_look(a.id, look, who, radius_m if outlined else 0.0, a.color, seconds)
	zone.moved.connect(func(z: GroundZone) -> void:
		Net.mirror_zone_look(a.id, look, z.follow, radius_m if outlined else 0.0, a.color, z.time_left))
	if who == player:
		player.auras.apply(a.id, seconds)
	return zone


func follow_zone(id: StringName) -> GroundZone:
	var z: Variant = _follow_zones.get(id)
	return z as GroundZone if is_instance_valid(z) and not (z as GroundZone).is_queued_for_deletion() else null


## Ends a zone early without its ending effect (a new cast replaced it, or you died).
func end_follow_zone(id: StringName) -> void:
	var z := follow_zone(id)
	if z != null:
		z.queue_free()
		Net.mirror_zone_look(id, &"", player, 0.0, Color.WHITE, 0.0)
	_follow_zones.erase(id)


## Adds a shield worth `fraction` of the unit's max health on top of what is left of the last one.
func add_shield(unit: Node3D, fraction: float) -> void:
	var auras: AuraSet = unit.get(&"auras")
	if auras == null or fraction <= 0.0:
		return
	var full: float = unit.get(&"max_health")
	var amount := full * fraction
	if unit == player:
		amount *= 1.0 + lone_path_heal_bonus()
	auras.apply(&"rune_shield", sp.shield_seconds, minf(full * sp.shield_cap, auras.value(&"rune_shield") + amount))


## The target deals less damage for a while. A weaker hit never replaces or renews a stronger one.
func weaken(e: EnemyBase, share: float, seconds: float) -> void:
	if not e.is_dead and share >= e.auras.value(&"weakened"):
		e.auras.apply(&"weakened", seconds, share)


## Which Triads and Weave a spent Slate makes. Returns {"runes", "pattern", "triad"}.
func read_slate() -> Dictionary:
	var pat := pattern()
	var runes := slate.spend()
	return {"runes": runes, "pattern": pat, "triad": runes[0] if pat == &"triad" else &""}


# ---------------------------------------------------------------- meter

func _record_meter(damage: float, healing: float) -> void:
	var t := now()
	if meter_start < 0.0 or t - meter_last > tuning.out_of_combat_seconds:
		meter_start = t
		meter_total = 0.0
		meter_heal_total = 0.0
		_on_meter_reset()
	meter_total += damage
	meter_heal_total += healing
	meter_last = t


func _on_meter_reset() -> void:
	pass


func _meter_seconds() -> float:
	if meter_start < 0.0:
		return 1.0
	var end := now() if now() - meter_last <= tuning.out_of_combat_seconds else meter_last
	return maxf(end - meter_start, 1.0)


func meter_dps() -> float:
	return 0.0 if meter_start < 0.0 else meter_total / _meter_seconds()


func meter_hps() -> float:
	return 0.0 if meter_start < 0.0 else meter_heal_total / _meter_seconds()


# ---------------------------------------------------------------- loadout swaps (C19)

## Why the loadout can't change right now, or "" when it can: never in combat, never inside a
## locked boss arena.
func swap_blocked_reason() -> String:
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var b := n as BossBase
		if b != null and b.is_engaged and not b.is_dead:
			return "You can't change your loadout inside a locked boss arena"
	if player != null and player.in_combat():
		return "You can't change your loadout in combat"
	return ""


## Makes `l` the active loadout of this class and saves it (B2, B4). Returns "" or why not.
func set_loadout(l: Loadout) -> String:
	var why := swap_blocked_reason()
	if why != "":
		return why
	why = l.why_invalid(pool_kinds())
	if why != "":
		return why
	var book := Game.loadout_book(class_id)
	var keep_name := book.current().name
	book.loadouts[book.active] = l.copy()
	if book.current().name == "":
		book.current().name = keep_name
	apply_loadout(l)
	Game.save_progress()
	return ""


## Switches to saved loadout 0, 1 or 2 (C22).
func switch_saved_loadout(index: int) -> String:
	var why := swap_blocked_reason()
	if why != "":
		return why
	var book := Game.loadout_book(class_id)
	book.active = clampi(index, 0, LoadoutBook.SAVED_COUNT - 1)
	apply_loadout(book.current())
	Game.save_progress()
	return ""

# One personal return across all other Binders, even for multi-target attacks.
const RETURN_RULES := preload("res://data/tuning/grief_binder.tres")
var _next_return := 0.0

func _red_return(target: EnemyBase, damage: float) -> void:
	if now() < _next_return or player.is_dead or player.health >= player.max_health:
		return
	for id: StringName in player.auras.ids():
		if not String(id).begins_with("mercy_") or player.auras.value(id) <= 0:
			continue
		var owner := String(id).trim_prefix("mercy_")
		if owner == str(Net.local_peer_id()) or not target.auras.has(StringName("malice_" + owner)):
			continue
		_next_return = now() + float(RETURN_RULES.get_meta("leech_interval"))
		_heal_capped(player, damage * player.auras.value(id), false, false, player.max_health * float(RETURN_RULES.get_meta("leech_cap")))
		break
