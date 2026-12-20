class_name GroupBuffs
extends RefCounted
## Party buffs (group roles spec G9). Each class brings one always-on buff to the whole party;
## the same buff never stacks. Pure logic: give it the class ids in the party and its size.

const BUFF_BY_CLASS := {
	&"barrow_knight": &"barrow_oath",
	&"ogham_seer": &"grove_blessing",
	&"stormcaller": &"charged_air",
}

const BUFF_NAMES := {
	&"barrow_oath": "Barrow Oath",
	&"grove_blessing": "Grove Blessing",
	&"charged_air": "Charged Air",
}


## The party buffs that are on, as buff ids (no repeats), for this party.
static func active(class_ids: Array, party_size: int, t: GroupRolesTuning) -> Array[StringName]:
	var list: Array[StringName] = []
	if t == null or party_size < t.party_buff_min_party_size:
		return list
	for c in class_ids:
		var b: StringName = BUFF_BY_CLASS.get(StringName(c), &"")
		if b != &"" and not (b in list):
			list.append(b)
	return list


## Multipliers for one party member from the active buffs.
static func multipliers(buffs: Array[StringName], t: GroupRolesTuning) -> Dictionary:
	var m := {"max_health": 1.0, "healing_taken": 1.0, "damage_dealt": 1.0}
	if t == null:
		return m
	if &"barrow_oath" in buffs:
		m["max_health"] = 1.0 + t.barrow_oath_max_health
	if &"grove_blessing" in buffs:
		m["healing_taken"] = 1.0 + t.grove_blessing_healing_taken
	if &"charged_air" in buffs:
		m["damage_dealt"] = 1.0 + t.charged_air_damage
	return m


## Class ids of the living-or-dead members of the "party" group (each Player and PartyBot).
static func party_classes(tree: SceneTree) -> Array:
	var list: Array = []
	for n in tree.get_nodes_in_group(&"party"):
		if n.has_method(&"party_class_id"):
			list.append(n.call(&"party_class_id"))
	return list
