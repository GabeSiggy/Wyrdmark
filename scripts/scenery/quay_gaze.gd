extends SkeletonModifier3D
## Apply the shared cue after each body has taken its own work pose.
var focus: Camera3D
var weight := 0.0
var yaw := 0.0
var pitch := 0.0
var joints: Array[int] = []
const SHARES := [0.22,0.31,0.47]

func _ready() -> void:
	for bone in ["chest","neck","head"]:
		joints.append(get_skeleton().find_bone(bone))

func _process_modification_with_delta(_delta: float) -> void:
	if weight<=0 or not is_instance_valid(focus) or -1 in joints:
		return
	var rig := get_skeleton()
	var at := rig.to_local(focus.global_position)-rig.get_bone_global_pose(joints[2]).origin
	var angle := atan2(-at.x,-at.z)
	if absf(angle)>2.9:
		angle = signf(yaw if yaw!=0.0 else angle)*2.9
	yaw = clampf(angle,-1.38,1.38)
	pitch = clampf(atan2(at.y,Vector2(at.x,at.z).length()),-0.42,0.5)
	for i in joints.size():
		var pose := rig.get_bone_global_pose(joints[i])
		var amount: float = SHARES[i]*weight
		pose.basis = Basis(Vector3.UP,yaw*amount)*Basis(Vector3.RIGHT,pitch*amount)*pose.basis
		# Cancel the nod remaining in a reading or weighing pose at full attention.
		if i==2:
			var forward := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
			var rest := rig.get_bone_global_rest(joints[i]).basis
			pose.basis = pose.basis.slerp(forward*rest,weight)
		rig.set_bone_global_pose(joints[i],pose)
