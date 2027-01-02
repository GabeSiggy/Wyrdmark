class_name MareStone
extends StaticBody3D
## One of the standing stones in Dorcha's room. Steer her into it and it breaks (specs/wispmire-hollow/dorcha.md).

const WIDE := 0.9
var standing: bool = true
var _shown: Node3D
var _shape: CollisionShape3D


static func put(parent: Node, at: Vector3, which: int) -> MareStone:
	var m := MareStone.new()
	m.collision_layer = EnemyBase.LAYER_WORLD
	m.collision_mask = 0
	m._shape = CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = WIDE
	round_.height = 5.0
	m._shape.shape = round_
	m._shape.position.y = 2.0
	m.add_child(m._shape)
	m._shown = Node3D.new()
	m.add_child(m._shown)
	var s := Sculpt.new(40 + which)
	Props.standing_stone(s, Vector3(0, -0.5, 0), 4.2 + (which % 3) * 0.5, 1.6, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.4).darkened(0.3), "ogham", WispmireScenery.TRUE_WISP, which * 47.0, Vector2(which % 5 - 2, 2 - which % 4))
	s.commit(m._shown, 0.3)
	parent.add_child(m)
	m.global_position = at
	return m


func break_up() -> void:
	if not standing:
		return
	standing = false
	_shape.set_deferred("disabled", true)
	Fx.sound(get_parent(), "boulder", global_position + Vector3.UP, 4.0)
	Fx.spray(get_parent(), global_position + Vector3.UP * 1.6, WispmireScenery.STONE, 50, 11.0, true, 1.0)
	create_tween().tween_property(_shown, "position:y", -4.4, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


func raise() -> void:
	standing = true
	_shape.set_deferred("disabled", false)
	_shown.position.y = 0.0
