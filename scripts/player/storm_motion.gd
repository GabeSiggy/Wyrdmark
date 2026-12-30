extends RefCounted
## The cast clock owns the draw. Only successful use commits the throw.
const Arm := preload("res://scripts/player/view_arm.gd")
var lift := 0.0
var elapsed := 1.0
var thrust := 0.0


func release() -> void:
	elapsed = 0.0


func pose(grip: Node3D, left: Arm, combat: ClassCombat, field: float, delta: float) -> void:
	var charging := combat.casting != null and combat.casting.id == &"lightning_bolt"
	var scale_xy := Vector3(field,field,1)
	if charging:
		var phase := 1.0-combat.cast_remaining/maxf(0.001,combat.cast_total)
		lift = 0.52*smoothstep(0,0.36,phase)+0.48*smoothstep(0.36,0.98,phase)
		elapsed = 1.0
	elif elapsed >= 0.16:
		lift = move_toward(lift,0.0,delta*3.8)
	thrust = smoothstep(0,0.13,elapsed)*(1.0-smoothstep(0.16,0.64,elapsed))
	var draw := lift*(1.0-thrust)
	var amount := draw+thrust
	left.visible = amount > 0.01
	if left.visible:
		var sweep := sin(draw*PI)*(1.0-thrust)
		var at := Vector3(0.32,-0.22,-0.51)+Vector3(0.032,0.065,-0.04)*draw
		at += Vector3(-0.045,0.115,-0.27)*thrust+Vector3(-0.032,-0.032,0)*sweep
		var angle := Vector3(-50,-12,-5)+Vector3(-13,-8,-17)*draw
		angle += Vector3(-27,-4,10)*thrust+Vector3(-10,6,10)*sweep
		var blend := smoothstep(0,0.25,amount)
		grip.position = grip.position.lerp(at*scale_xy,blend)
		grip.rotation_degrees = grip.rotation_degrees.lerp(angle,blend)
		var hand := Vector3(-0.39,-0.45,-0.43).lerp(Vector3(-0.24,-0.105,-0.5),smoothstep(0,0.65,amount))
		hand += Vector3(0.115,0.046,-0.25)*thrust
		left.position = hand*scale_xy
		left.basis = Basis.from_euler(Vector3(-0.25,0.16,0.62+0.32*thrust))*Basis.from_scale(Vector3(-1,1,1))
		var inv := left.transform.affine_inverse()
		left.solve(inv*(Vector3(-0.54,-0.48,-0.18)*scale_xy),inv*Vector3(-0.3,-0.25,0),1.08-0.32*draw+0.12*thrust)
	elapsed = minf(1.0,elapsed+delta)
