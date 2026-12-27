class_name Party
extends RefCounted
## Helpers over the "party" group: your own Player plus a RemotePlayer copy of each friend
## (online co-op spec N14, N15, N19, N20). Offline the party is just you.


## On a drowned player while the Raftman's rope is on its way: they will be back, so it isn't a wipe.
const ROPE_COMING := &"rope_coming"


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


## The entry of a by-party-size list for this size: index 0 is one player. Bigger parties than the
## list knows use its last entry.
static func by_size(list: Array, size: int) -> Variant:
	return list[clampi(size, 1, list.size()) - 1]


## True when there is at least one member and every member is dead (a wipe, spec N20).
static func all_dead(list: Array[Player]) -> bool:
	if list.is_empty():
		return false
	for p in list:
		if not p.is_dead or p.auras.has(ROPE_COMING):
			return false
	return true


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
