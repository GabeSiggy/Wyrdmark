class_name RunResults
extends RefCounted
## One finished dungeon run, as the results screen shows it (results-screen spec RS2, RS8, RS10).
## The last one stays until the next clear, so the group can look again in town.

signal changed

static var last: RunResults = null
## Numbers that arrived before this machine finished the same run: peer id -> [run seed, RunStats].
static var _early: Dictionary = {}

var run_seed: int = 0
var dungeon: String = ""
var difficulty: String = ""
var time: String = ""
var deaths: int = 0
var assisted: bool = false
## BBCode lines about the Mark (mark ladder L17), empty on Normal.
var mark_lines: Array[String] = []
## Each: {"name", "how", "state"} where state is &"done", &"failed" or &"n/a".
var feats: Array[Dictionary] = []
var feats_done: int = 0
var luck: float = 0.0
## BBCode lines.
var loot: Array[String] = []
var unlocks: Array[String] = []
## Each: {"peer", "name", "class_id", "stats": RunStats, or null until it arrives}. You come first.
var players: Array[Dictionary] = []


## Makes this the run the results screen shows.
func publish() -> void:
	last = self
	for peer: int in _early:
		if _early[peer][0] == run_seed:
			_set_stats(peer, _early[peer][1])
	_early.clear()


func add_player(peer: int, player_name: String, class_id: StringName, stats: RunStats = null) -> void:
	players.append({"peer": peer, "name": player_name, "class_id": class_id, "stats": stats})


## A friend's numbers came in. They may be quicker than our own last screen.
static func receive(peer: int, for_seed: int, stats: RunStats) -> void:
	if last != null and last.run_seed == for_seed:
		last._set_stats(peer, stats)
	else:
		_early[peer] = [for_seed, stats]


func _set_stats(peer: int, stats: RunStats) -> void:
	for p in players:
		if p["peer"] == peer:
			p["stats"] = stats
			changed.emit()


## Someone left before their numbers came: stop waiting for them.
func keep_only(peers: Array) -> void:
	var before := players.size()
	players = players.filter(func(p: Dictionary) -> bool: return p["stats"] != null or p["peer"] in peers)
	if players.size() != before:
		changed.emit()


func waiting() -> bool:
	return players.any(func(p: Dictionary) -> bool: return p["stats"] == null)


## One list of awards per player, all empty while someone's numbers are missing.
func awards() -> Array[Array]:
	var all: Array[RunStats] = []
	if waiting():
		var none: Array[Array] = []
		for p in players:
			none.append([])
		return none
	for p in players:
		all.append(p["stats"])
	return PartyAwards.shared().give(all)
