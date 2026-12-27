class_name PartyAwards
extends Resource
## The funny awards on the results screen (results-screen spec RS4, RS5). The list is
## data/dungeons/awards.tres. A new award on a number RunStats already counts is one more line there.

## In order of importance. Each: id (also its icon), title, stat (a RunStats key),
## best ("most" or "least"), at_least (the winner needs this much), text ("%s" is the number), and
## close: false for a number where everyone is near the winner anyway, so So Close skips it.
@export var awards: Array[Dictionary] = []
@export var most_shown: int = 3
@export var close_title: String = "So Close"
## "%s" is the text of the award they nearly won.
@export var close_text: String = "%s"
## How near to the winner's number counts as close, from 0 to 1.
@export var close_share: float = 0.25
@export var nothing_text: String = ""

static var _shared: PartyAwards


static func shared() -> PartyAwards:
	if _shared == null:
		_shared = load("res://data/dungeons/awards.tres")
	return _shared


## One list per player, in the order given. Each entry: {"id", "title", "text"}.
func give(players: Array[RunStats]) -> Array[Array]:
	var out: Array[Array] = []
	for p in players:
		out.append([])
	if players.size() < 2:
		return out
	for a in awards:
		for i in winners(a, players):
			if out[i].size() < most_shown:
				out[i].append({"id": a["id"], "title": a["title"], "text": line(a, players[i])})
	for i in players.size():
		if out[i].is_empty():
			out[i].append(_so_close(players, i))
	return out


## Who gets this award: every player with the best number, or nobody if all are equal.
static func winners(award: Dictionary, players: Array[RunStats]) -> Array[int]:
	var got: Array[int] = []
	var best := _best(award, players)
	if best < float(award.get("at_least", 0.0)):
		return got
	for i in players.size():
		if is_equal_approx(players[i].of(award["stat"]), best):
			got.append(i)
	if got.size() == players.size():
		got.clear()
	return got


static func _best(award: Dictionary, players: Array[RunStats]) -> float:
	var numbers := players.map(func(p: RunStats) -> float: return p.of(award["stat"]))
	return numbers.min() if award["best"] == "least" else numbers.max()


func _so_close(players: Array[RunStats], who: int) -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_share := close_share
	for a in awards:
		if not a.get("close", true) or winners(a, players).is_empty():
			continue
		var best := _best(a, players)
		var mine := players[who].of(a["stat"])
		var share := (best + 1.0) / (mine + 1.0) if a["best"] == "least" else mine / maxf(best, 1.0)
		if share > nearest_share:
			nearest_share = share
			nearest = a
	var text := nothing_text if nearest.is_empty() else close_text % line(nearest, players[who])
	return {"id": &"so_close", "title": close_title, "text": text}


static func line(award: Dictionary, p: RunStats) -> String:
	var text: String = award["text"]
	return text % number(award["stat"], p.of(award["stat"])) if text.contains("%s") else text


## A number the way the screen writes it: 12,345 or 1.2 km or 3:05.
static func number(stat: StringName, v: float) -> String:
	match stat:
		&"metres":
			return "%.1f km" % (v / 1000.0) if v >= 1000.0 else "%d m" % int(v)
		&"wet_seconds", &"rest_seconds":
			return "%d:%02d" % [int(v) / 60, int(v) % 60]
	var digits := str(int(round(v)))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(-3)
	return digits + out
