class_name NessaFalcon
extends Node3D
## One of Nessa's birds (specs/glassmere/nessa.md NG7). It circles over you, hangs in the wind for a
## moment, and dives with the wind. A standing stone in its way stops it.

enum Doing { CIRCLE, HANG, DIVE, CLIMB, STUNNED, GONE }

var nessa: NessaOfTheGale
var prey: Player
var doing: Doing = Doing.CIRCLE
var left: float = 0.0
var dives: int = 1
## Where it comes from, in quarter turns away from the wind.
var quarter: int = 0
var joints: Dictionary = {}
var _from: Vector3
var _to: Vector3
var _gone: float = 0.0
var _hit: bool = false
var _round: float = randf() * TAU
var _beat: float = 0.0
var _body := Node3D.new()


static func send(p_nessa: NessaOfTheGale, p_prey: Player, p_dives: int, p_quarter: int, wait: float) -> NessaFalcon:
	var b := NessaFalcon.new()
	b.nessa = p_nessa
	b.prey = p_prey
	b.dives = p_dives
	b.quarter = p_quarter
	b.left = wait
	p_nessa.get_parent().add_child(b)
	b.global_position = p_nessa.global_position + Vector3.UP * 3.0
	p_nessa.track(b)
	return b


func _ready() -> void:
	add_child(_body)
	_body.scale = Vector3.ONE * 1.5
	ForestBodies.hang(_body, &"kite_crow", _joint)
	# Russet and cream, so nobody takes it for one of the forest's crows.
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(0.62, 0.3, 0.12, 0.6)
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = tint


func _joint(_id: StringName, parent: Node3D, at: Vector3, turn: Vector3 = Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	parent.add_child(j)
	j.position = at
	j.rotation_degrees = turn
	joints[_id] = j
	return j


func perch() -> Vector3:
	var way := nessa.wind.rotated(Vector3.UP, quarter * PI * 0.5)
	return prey.global_position - way * nessa.f("falcon_from") + Vector3.UP * 5.0


func fly(delta: float) -> void:
	left -= delta
	_beat += delta * (0.5 if doing == Doing.DIVE else 2.6)
	ForestBodies.flap(joints, _beat, 0.35 if doing == Doing.DIVE else (0.1 if doing == Doing.STUNNED else 1.0), 0.1 if doing == Doing.DIVE else 0.6)
	if prey == null or not is_instance_valid(prey) or prey.is_dead:
		doing = Doing.GONE if doing != Doing.STUNNED else doing
	match doing:
		Doing.CIRCLE:
			_round += delta * 1.9
			_go(prey.global_position + Vector3(cos(_round) * 6.0, 6.5, sin(_round) * 6.0), 15.0 * delta)
			if left <= 0.0:
				doing = Doing.HANG
				left = nessa.f("falcon_hang")
				Fx.sound(nessa.get_parent(), "nessa_falcon", global_position, 4.0)
		Doing.HANG:
			_go(perch(), 32.0 * delta)
			_look(prey.global_position)
			if fmod(left, 0.16) < delta:
				Fx.flash(nessa.get_parent(), global_position, Color(1.0, 0.7, 0.3), 3.0, 5.0, 0.14)
			if left <= 0.0:
				_start_dive()
		Doing.DIVE:
			_dive(delta)
		Doing.CLIMB:
			_go(prey.global_position - nessa.wind * 7.0 + Vector3.UP * 7.0, 17.0 * delta)
			if left <= 0.0:
				doing = Doing.HANG
				left = nessa.f("falcon_hang")
				Fx.sound(nessa.get_parent(), "nessa_falcon", global_position, 2.0)
		Doing.STUNNED:
			_body.rotation.z = lerp_angle(_body.rotation.z, 2.6, minf(1.0, delta * 9.0))
			if left <= 0.0:
				_body.rotation.z = 0.0
				doing = Doing.GONE
		Doing.GONE:
			global_position += (Vector3.UP * 9.0 + nessa.wind * 6.0) * delta
			if left < -3.0:
				nessa.birds.erase(self)
				queue_free()


func _start_dive() -> void:
	doing = Doing.DIVE
	dives -= 1
	_hit = false
	_gone = 0.0
	_from = global_position
	_to = prey.global_position + Vector3.UP * 1.0
	Fx.sound(nessa.get_parent(), "nessa_dart", global_position, 3.0)


func _dive(delta: float) -> void:
	var long := _from.distance_to(_to)
	var way := (_to - _from) / maxf(long, 0.01)
	# It pulls up again behind where you stood.
	var before := _gone
	_gone = minf(_gone + nessa.f("falcon_speed") * delta, long + 4.0)
	var at := _from + way * minf(_gone, long)
	if _gone > long:
		at += (way.slide(Vector3.UP).normalized() + Vector3.UP * 0.4) * (_gone - long)
	var stone := nessa.stone_between(_from + way * minf(before, long), at)
	if stone != Vector3.INF:
		_crash(stone, way)
		return
	global_position = at
	_look(at + way)
	for m in nessa.party():
		if not _hit and nessa._flat(at, m.global_position) < nessa.f("falcon_wide") and absf(at.y - m.global_position.y - 1.0) < 1.8:
			_hit = true
			m.take_damage(nessa.dmg(nessa.f("falcon_damage")), &"physical", "Falcon")
	if _gone >= long + 3.95:
		left = 1.3
		doing = Doing.CLIMB if dives > 0 and not _hit else Doing.GONE


func _crash(stone: Vector3, way: Vector3) -> void:
	doing = Doing.STUNNED
	left = nessa.f("falcon_stun")
	var out := way.slide(Vector3.UP).normalized()
	global_position = nessa._height(stone - out * (nessa.f("shelter_radius") + 0.9)) + Vector3.UP * 0.3
	Fx.spray(nessa.get_parent(), global_position + Vector3.UP * 1.5, Color("c88a4a"), 30, 7.0, true, 0.9)
	Fx.sound(nessa.get_parent(), "hit_physical", global_position, 2.0)
	nessa.falcon_fell(self)


func _go(to: Vector3, step: float) -> void:
	var was := global_position
	global_position = global_position.move_toward(to, step)
	if global_position.distance_to(was) > 0.01:
		_look(global_position + (global_position - was))


func _look(at: Vector3) -> void:
	var way := at - global_position
	if way.length() > 0.01 and absf(way.normalized().y) < 0.98:
		global_basis = Basis.looking_at(way.normalized())
