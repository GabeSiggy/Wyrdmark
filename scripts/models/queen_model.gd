class_name QueenModel
extends CharacterModel
## Queen Aerona, 20 m tall: robe, one bare foot, one raised hand, a face with nothing on it
## (specs/glassmere/queen.md). She bends at the waist, sinks into her robe, reaches with one arm, and her
## face never leaves you. Made by script, a stand-in until a finished model is there.

const ROBE := preload("res://assets/models/glassmere/queen_robe.res")
const TORSO := preload("res://assets/models/glassmere/queen_torso.res")
const ARM := preload("res://assets/models/glassmere/queen_arm.res")
const HEAD := preload("res://assets/models/glassmere/queen_head.res")
## The pieces are built 15.3 m tall.
const SIZE := 20.0 / 15.3
const WAIST := Vector3(0, 8.9, 0)
## How her arm is held in the pieces as built: from the shoulder to the fingertips along -Z.
const ARM_REST := Transform3D(Basis(Vector3(-0.8791, 0, -0.4766), Vector3(0.2556, 0.844, -0.4715), Vector3(0.4023, -0.5364, -0.742)), Vector3(-1.35, 12.0, 0.15))
const ARM_LONG := 5.6
const BELOW := 26.0

## Everything that moves hangs on this. The forest may hand over the giant in the sky instead.
var whole: Node3D
var torso: Node3D
var arm: Node3D
var neck: Node3D
## Who she looks at.
var watched: Node3D
## Time stands still for her too: in the last minute.
var still: bool = false
var _own: bool = true
## Each goes from where it is to where it should be: how far she bends, how deep she sinks, how high
## the free hand is raised, how far the arm has reached for `_to`.
var _bend := 0.0
var _bend_to := 0.0
var _sink := BELOW
var _sink_to := BELOW
var _raise := 0.0
var _raise_to := 0.0
var _reach := 0.0
var _reach_to := 0.0
var _to := Vector3.ZERO
var _quick := 1.5
var _bow := 0.0
var _bow_to := 0.0


func build() -> QueenModel:
	body_material = CharacterModel.mat(Color.WHITE)
	whole = figure(self, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * SIZE), Vector3.DOWN * BELOW))
	_take()
	whole.visible = false
	top = 20.5
	return self


func _take() -> void:
	torso = whole.get_node("Torso")
	arm = torso.get_node("Arm")
	neck = torso.get_node("Neck")


## The last stand is fought at the feet of the giant: from now on this model moves that one.
func adopt(giant: Node3D) -> void:
	whole.queue_free()
	whole = giant
	_own = false
	_take()
	for v in ["_bend", "_sink", "_raise", "_reach"]:
		set(v, 0.0)
		set(v + "_to", 0.0)


## All of her, facing +Z.
static func figure(parent: Node3D, at: Transform3D) -> Node3D:
	var made := Node3D.new()
	parent.add_child(made)
	made.transform = at
	_hang(ROBE, made)
	var torso := Node3D.new()
	torso.name = "Torso"
	made.add_child(torso)
	_hang(TORSO, torso)
	var arm := Node3D.new()
	arm.name = "Arm"
	torso.add_child(arm)
	arm.transform = ARM_REST
	_hang(ARM, arm)
	var neck := Node3D.new()
	neck.name = "Neck"
	neck.position = Vector3(0, 13.2, 0)
	torso.add_child(neck)
	_hang(HEAD, neck)
	# Bark that grew over her like armour: shoulders and waist.
	var s := Sculpt.new(21)
	s.stuff = Sculpt.Stuff.BARK
	for k in 30:
		var side := 1.0 if k % 2 == 0 else -1.0
		var i := k / 2
		var down := i / 15.0
		s.ball(Vector3(0.3 - down * 0.1, 0.07, 0.42 - down * 0.14), Vector3(side * (0.85 + down * 0.95), 12.5 - down * 1.1 + 0.06 * (i % 3), 0.34 * sin(i * 2.1)), s.vary(Color("33261d"), 0.25), 0.35, 2, Vector3(i * 31.0 - 40.0, i * 47.0, side * (-24.0 - down * 48.0)))
	for k in 26:
		var a := TAU * k / 26.0
		var out := Vector3(cos(a), 0, sin(a) * 0.82)
		var high := s.rng.randf_range(0.5, 1.5)
		s.tube([out * 0.84 + Vector3.UP * 8.7, out * 0.8 + Vector3.UP * (9.1 + high * 0.3), out * (0.86 + high * 0.1) + Vector3.UP * (9.2 + high)], 0.11, 0.015, s.vary(Color("33261d"), 0.25), 6)
	s.commit(torso)
	# The crown: thorn boughs that grow out of the back of her head and reach up.
	s = Sculpt.new(22)
	s.stuff = Sculpt.Stuff.BARK
	for thorn in 17:
		var turn := PI * (thorn / 16.0)
		var out := Vector3(cos(turn), 0, -0.35 - 0.3 * sin(turn))
		var high := 1.3 + 1.7 * sin(turn) + s.rng.randf_range(-0.35, 0.35)
		var root := Vector3(out.x * 0.62, 1.45 + 0.3 * sin(turn), out.z * 0.7)
		var bend := root + Vector3(out.x * 0.75, high * 0.42, out.z * 0.5)
		var tip := root + Vector3(out.x * (0.75 + high * 0.28), high, out.z * 0.35)
		s.tube([root, root.lerp(bend, 0.55) + Vector3(out.x * 0.16, 0, 0), bend, bend.lerp(tip, 0.55) + Vector3(out.x * 0.1, 0, 0), tip], 0.085, 0.01, s.vary(Color("2c211a"), 0.2), 7)
		for i in 5:
			var from := bend.lerp(tip, i / 5.0)
			var way := Vector3(s.rng.randf_range(-1, 1), s.rng.randf_range(0.1, 1), s.rng.randf_range(-0.7, 0.7)).normalized()
			s.tube([from, from + way * 0.2, from + way * s.rng.randf_range(0.3, 0.55) + Vector3.UP * 0.12], 0.032, 0.004, Color("2c211a"), 5)
	# Hair like wet roots, down over her back.
	for k in 46:
		var a := PI + PI * (k + 0.5) / 46.0
		var out := Vector3(cos(a), 0, sin(a) * 1.05)
		var long := s.rng.randf_range(3.2, 6.6)
		var sway := s.rng.randf_range(-0.25, 0.25)
		s.tube([Vector3(out.x * 0.35, 1.9, out.z * 0.3), Vector3(out.x * 0.74, 1.4, out.z * 0.76), Vector3(out.x * 0.78, 0.5, out.z * 0.84), Vector3(out.x * 1.0 + sway, -1.1, out.z * 1.25), Vector3(out.x * 1.05 + sway, 0.4 - long, out.z * 1.35 - 0.2)], 0.13, 0.02, s.vary(Color("15100e"), 0.3), 5)
	s.commit(neck)
	return made


