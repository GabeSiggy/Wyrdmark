class_name NetCodec
extends RefCounted
## Packs player and enemy state into small arrays for sending, and back into dictionaries
## (online co-op spec, "What is sent"). Pure logic, unit tested in tests/run_tests.gd.

## Bit flags shared by both kinds of state.
const DEAD := 1
const MOVING := 2
const IN_COMBAT := 4
const ENGAGED := 8
const INTERRUPTIBLE := 16
const HIDDEN := 32
const FLAG_NAMES := {DEAD: "dead", MOVING: "moving", IN_COMBAT: "in_combat", ENGAGED: "engaged",
	INTERRUPTIBLE: "interruptible", HIDDEN: "hidden"}


static func pack_flags(s: Dictionary) -> int:
	var f := 0
	for bit: int in FLAG_NAMES:
		if s.get(FLAG_NAMES[bit], false):
			f |= bit
	return f


static func unpack_flags(f: int, into: Dictionary) -> void:
	for bit: int in FLAG_NAMES:
		into[FLAG_NAMES[bit]] = (f & bit) != 0


## Player state keys: pos, yaw, health, max_health, dead, moving, class_id, cast_name,
## cast_progress, carrying, auras (see NetAuraSet.to_snapshot), party_buffs (slotted buff passives).
static func encode_player(s: Dictionary) -> Array:
	var pos: Vector3 = s.get("pos", Vector3.ZERO)
	return [pos, float(s.get("yaw", 0.0)), float(s.get("health", 0.0)), float(s.get("max_health", 1.0)),
		pack_flags(s), String(s.get("class_id", "")), String(s.get("cast_name", "")),
		float(s.get("cast_progress", 0.0)), String(s.get("carrying", "")), s.get("auras", []),
		(s.get("party_buffs", []) as Array).map(func(id: Variant) -> String: return String(id)), int(s.get("crew", -1))]


static func decode_player(a: Array) -> Dictionary:
	var s := {"pos": a[0], "yaw": a[1], "health": a[2], "max_health": a[3],
		"class_id": StringName(a[5]), "cast_name": a[6], "cast_progress": a[7],
		"carrying": StringName(a[8]), "auras": a[9], "party_buffs": a[10]}
	if a.size() > 11 and int(a[11]) >= 0:
		s["crew"] = clampi(int(a[11]), 0, 3)
	unpack_flags(int(a[4]), s)
	return s


## Enemy state keys: id, pos, yaw, health, max_health, dead, in_combat, engaged, hidden,
## interruptible, phase, cast_name, cast_total, cast_remaining, auras.
static func encode_enemy(s: Dictionary) -> Array:
	var pos: Vector3 = s.get("pos", Vector3.ZERO)
	return [int(s.get("id", 0)), pos, float(s.get("yaw", 0.0)), float(s.get("health", 0.0)),
		float(s.get("max_health", 1.0)), pack_flags(s), int(s.get("phase", 1)),
		String(s.get("cast_name", "")), float(s.get("cast_total", 0.0)),
		float(s.get("cast_remaining", 0.0)), s.get("auras", [])]


static func decode_enemy(a: Array) -> Dictionary:
	var s := {"id": a[0], "pos": a[1], "yaw": a[2], "health": a[3], "max_health": a[4],
		"phase": a[6], "cast_name": a[7], "cast_total": a[8], "cast_remaining": a[9], "auras": a[10]}
	unpack_flags(int(a[5]), s)
	return s


## Party slot for a peer: the host is 0, then friends in the order of their peer ids.
static func party_index(peer_ids: Array, me: int) -> int:
	var sorted := peer_ids.duplicate()
	sorted.sort()
	return maxi(sorted.find(me), 0)


## Why a join request should be refused, or "" to let it in (spec N4, N5, N6).
static func refuse_reason(my_version: String, their_version: String, players_now: int, max_players: int, host_in_dungeon: bool) -> String:
	if their_version != my_version:
		return "Version mismatch: the host runs %s, you run %s. Update so both match." % [my_version, their_version]
	if players_now >= max_players:
		return "The party is full (%d players)." % max_players
	if host_in_dungeon:
		return "Your friend is in a dungeon. Join when they are back in town."
	return ""
