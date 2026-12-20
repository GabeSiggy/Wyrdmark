class_name Party
extends RefCounted
## Helpers over the "party" group: your own Player plus a RemotePlayer copy of each friend
## (online co-op spec N14, N15, N19, N20). Offline the party is just you.


static func members(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	if tree == null:
		return out
	for n in tree.get_nodes_in_group(&"party"):
		var p := n as Player
		if p != null and p.is_inside_tree():
			out.append(p)
	return out


static func alive(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	for p in members(tree):
		if not p.is_dead:
			out.append(p)
	return out


## True when there is at least one member and every member is dead (a wipe, spec N20).
static func all_dead(list: Array[Player]) -> bool:
	if list.is_empty():
		return false
	for p in list:
		if not p.is_dead:
			return false
	return true


## The living member closest to `at` (flat distance), or null.
static func nearest_alive(tree: SceneTree, at: Vector3) -> Player:
	var best: Player = null
	var best_d := INF
	for p in alive(tree):
		var d := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
		if d < best_d:
			best_d = d
			best = p
	return best


## Living members standing inside a red ground warning when it goes off.
static func in_telegraph(tree: SceneTree, t: Telegraph) -> Array[Player]:
	var out: Array[Player] = []
	for p in alive(tree):
		if t.contains(p.global_position):
			out.append(p)
	return out


## Living members within `radius` metres (flat) of `at`.
static func within(tree: SceneTree, at: Vector3, radius: float) -> Array[Player]:
	var out: Array[Player] = []
	for p in alive(tree):
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= radius:
			out.append(p)
	return out
