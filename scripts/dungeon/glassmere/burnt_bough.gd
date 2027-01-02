class_name BurntBough
extends Node3D
## A branch of the Hollow Kiln that fell (specs/glassmere/kiln.md HK5). It burns for a while. Then it is
## black and heavy, and whoever holds on to it is not pulled in when the Kiln breathes.

static var _log: ArrayMesh
var burning: float = 10.0
var holds: float = 3.0
## Lets you see where to stand while the Kiln breathes in.
var wanted: bool = false:
	set(on):
		wanted = on and burning <= 0.0
		_ring.visible = wanted
var _fire: Node3D
var _ring := MeshInstance3D.new()


static func make(parent: Node, at: Vector3, seconds: float, p_holds: float) -> BurntBough:
	var b := BurntBough.new()
	b.burning = seconds
	b.holds = p_holds
	parent.add_child(b)
	b.global_position = at
	b.rotation.y = randf() * TAU
	return b


func _ready() -> void:
	if _log == null:
		var s := Sculpt.new(55)
		s.stuff = Sculpt.Stuff.BARK
		s.tube([Vector3(-2.3, 0.35, 0.2), Vector3(-0.8, 0.5, -0.1), Vector3(0.9, 0.45, 0.1), Vector3(2.4, 0.5, -0.3)], 0.52, 0.3, Color("1d1613"), 10)
		for k in 6:
			var from := Vector3(-1.6 + k * 0.7, 0.5, 0)
			s.tube([from, from + Vector3(0.3, 0.7, 0.5 * (1 if k % 2 else -1)), from + Vector3(0.5, 1.2 + 0.2 * (k % 3), 0.9 * (1 if k % 2 else -1))], 0.17, 0.03, Color("17110e"), 6)
		_log = s.mesh()
	var shown := MeshInstance3D.new()
	shown.mesh = _log
	add_child(shown)
	_fire = LeafFloor.flames(self, false)
	_fire.scale = Vector3.ONE * 1.3
	_fire.position.y = 0.3
	_ring.mesh = CharacterModel.ring(holds - 0.12, holds)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 1.0, 0.7)
	_ring.material_override = m
	_ring.position.y = 0.12
	_ring.visible = false
	add_child(_ring)


func _process(delta: float) -> void:
	if burning > 0.0:
		burning -= delta
		_fire.visible = burning > 0.0


func covers(at: Vector3) -> bool:
	return burning <= 0.0 and Vector2(at.x - global_position.x, at.z - global_position.z).length() < holds


func burns(at: Vector3, far: float) -> bool:
	return burning > 0.0 and Vector2(at.x - global_position.x, at.z - global_position.z).length() < far