static func _hang(mesh: Mesh, parent: Node3D) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	parent.add_child(shown)


## One arm of hers by itself, pointing down, fingertips at the origin: a hand from the sky. Pale: you can
## look through it, as time does.
static func hand(long: float, pale: float = 0.0) -> Node3D:
	var root := Node3D.new()
	var shown := MeshInstance3D.new()
	shown.mesh = ARM
	root.add_child(shown)
	var size := long / ARM_LONG
	shown.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * size), Vector3.UP * long)
	if pale > 0.0:
		shown.material_override = CharacterModel.see_through(Color("cfe6e2"), pale, 0.5)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


# ------------------------------------------------------------ how she moves

func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	_quick = info.get("speed", 1.5)
	match id:
		&"rise":
			whole.visible = true
			_sink_to = 0.0
		&"sunk":
			_sink = BELOW
			_sink_to = BELOW
			whole.visible = not _own
			_calm()
		&"raise":
			_raise_to = 1.0
		&"reach_up":
			_calm()
			_raise_to = 0.7
		&"reach":
			_to = info.get("at", _to)
			_raise_to = 0.0
			_reach_to = 1.0
			_bend_to = 0.95 if _own else 0.35
			if _own:
				_sink_to = 5.5
		&"kneel":
			_calm()
			_sink_to = 6.5 if _own else 0.0
			_bend_to = 0.35
			_bow_to = 0.7
		&"calm", &"melee_swing":
			_calm()
			_sink_to = 0.0
		_:
			return super.play_tell(id, info)
	return true


func _calm() -> void:
	_bend_to = 0.0
	_raise_to = 0.0
	_reach_to = 0.0
	_bow_to = 0.0


func cancel_tells() -> void:
	super.cancel_tells()
	play_tell(&"calm")


func fall_down() -> float:
	play_tell(&"kneel", {"speed": 0.5})
	return 9.0


func get_up() -> void:
	play_tell(&"calm")


func _process(delta: float) -> void:
	super._process(delta)
	if still or whole == null or not whole.visible:
		return
	var k := 1.0 - exp(-delta * 3.0 * _quick)
	_bend = lerpf(_bend, _bend_to, k)
	_raise = lerpf(_raise, _raise_to, k)
	_reach = lerpf(_reach, _reach_to, k)
	_bow = lerpf(_bow, _bow_to, k)
	_sink = move_toward(_sink, _sink_to, delta * 9.0 * _quick)
	var breath := sin(_time * 0.7)
	if _own:
		whole.position.y = -_sink
		whole.rotation = Vector3(0.012 * breath, PI, (0.035 * sin(_time * 1.9) * _walk) + 0.006 * breath)
	var tilt := Basis(Vector3.RIGHT, _bend + 0.015 * breath)
	torso.transform = Transform3D(tilt, WAIST - tilt * WAIST)
	# The arm: raised as on the poster, higher when she takes time, or down to the ground.
	var held := ARM_REST
	held.basis = Basis(Vector3.RIGHT, -0.4 * _raise + 0.02 * sin(_time * 0.9)) * held.basis
	arm.transform = held
	if _reach > 0.01:
		var shoulder := arm.global_position
		var way := _to - shoulder
		var size := arm.global_basis.get_scale().x
		var aimed := Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)
		aimed = Basis(aimed.x * size, aimed.y * size, aimed.z * clampf(way.length() / ARM_LONG, size * 0.8, size * 2.4))
		var from := arm.global_basis
		arm.global_basis = Basis(from.orthonormalized().slerp(aimed.orthonormalized(), _reach).scaled_local(from.get_scale().lerp(aimed.get_scale(), _reach)))
	_look(delta)


func _look(delta: float) -> void:
	if _bow > 0.05:
		neck.basis = neck.basis.slerp(Basis.from_euler(Vector3(_bow, 0, 0.25 * _bow)), minf(1.0, delta * 1.2))
		return
	if watched == null or not is_instance_valid(watched):
		return
	var to := (torso.global_transform.affine_inverse() * (watched.global_position + Vector3.UP) - neck.position).normalized()
	# Not further round than a neck goes.
	to.z = maxf(to.z, 0.15)
	neck.basis = neck.basis.orthonormalized().slerp(Basis.looking_at(-to.normalized(), Vector3.UP).orthonormalized(), minf(1.0, delta * 1.6))


func face() -> Vector3:
	return neck.global_transform * Vector3(0, 0.9, 0.9)
