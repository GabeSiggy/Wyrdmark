extends RefCounted
## How Stephen's Reiver holds his gun, or two, in first person (specs/stephens-reiver SR14).
## Looks only: where a shot goes is decided by the crosshair.
const ViewArm := preload("res://scripts/player/view_arm.gd")
## Metres and radians at rest, and looking through the stone.
const HIP := Vector3(0.235, -0.3, -0.5)
const AIM := Vector3(0.0, -0.2, -0.42)

var two := false
var kick := 0.0
var cut := 1.0
var side := 1.0


## Shot: the gun jumps. `swing` is 0 to 2 for a cut with one of two guns, -1 for a shot.
func fired(swing: int) -> void:
	if swing < 0:
		kick = 1.0
	else:
		cut = 0.0
		side = 1.0 if swing % 2 == 0 else -1.0


func pose(grip: Node3D, arm: ViewArm, free: ViewArm, sight: float, field: float, delta: float) -> void:
	kick = move_toward(kick, 0.0, delta * 3.2)
	cut = move_toward(cut, 1.0, delta * 3.4)
	var jump := kick * kick
	var swing := sin(PI * cut)
	if two:
		_hand(grip, 1.0, jump, swing if side > 0.0 else 0.0, field)
		_hand(free, -1.0, jump, swing if side < 0.0 else 0.0, field)
		_bend(arm, grip.transform, 1.0, field)
		_bend(free, free.transform, -1.0, field)
		return
	var at := HIP.lerp(AIM, sight)
	grip.position = Vector3(at.x * field, (at.y + jump * 0.03) * field, at.z + jump * 0.11)
	grip.basis = Basis.from_euler(Vector3(0.03 + jump * 0.16, lerpf(0.1, 0.0, sight), lerpf(-0.06, 0.0, sight)))
	_bend(arm, grip.transform, 1.0, field)
	# The other hand lies under the wood, its fist along the barrel.
	var along := Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, 0.5)
	free.transform = grip.transform * Transform3D(along * Basis.from_scale(Vector3(-1, 1, 1)), Vector3(0, 0.06, -0.36))
	_bend(free, free.transform, -1.0, field)


func _hand(held: Node3D, way: float, jump: float, swing: float, field: float) -> void:
	held.position = Vector3(way * (0.3 - swing * 0.34) * field, (-0.3 + jump * 0.05 + swing * 0.12) * field, -0.52 + jump * 0.09 - swing * 0.16)
	held.basis = Basis.from_euler(Vector3(0.07 + jump * 0.3, way * (0.1 + swing * 0.9), way * (-0.08 + swing * 0.9))) * Basis.from_scale(Vector3(way, 1, 1))


func _bend(arm: ViewArm, at: Transform3D, way: float, field: float) -> void:
	var inv := at.affine_inverse()
	arm.solve(inv * Vector3(way * 0.5 * field, -0.55 * field, -0.15), inv * Vector3(way * 0.5 * field, -0.56 * field, 0.03))
