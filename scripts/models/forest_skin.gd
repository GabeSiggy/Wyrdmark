class_name ForestSkin
extends Skeleton3D
## Bends an animal's skin after its joints, so skinned and jointed creatures are moved by the same code.

var joints: Array[Node3D] = []


func _init() -> void:
	# After whatever moves the joints this frame.
	process_priority = 20


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		follow()


func follow() -> void:
	for i in joints.size():
		set_bone_pose_position(i, joints[i].position)
		set_bone_pose_rotation(i, joints[i].quaternion)
