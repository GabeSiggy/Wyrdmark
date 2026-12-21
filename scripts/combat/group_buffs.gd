class_name GroupBuffs
extends RefCounted
## Party buffs and curses (group roles spec G9, G15 to G19). They are loadout passives: a class's
## options sit in its passive pool (build discovery spec, PR 16), and slotting one costs one of the
## two passive slots. A party buff helps its owner (solo too) and every party member; a curse goes
## on enemies its owner hits. Classes are not symmetric: different counts and kinds of options, and
## a buff may help only some classes. Numbers in res://data/party_buffs/*.tres.

## Each class's party buff and curse passives. Ids match the ability ids in its passive pool.
const OPTIONS := {
	&"barrow_knight": [&"grave_warcry", &"curse_of_the_grave"],
	&"ogham_seer": [&"sap_blessing", &"birch_blessing", &"hawthorn_hex"],
	&"stormcaller": [&"squall_hex"],
}



static func data(id: StringName) -> PartyBuffData:
	if id == &"":
		return null
	var path := "res://data/party_buffs/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as PartyBuffData


static func options(class_id: StringName) -> Array:
	return OPTIONS.get(class_id, [])


static func default_for(class_id: StringName) -> StringName:
	var o := options(class_id)
	return o[0] if not o.is_empty() else &""


static func display_name(id: StringName) -> String:
	var d := data(id)
	return d.display_name if d != null else String(id)


## The party buffs that are on (no curses), from every member's chosen buff id. Buffs of the same
## family never stack: the first one seen per family counts (class identity spec I4 to I8).
static func active(chosen_ids: Array, _t: GroupRolesTuning = null) -> Array[StringName]:
	var list: Array[StringName] = []
	var families := {}
	for c in chosen_ids:
		var id := StringName(c)
		var d := data(id)
		if d == null or d.kind != &"party" or id in list:
			continue
		var fam: StringName = d.family if d.family != &"" else id
		if families.has(fam):
			continue
		families[fam] = true
		list.append(id)
	return list


## Multipliers for one party member from the active party buffs.
static func multipliers(buffs: Array[StringName]) -> Dictionary:
	var m := {"physical_damage": 1.0, "mana_regen": 1.0, "regen_per_second": 0.0}
	for id in buffs:
		var d := data(id)
		if d == null:
			continue
		m["physical_damage"] *= 1.0 + d.physical_damage
		m["mana_regen"] *= 1.0 + d.mana_regen
		m["regen_per_second"] += d.regen_per_second
	return m


## Every party member's slotted buff and curse ids (each Player and PartyBot answers party_buff_ids()).
## Solo that is just you, so your own party buff applies to you (G9).
static func party_choices(tree: SceneTree) -> Array:
	var list: Array = []
	for n in tree.get_nodes_in_group(&"party"):
		if n.has_method(&"party_buff_ids"):
			list.append_array(n.call(&"party_buff_ids"))
	return list


## A curse (G18): when a member who slotted a curse hits an enemy, the enemy gets that curse's
## aura (solo too). Returns every curse the member brings.
static func curses_of(member: Object) -> Array[PartyBuffData]:
	var list: Array[PartyBuffData] = []
	if member == null or not member.has_method(&"party_buff_ids"):
		return list
	for id: StringName in member.call(&"party_buff_ids"):
		var d := data(id)
		if d != null and d.kind == &"curse":
			list.append(d)
	return list
