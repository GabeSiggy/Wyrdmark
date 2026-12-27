class_name Threefold
extends RefCounted
## Who carries which curse in Fiachra's Threefold Death (Wispmire spec W10, party-size variants).
## Pure logic, so every party size can be unit tested.

const CORD := &"curse_cord"
const BLOW := &"curse_blow"
const DROWNING := &"curse_drowning"
const ALL: Array[StringName] = [CORD, BLOW, DROWNING]


## One entry per party member, in order: the curses they get. `cast` counts from 0.
## `order` lists the members' places, shuffled by the caller.
static func assign(cast: int, hard: bool, order: Array[int]) -> Array[Array]:
	var out: Array[Array] = []
	for i in order.size():
		out.append([])
	match order.size():
		0:
			pass
		1:
			out[0] = [CORD, DROWNING, BLOW] if hard else [CORD, DROWNING]
		2:
			# Shared Fate: every other cast splits the curses between the two.
			if cast % 2 == 1:
				out[order[0]] = [CORD, BLOW]
				out[order[1]] = [DROWNING]
			else:
				out[order[0]] = ALL.duplicate()
		3:
			out[order[0]] = ALL.duplicate()
		4:
			out[order[0]] = ALL.duplicate()
			out[order[1]] = [CORD]
		_:
			out[order[0]] = ALL.duplicate()
			out[order[1]] = ALL.duplicate()
	return out


## Up to two players can dash out of their own Cord. In a bigger party the others must cut it.
static func dash_breaks_cord(party_size: int) -> bool:
	return party_size <= 2
