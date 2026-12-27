class_name GearStats
extends RefCounted
## What everything you wear adds up to in a fight: random stats, enchants, enchant sets and vows
## (gearing spec R18 to R21). Built from gear Dictionaries, with no scene nodes, so it can be unit
## tested. The Player keeps one and rebuilds it when gear changes; combat asks it for shares
## (0.05 = 5%). An empty one changes nothing.

const SECONDARIES: Array[String] = ["Crit", "Haste", "Mastery", "Versatility"]
const STATS: Array[String] = ["Might", "Stamina", "Crit", "Haste", "Mastery", "Versatility"]
## Effects an enchant or enchant set can have besides stats, as "effects": {name: number} in
## data/hub/runewick.tres. A new one (such as an extra Tally slot) needs a name here and code that
## reads effect(name). A unit test fails on names that aren't here.
const EFFECTS: Array[String] = ["soaked_power", "water_heal"]

var tuning := GearTuning.get_default()
var class_id: StringName = &""
## Stat -> points, and element -> percent.
var points: Dictionary[String, float] = {}
var elements: Dictionary[String, float] = {}
## Effect name -> total (see EFFECTS).
var effects: Dictionary[String, float] = {}
## Enchant set -> how many worn enchants belong to it.
var set_counts: Dictionary[String, int] = {}
## Stat or element -> how many Pure vows on it rise and fall, and stat -> how many drain it.
var waves: Dictionary[String, int] = {}
var drains: Dictionary[String, int] = {}
## Phoenix twists worn: &"burning", &"ember" and &"rebirth" -> how many pieces have it.
var twists: Dictionary[StringName, int] = {}

var _hub: HubData = load("res://data/hub/runewick.tres") as HubData
var _fusion := RuneFusion.new()


## Adds up a list of gear pieces for a class.
static func of(items: Array, for_class: StringName = &"") -> GearStats:
	var g := GearStats.new()
	g.class_id = for_class
	for it: Dictionary in items:
		g._add_piece(it)
	g._add_set_bonuses()
	return g


# ---------------------------------------------------------------- adding up

func _add_piece(item: Dictionary) -> void:
	var rolls: Dictionary = item.get("rolls", {})
	for stat: String in rolls:
		_add_points(stat, float(rolls[stat]))
	var recipe: Dictionary = _hub.enchant_recipes.get(String(item.get("enchant", "")), {})
	_add_bonus(recipe)
	if recipe.has("set"):
		set_counts[recipe["set"]] = set_counts.get(recipe["set"], 0) + 1
	for r: Dictionary in RuneFusion.runes_on(item):
		_add_vow(String(r["rune"]), float(r["value"]))
	if RuneFusion.is_maxed(item):
		_add_bargain(item["fused"])


func _add_bonus(bonus: Dictionary) -> void:
	var stats: Dictionary = bonus.get("stats", {})
	for stat: String in stats:
		_add_points(stat, float(stats[stat]))
	var extra: Dictionary = bonus.get("effects", {})
	for key: String in extra:
		effects[key] = effects.get(key, 0.0) + float(extra[key])


func _add_points(stat: String, amount: float) -> void:
	points[stat] = points.get(stat, 0.0) + amount


func _add_vow(rune: String, value: float) -> void:
	if _fusion.is_element(rune):
		elements[rune] = elements.get(rune, 0.0) + value
	else:
		_add_points(rune, value)


func _add_bargain(f: Dictionary) -> void:
	var names := [String(f.get("a", "")), String(f.get("b", ""))]
	var values: Array = f.get("values", [])
	for i in values.size():
		_add_vow(names[i], float(values[i]))
	var tier := String(f.get("tier", ""))
	match tier:
		"pure_drained":
			var stat := String(f.get("drains", drained_stat(names[0])))
			drains[stat] = drains.get(stat, 0) + 1
		"pure_fluctuating":
			waves[names[0]] = waves.get(names[0], 0) + 1
	for id: StringName in _fusion.twist_effects(names[0], names[1], tier):
		twists[id] = twists.get(id, 0) + 1


func _add_set_bonuses() -> void:
	for set_name: String in set_counts:
		var steps: Dictionary = _hub.enchant_sets.get(set_name, {})
		for needed: int in steps:
			if set_counts[set_name] >= needed:
				_add_bonus(steps[needed])


## The stat a drained Pure vow takes from, for vows sworn before the game wrote it down.
static func drained_stat(vow: String) -> String:
	return "Versatility" if vow != "Versatility" else "Crit"


# ---------------------------------------------------------------- what combat asks

## A stat's points right now, with drains and the rise and fall of Pure vows.
func stat(stat_name: String) -> float:
	var p: float = points.get(stat_name, 0.0) + waves.get(stat_name, 0) * wave_points(Game.time)
	return p * maxf(0.0, 1.0 - drains.get(stat_name, 0) * _fusion.table.pure_drain_fraction)


## +10 to +30 and back, 1 point per second.
func wave_points(seconds: float) -> float:
	return tuning.wave_low + pingpong(seconds * tuning.wave_points_per_second, tuning.wave_high - tuning.wave_low)


