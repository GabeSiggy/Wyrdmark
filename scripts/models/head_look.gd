class_name HeadLook
extends SkeletonModifier3D
## Turns a hero's head, neck and a little of the chest towards what they are looking at (models spec V47).
## With nothing to look at, the eyes wander to a new spot every few seconds, so a hero at rest looks
## like someone who is paying attention. Runs after the animation and on top of it.

## Bone and its share of the turn.
const SHARES: Dictionary[String, float] = {"chest": 0.14, "neck": 0.34, "head": 0.52}
## The furthest a head turns, in radians: to the side, and up or down.
const REACH := Vector2(1.05, 0.45)
## Further behind than this and the head gives up, so it doesn't snap from one shoulder to the other.
const GIVE_UP := 2.2
## How fast the head turns towards something, and how fast it wanders.
const QUICK := 9.0
const LAZY := 3.2
const EYE_HEIGHT := 1.7

## What to look at, in the world. Null means nothing.
var target: Node3D
## How high on the target to look, in metres.
var target_height: float = 1.4
## 0 to 1. A gesture that moves the head itself turns this down.
var amount: float = 1.0
## True while the hero may look around by themselves.
var wander: bool = true

var _look: Vector2 = Vector2.ZERO
var _speed: Vector2 = Vector2.ZERO
var _spot: Vector2 = Vector2.ZERO
var _next_spot: float = 2.0
var _weight: float = 1.0
var _shoulders := Vector2.ZERO
var _neck := Vector2.ZERO


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or delta <= 0.0:
		return
	var goal := Vector2.ZERO
	var pace := LAZY
	if is_instance_valid(target) and target.is_inside_tree():
		var at := skeleton.to_local(target.global_position + Vector3.UP * target_height) - Vector3(0, EYE_HEIGHT, 0)
		# The model looks along -Z. Left is positive.
		var side := atan2(-at.x, -at.z)
		if absf(side) < GIVE_UP:
			goal = Vector2(clampf(side, -REACH.x, REACH.x), clampf(atan2(at.y, Vector2(at.x, at.z).length()), -REACH.y, REACH.y))
			pace = QUICK
	elif wander:
		_next_spot -= delta
		if _next_spot <= 0.0:
			_next_spot = randf_range(1.6, 5.0)
			_spot = Vector2(randfn(0.0, 0.16), randfn(-0.02, 0.05)) if randf() < 0.7 else Vector2.ZERO
		goal = _spot
	# A spring that doesn't swing past its goal.
	var push := (goal - _look) * pace * pace - _speed * 2.0 * pace
	_speed += push * minf(delta, 0.05)
	_look += _speed * minf(delta, 0.05)
	_weight = move_toward(_weight, amount, delta * 2.5)
	var turn := _look * smoothstep(0.0, 1.0, _weight)
	# The gaze leads, the upper spine settles last. Exponential easing keeps
	# the delay independent of frame rate, including when returning to rest.
	_neck = _neck.lerp(turn,1.0-exp(-delta*14.0))
	_shoulders = _shoulders.lerp(_neck,1.0-exp(-delta*8.0))
	if maxf(turn.length(),maxf(_shoulders.length(),_neck.length())) < 0.001:
		return
	for bone: String in SHARES:
		var i := skeleton.find_bone(bone)
		var pose := skeleton.get_bone_global_pose(i)
		var share := SHARES[bone]
		var aim := _shoulders if bone=="chest" else (_neck if bone=="neck" else turn)
		var spin := Basis(Vector3.UP, aim.x * share) * Basis(Vector3.RIGHT, aim.y * share)
		pose.basis = spin * pose.basis
		skeleton.set_bone_global_pose(i, pose)
