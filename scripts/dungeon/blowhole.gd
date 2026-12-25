class_name Blowhole
extends Node3D
## A hole in the reef where the sea bursts out (dungeon spec D45). A blue ring warns you first.
## It hurts, knocks away and Soaks players, and Soaks enemies, so fighting beside one can pay off.

var data: DungeonData
var _timer: float = 0.0
var _spray: Node3D
var _spray_time: float = 0.0


func _ready() -> void:
	data = Game.dungeon_data()
	# Each hole has its own rhythm.
	_timer = fposmod(global_position.x * 1.7 + global_position.z * 0.9, data.blowhole_interval)
	_spray = Node3D.new()
	add_child(_spray)
	var s := Sculpt.new(7)
	s.layer = Sculpt.Layer.GLOW
	for i in 7:
		var a := TAU * i / 7.0
		var out := 0.25 if i % 2 == 0 else 0.7
		s.tube([Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), Vector3(cos(a) * out, 3.6 - out, sin(a) * out), Vector3(cos(a) * out * 2.6, 5.6 - out * 2.0, sin(a) * out * 2.6)], 0.42, 0.06, Color(0.75, 0.92, 1.0).darkened(0.25 * (i % 2)), 5)
	s.commit(_spray, 0.0, 0.9, false)
	_spray.visible = false


func _process(delta: float) -> void:
	if _spray_time > 0.0:
		_spray_time -= delta
		var t := 1.0 - clampf(_spray_time / 0.9, 0.0, 1.0)
		_spray.scale = Vector3(1.0, maxf(sin(t * PI), 0.02) * 1.15, 1.0)
		_spray.visible = _spray_time > 0.0
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = data.blowhole_interval
	if Party.within(get_tree(), global_position, data.blowhole_wake_radius).is_empty():
		return
	# Friends see the host's warning ring. Everyone's own copy plays the splash in step with it.
	if Net.is_authority():
		Telegraph.circle(get_parent(), global_position, data.blowhole_radius, data.blowhole_warning, burst, Color(0.3, 0.6, 1.0))
	get_tree().create_timer(data.blowhole_warning).timeout.connect(_show_spray)


func _show_spray() -> void:
	_spray_time = 0.9


func burst(tg: Telegraph) -> void:
	for p in Party.in_telegraph(get_tree(), tg):
		p.take_damage(data.blowhole_damage * Game.enemy_damage_scale(), &"water", "Blowhole")
		p.knockback(global_position, data.blowhole_knockback)
		p.apply_soaked(data.blowhole_soak_seconds)
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and tg.contains(e.global_position):
			e.apply_soaked(data.blowhole_soak_seconds)
