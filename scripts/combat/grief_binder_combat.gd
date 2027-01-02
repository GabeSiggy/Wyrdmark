class_name GriefBinderCombat
extends ClassCombat

const RULES := preload("res://data/tuning/grief_binder.tres")
const SEER := preload("res://data/tuning/ogham_seer_tuning.tres")
var mercy: StringName
var malice: StringName

func _init() -> void:
	class_id = &"grief_binder"

func _class_ready() -> void:
	mercy = StringName("mercy_%d" % Net.local_peer_id())
	malice = StringName("malice_%d" % Net.local_peer_id())

func lone_path_damage_bonus() -> float:
	return Party.by_size(SEER.lone_path_damage_bonus, Game.party_size)

func resource_value() -> float:
	if not is_inside_tree() or player == null or player.targeting == null:
		return 0.0
	var e := player.targeting.aimed_enemy()
	return e.auras.value(malice) if e != null else 0.0

func resource_name() -> String:
	return "Grief"

func resource_max() -> float:
	return float(RULES.get_meta("max_grief"))

func resource_color() -> Color:
	return Color("d997ff")

func extra_resource_text() -> String:
	return "Mercy %d" % _links().size()

func help_notes() -> String:
	return "Kindly Hex links a friend. Bitter Hex curses a foe. Black Needle heals through the link. Toll spends Grief. Last Rites breaks the curse."

func linked(u: Node3D) -> bool:
	var marks := u.get(&"auras") as AuraSet
	return marks != null and marks.has(mercy)

func mastery_heal_bonus(u: Node3D) -> float:
	return player.gear.mastery() if linked(u) else 0.0

func damage_taken_multiplier() -> float:
	return 1.0 - player.auras.value(&"mourning_veil")

func _links() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for u in friendly_units():
		if linked(u) and not unit_is_dead(u) and player.global_position.distance_to(u.global_position) <= float(RULES.get_meta("reach")):
			result.append(u)
	return result

func _friend(a: AbilityData) -> Node3D:
	var u := player.targeting.first_on_line(a.max_range, a.radius, true, false)
	return u if u != null and not unit_is_dead(u) else player

func _recipient(a: AbilityData) -> Node3D:
	var best: Node3D
	for u in friendly_units():
		if u == player or unit_is_dead(u) or player.global_position.distance_to(u.global_position) > a.max_range:
			continue
		if unit_health_fraction(u) < (unit_health_fraction(best) if best else 1.0):
			best = u
	return best

func _room() -> bool:
	var n := 0
	for e in player.targeting.alive_enemies():
		if e.auras.has(malice):
			n += 1
	return n < int(RULES.get_meta("max_curses"))

func _check_use(a: AbilityData, e: EnemyBase) -> String:
	match a.id:
		&"bitter_hex":
			if not e.auras.has(malice) and not _room():
				return "Use Last Rites to free a curse"
		&"toll_the_bell", &"last_rites":
			if not e.auras.has(malice):
				return "Apply Bitter Hex first"
			if _links().is_empty():
				return "Link a friend with Mercy"
			if a.id == &"toll_the_bell" and e.auras.value(malice) < 1:
				return "Build Grief with Black Needle"
		&"cut_the_thread":
			if not linked(_friend(a)):
				return "This friend needs Mercy"
		&"blood_offering":
			if unit_health_fraction(player) <= float(RULES.get_meta("sacrifice")) or _recipient(a) == null:
				return "Need a wounded ally and enough life"
		&"thorn_choir":
			if not _room():
				return "No free curses"
	return ""

func _link(u: Node3D) -> void:
	(u.get(&"auras") as AuraSet).apply(mercy, float(RULES.get_meta("link_seconds")), float(RULES.get_meta("leech_fraction")) if has_passive(&"red_return") else 0.0)
	impact(unit_center(u), resource_color(), 1.0)

func _share(pool: float) -> void:
	var wounds := {}
	var total := 0.0
	for u in _links():
		var missing := float(u.get(&"max_health")) - float(u.get(&"health"))
		if missing > 0:
			wounds[u] = missing
			total += missing
	for u: Node3D in wounds:
		heal_unit(u, pool * float(wounds[u]) / total, true, false)
		Fx.streak(player.get_parent(), player.center(), unit_center(u), resource_color(), .06, .3)

## Four-spells FS4: the third thread curses the enemy, or adds Grief to a curse that is there.
func weapon_string_done(target: EnemyBase) -> void:
	if target.is_dead:
		return
	if target.auras.has(malice):
		target.auras.apply(malice, target.auras.remaining(malice), minf(resource_max(), target.auras.value(malice) + 1))
	elif _room():
		target.auras.apply(malice, float(RULES.get_meta("link_seconds")))

func _execute_ability(a: AbilityData, e: EnemyBase) -> void:
	var duration := float(RULES.get_meta("link_seconds"))
	match a.id:
		&"kindly_hex":
			var u := _friend(a)
			_link(u)
			heal_unit(u, a.heal)
		&"thread_the_circle":
			impact(cast_point, a.color, a.radius)
			for u in friendly_units():
				if not unit_is_dead(u) and u.global_position.distance_to(cast_point) <= a.radius:
					_link(u)
		&"bitter_hex":
			e.auras.apply(malice, duration, e.auras.value(malice))
			deal_damage(e, a.damage, a.school, a)
		&"thorn_choir":
			for foe in enemies_in_cone(a.max_range, a.cone_angle_degrees):
				if not _room():
					break
				if not foe.auras.has(malice):
					foe.auras.apply(malice, duration)
					impact(unit_center(foe), a.color, 1.0)
		&"black_needle":
			var hp := e.health
			var cursed := e.auras.has(malice)
			var hit := deal_damage(e, a.damage, a.school, a)
			if cursed and hit != null and hit.amount > 0:
				if not e.is_dead:
					e.auras.apply(malice, e.auras.remaining(malice), minf(resource_max(), e.auras.value(malice) + 1))
				if has_passive(&"shared_sorrow"):
					_share(minf(hp, hit.amount) * float(RULES.get_meta("pool_fraction")))
		&"toll_the_bell", &"last_rites":
			var pips := e.auras.value(malice)
			var amount := a.heal * pips
			if a.id == &"last_rites":
				e.auras.remove(malice)
				amount = a.heal * (1.0 + pips * float(RULES.get_meta("rites_per_pip")))
			else:
				e.auras.apply(malice, e.auras.remaining(malice))
			for u in _links():
				heal_unit(u, amount)
				impact(unit_center(u), a.color, 1.3)
		&"cut_the_thread":
			var u := _friend(a)
			heal_unit(u, a.heal)
			(u.get(&"auras") as AuraSet).remove(mercy)
		&"blood_offering":
			var u := _recipient(a)
			player.lose_health(player.max_health * float(RULES.get_meta("sacrifice")), a.display_name)
			heal_unit(u, a.heal)
		&"mourning_veil":
			player.auras.apply(a.id, a.buff_duration, a.damage_reduction)
			heal_unit(player, a.heal)
		&"hush":
			interrupt_target(e)
		&"widows_step":
			player.dash(player.facing(), a.dash_distance, a.dash_seconds)

func on_player_died() -> void:
	super.on_player_died()
	for u in friendly_units():
		if linked(u):
			(u.get(&"auras") as AuraSet).remove(mercy)
	for e in player.targeting.alive_enemies():
		if e.auras.has(malice):
			e.auras.remove(malice)
