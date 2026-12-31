extends Node3D
## FP5. Skin in grip space. Imported bind transforms retain Blender's bone rolls.
const ARM := preload("res://assets/models/view_arm.glb")
const SLEEVE := preload("res://assets/models/storm_arm.glb")
var storm_sleeve := false
var bones: Skeleton3D
var socket: BoneAttachment3D
var elbow := Vector3.ZERO
var wrist := Vector3.ZERO
var forearm := -1
var shoulder := -1
var hand := -1
var digits: Array[int] = []


func _ready() -> void:
	var skin := (SLEEVE if storm_sleeve else ARM).instantiate()
	add_child(skin)
	bones = skin.find_child("*Skeleton*",true,false) as Skeleton3D
	for mesh in skin.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.extra_cull_margin = 2.0
	forearm = bones.find_bone("Elbow")
	shoulder = bones.find_bone("Shoulder")
	hand = bones.find_bone("Wrist")
	wrist = bones.get_bone_global_rest(hand).origin
	socket = BoneAttachment3D.new()
	bones.add_child(socket)
	socket.bone_name = "Socket"
	for i in 5:
		for j in 3:
			digits.append(bones.find_bone("Digit%d_%d" % [i,j]))


func equip(item: Node3D) -> void:
	var local := item.transform
	item.reparent(socket,false)
	item.transform = bones.get_bone_global_rest(bones.find_bone("Socket")).affine_inverse() * local


func solve(pole: Vector3, shoulder_at: Vector3, spread: float = 0.0) -> void:
	# Limit wrist bend toward the haft. The cuff must stay outside the pommel sweep.
	var axis := (pole-wrist).normalized()
	axis.x = maxf(axis.x,0.30)
	axis.y = clampf(axis.y,-0.57,0.57)
	axis = axis.normalized()
	elbow = wrist + axis*0.336
	var upper := (shoulder_at-elbow).normalized()
	var root := elbow + upper*0.33
	_pose(shoulder,root,upper)
	_pose(forearm,elbow,axis)
	bones.set_bone_global_pose(hand,bones.get_bone_global_rest(hand))
	if spread > 0:
		for k in digits.size():
			var id := digits[k]
			var rest := bones.get_bone_rest(id)
			var parent := bones.get_bone_global_rest(bones.get_bone_parent(id)).basis
			var finger := floori(k/3.0)
			var opening := [0.69,1.14,1.06][k%3] as float
			var turn := Basis(Vector3.UP,(opening if finger < 4 else -0.26)*spread)
			if k%3 == 0:
				turn = Basis(Vector3.BACK,(finger-1.5)*0.19*spread)*turn
			bones.set_bone_pose_rotation(id,(parent.inverse()*turn*parent*rest.basis).get_rotation_quaternion())


func _pose(id: int, origin: Vector3, direction: Vector3) -> void:
	var turn := Basis(Quaternion(Vector3.RIGHT,direction))
	bones.set_bone_global_pose(id,Transform3D(turn*bones.get_bone_global_rest(id).basis,origin))
