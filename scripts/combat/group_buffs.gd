class_name GroupBuffs
extends RefCounted
## Party buffs and curses (group roles spec G9, G15 to G20). Each class has its own short list
## (res://data/party_buffs/*.tres), not the same count or kind for every class: the first is the
## default. A buff can help only some classes (physical damage, Mana regen), on purpose. Party buffs reach the whole party,
## and the same buff never stacks; curses go on enemies the member hits. Pure logic apart from
## loading the data files, so tests/run_tests.gd can check it.

## Each class's options, default first. The list order is the order the class stone cycles.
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


## The chosen buff if it belongs to the class, else the class default.
static func valid_choice(class_id: StringName, chosen: StringName) -> StringName:
	return chosen if chosen in options(class_id) else default_for(class_id)


## The next option after `current`, for the class stone.
static func next_option(class_id: StringName, current: StringName) -> StringName:
	var o := options(class_id)
	if o.is_empty():
		return &""
	var i := o.find(current)
	return o[(i + 1) % o.size()]


static func display_name(id: StringName) -> String:
	var d := data(id)
	return d.display_name if d != null else String(id)


## True when party buffs and curses are on for a party this big.
static func enabled(party_size: int, t: GroupRolesTuning) -> bool:
	return t != null and party_size >= t.party_buff_min_party_size


## The party buffs that are on (no curses), from every member's chosen buff id. Buffs of the same
## family never stack: the first one seen per family counts (class identity spec I4 to I8).
static func active(chosen_ids: Array, party_size: int, t: GroupRolesTuning) -> Array[StringName]:
	var list: Array[StringName] = []
	if not enabled(party_size, t):
		return list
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


## Every party member's chosen buff id (each Player and PartyBot answers party_buff_id()).
static func party_choices(tree: SceneTree) -> Array:
	var list: Array = []
	for n in tree.get_nodes_in_group(&"party"):
		if n.has_method(&"party_buff_id"):
			list.append(n.call(&"party_buff_id"))
	return list


## A curse (G18): when a member whose chosen buff is a curse hits an enemy in a party, the enemy
## gets that curse's aura. The aura's value is the curse's main number.
static func curse_to_apply(member: Object, party_size: int, t: GroupRolesTuning) -> PartyBuffData:
	if member == null or not enabled(party_size, t) or not member.has_method(&"party_buff_id"):
		return null
	var d := data(member.call(&"party_buff_id"))
	return d if d != null and d.kind == &"curse" else null
