extends RefCounted
## FP4. The live cast supplies the windup. Only ability_used commits a throw.
var lift := 0.0
var elapsed := 1.0


func release() -> void:
	elapsed = 0.0


func pose(grip: Node3D, combat: ClassCombat, field: float, delta: float) -> void:
	var charging := combat.casting != null and combat.casting.id == &"lightning_bolt"
	var scale_xy := Vector3(field, field, 1)
	if charging:
		var phase := 1.0 - combat.cast_remaining / maxf(0.001, combat.cast_total)
		lift = 0.42 * smoothstep(0.0,0.28,phase) + 0.58 * smoothstep(0.28,0.91,phase)
		elapsed = 1.0
	else:
		lift = move_toward(lift,0.0,delta * 4.0)
	var push := smoothstep(0.0,0.11,elapsed)
	var recover := smoothstep(0.13,0.54,elapsed)
	var thrust := push * (1.0-recover)
	var draw := lift * (1.0-thrust)
	if draw + thrust > 0:
		var rest := Vector3(0.32,-0.22,-0.51)
		var at := rest + Vector3(-0.065,0.078,0.045)*draw + Vector3(-0.03,0.11,-0.28)*thrust
		var angle := Vector3(-50,-12,-5) + Vector3(-7,2,-9)*draw + Vector3(-29,4,10)*thrust
		var blend := maxf(smoothstep(0,0.18,draw),thrust)
		grip.position = grip.position.lerp(at * scale_xy,blend)
		grip.rotation_degrees = grip.rotation_degrees.lerp(angle,blend)
	elapsed = minf(1.0,elapsed+delta)