func crit_chance() -> float:
	return stat("Crit") / 100.0 * tuning.crit_per_100


func haste() -> float:
	return stat("Haste") / 100.0 * tuning.haste_per_100


## Damage and healing on top of item level: Might and Versatility.
func power_bonus() -> float:
	return (stat("Might") * tuning.might_per_100 + stat("Versatility") * tuning.versatility_per_100) / 100.0


func damage_reduction() -> float:
	return minf(stat("Versatility") / 100.0 * tuning.versatility_reduction_per_100, tuning.max_damage_reduction)


func health_bonus() -> float:
	return stat("Stamina") / 100.0 * tuning.stamina_per_100


## The class decides what this share is for (R18.3).
func mastery() -> float:
	return stat("Mastery") / 100.0 * tuning.mastery_per_100.get(class_id, 0.0)


func effect(effect_name: String) -> float:
	return effects.get(effect_name, 0.0)


func twist(id: StringName) -> int:
	return twists.get(id, 0)


## An element vow's percent right now.
func element(element_name: String) -> float:
	var p: float = elements.get(element_name, 0.0)
	if waves.has(element_name):
		p += waves[element_name] * wave_points(Game.time) / 100.0 * float(_fusion.rune_info(element_name)["max"])
	return p


## Extra damage from element vows on one hit (R19). `ember` is Fire from a Blessed Phoenix, in percent.
func element_bonus(school: StringName, soaked: bool, on_peat: bool, ember: float = 0.0) -> float:
	var total := 0.0
	for e: String in tuning.element_schools:
		var percent := element(e) + (ember if e == "Fire" else 0.0)
		if percent <= 0.0:
			continue
		if not String(school) in tuning.element_schools[e]:
			percent *= tuning.off_school_share
		if soaked:
			percent *= tuning.element_on_soaked.get(e, 1.0)
		if on_peat:
			percent *= tuning.element_on_peat.get(e, 1.0)
		total += percent
	return total / 100.0


# ---------------------------------------------------------------- what the player reads (R22)

## Lines for the gear window: each stat with what it does, elements, twists and enchant sets.
func summary() -> Array[String]:
	var out: Array[String] = []
	var crit := crit_chance() * 100.0
	if stat("Might") > 0.0:
		out.append("+%d Might: +%.1f%% damage and healing" % [int(stat("Might")), stat("Might") / 100.0 * tuning.might_per_100 * 100.0])
	if stat("Stamina") > 0.0:
		out.append("+%d Stamina: +%.1f%% health" % [int(stat("Stamina")), health_bonus() * 100.0])
	if crit > 0.0:
		out.append("+%d Crit: +%.1f%% chance for a critical hit or heal" % [int(stat("Crit")), crit])
	if stat("Haste") > 0.0:
		out.append("+%d Haste: abilities and casts %.1f%% faster" % [int(stat("Haste")), haste() * 100.0])
	if stat("Mastery") > 0.0:
		out.append("+%d Mastery: +%.1f%% %s" % [int(stat("Mastery")), mastery() * 100.0, tuning.mastery_text.get(class_id, "")])
	if stat("Versatility") > 0.0:
		out.append("+%d Versatility: +%.1f%% damage and healing, -%.1f%% damage taken" % [int(stat("Versatility")), stat("Versatility") / 100.0 * tuning.versatility_per_100 * 100.0, damage_reduction() * 100.0])
	for e: String in tuning.element_schools:
		if element(e) > 0.0:
			out.append("%s vows: +%.1f%% %s damage, half that on other hits" % [e, element(e), " and ".join(tuning.element_schools[e])])
	for set_name: String in set_counts:
		var steps: Dictionary = _hub.enchant_sets.get(set_name, {})
		for needed: int in steps:
			var have := set_counts[set_name] >= needed
			out.append("[color=%s]%s (%d of %d): %s[/color]" % ["#7fe0ff" if have else "#778", set_name, mini(set_counts[set_name], needed), needed, steps[needed]["text"]])
	return out


## "+41 Crit, -39 Haste, +1.2% Storm": what changes when `worn` is swapped for `candidate` (R22.2).
static func difference_text(candidate: Dictionary, worn: Dictionary) -> String:
	var a := of([candidate])
	var b := of([worn])
	var parts: Array[String] = []
	var level := int(candidate.get("item_level", 0)) - int(worn.get("item_level", 0))
	if level != 0:
		parts.append(_signed("%+d item level" % level, level))
	for s in STATS:
		var d := roundi(a.points.get(s, 0.0) - b.points.get(s, 0.0))
		if d != 0:
			parts.append(_signed("%+d %s" % [d, s], d))
	for e: String in a.tuning.element_schools:
		var d: float = a.elements.get(e, 0.0) - b.elements.get(e, 0.0)
		if absf(d) >= 0.05:
			parts.append(_signed("%+.1f%% %s" % [d, e], d))
	return ", ".join(parts)


static func _signed(text: String, amount: float) -> String:
	return "[color=%s]%s[/color]" % ["#6f6" if amount > 0.0 else "#f88", text]
