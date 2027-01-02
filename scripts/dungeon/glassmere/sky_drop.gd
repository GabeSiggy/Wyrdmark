class_name SkyDrop
extends Node
## Reflections let go of the forest above and fall on those who stay too long in one clearing (LF20).

var life: ForestLife
## forest.clearing_at(point) -> the place's id, or "" when there is a roof or a boss.
var clearing_at: Callable
var _here := ""
var _stayed: float = 0.0


static func is_due(stayed: float, fighting: bool, needed: float) -> bool:
	return stayed >= needed and not fighting


func _process(delta: float) -> void:
	if not Net.is_authority():
		return
	var party := Party.alive(get_tree())
	if party.is_empty():
		return
	var at: String = clearing_at.call(party[0].global_position)
	if at == "" or at != _here or party[0].in_combat():
		_here = at
		_stayed = 0.0
		return
	_stayed += delta
	if is_due(_stayed, party[0].in_combat(), life.drop_after_seconds):
		_stayed = -life.drop_after_seconds * 2.0
		drop(party[0].global_position)


func drop(at: Vector3) -> Node3D:
	var parent := get_parent()
	var d := load("res://data/enemies/reflection.tres") as EnemyData
	var falling := ForestModel.new()
	falling.build(d)
	falling.process_mode = Node.PROCESS_MODE_DISABLED
	parent.add_child(falling)
	# Head down, as it stood up there.
	falling.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3.UP * 90.0)
	var tw := falling.create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.bind_node(self)
	tw.tween_property(falling, "global_position:y", at.y + 2.0, life.drop_warning_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Telegraph.circle(parent, at, life.drop_radius, life.drop_warning_seconds, _land.bind(falling, d))
	return falling


func _land(t: Telegraph, falling: Node3D, d: EnemyData) -> void:
	falling.queue_free()
	var at := t.global_position
	Fx.spray(get_parent(), at + Vector3.UP * 0.3, Color("cfe0dc"), 46, 6.0, true, 0.9)
	var hit := Party.in_telegraph(get_tree(), t)
	if hit.is_empty():
		return
	for p in hit:
		p.take_damage(life.drop_damage * Game.enemy_damage_scale(), &"physical", "A falling Reflection")
	var e := Enemy.from_data(d, true)
	get_parent().add_child(e)
	e.global_position = at + Vector3(1.2, 0.2, 0)
	e.spawn_position = e.global_position
	e.engage()
