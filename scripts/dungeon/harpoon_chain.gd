class_name HarpoonChain
extends Node3D
## Draws Brannoc's chain between the two party members who have the "chained" aura (dungeon spec D9).
## Auras already reach every machine, so each one draws the chain by itself. It glows from red to
## green as the pair gets far enough apart to snap it.

## How far apart the pair must be, from the boss data.
var snap_distance: float = 15.0
var _line := ChainLine.new()


func _ready() -> void:
	add_child(_line)


## The chained pair, or an empty list.
static func pair(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	for p in Party.alive(tree):
		if p.auras.has(&"chained"):
			out.append(p)
	if out.size() != 2:
		out.clear()
	return out


func _process(_delta: float) -> void:
	var two := pair(get_tree())
	visible = not two.is_empty()
	if not visible:
		return
	var a := two[0].center()
	var b := two[1].center()
	var tight := clampf(a.distance_to(b) / snap_distance, 0.0, 1.0)
	_line.stretch(a, b, (1.0 - tight) * 0.8, Color(1.0, 0.25, 0.1).lerp(Color(0.4, 1.0, 0.4), tight * tight))
