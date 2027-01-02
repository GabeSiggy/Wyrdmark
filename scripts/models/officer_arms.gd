extends SkeletonModifier3D
## Third-person presentation only. Keep the imported sword hand and the
## gameplay attack clock independent of the left arm's draw and recovery.
const Armory := preload("res://scripts/player/armory.gd")
static var pair: Array[ArrayMesh] = []
var blade: MeshInstance3D
var pistol: MeshInstance3D
var flash: MeshInstance3D
var elapsed := 2.0
var draw := 0.0
var draw_time := 0.0
var last_draw := 0.0
var plume: MeshInstance3D
var lean := Vector2.ZERO
var velocity := Vector2.ZERO
var draft := Vector2.ZERO
var down := false
const HEAD_SCALE := 1.20

func equip(rig: Skeleton3D, relic: int, effects: WeaponFx) -> void:
	plume = rig.find_child("ScarletPlume",true,false)
	if relic>=0:
		blade = rig.find_child("RelicWeapon",true,false)
		pistol = rig.find_child("RelicPistol",true,false)
	else:
		if pair.is_empty():
			pair.append(Armory.new().rapier())
			pair.append(Armory.new().pistol())
		blade = _mount(rig,"weapon","OfficerRapier",pair[0])
		pistol = _mount(rig,"hand_l","OfficerPistol",pair[1])

	# Preserve the three existing charge indicators on the rapier guard.
	for i in 3:
		var stone := MeshInstance3D.new()
		stone.mesh = CharacterModel.box(Vector3(.023,.022,.028))
		stone.position = Vector3((i-1)*.039,.133,-.015)
		var material := StandardMaterial3D.new()
		material.resource_name = "Slate%d"%(i+1)
		effects.take(material)
		stone.material_override = material
		blade.add_child(stone)
	flash = MeshInstance3D.new()
	var burst := SphereMesh.new()
	burst.radius = .058
	burst.height = .116
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(1.,.78,.28)
	light.emission_enabled = true
	light.emission = Color(1.,.34,.07)
	light.emission_energy_multiplier = 5.
	flash.mesh = burst
	flash.material_override = light
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.position = Vector3(0,.127,-.354)
	flash.visible = false
	pistol.add_child(flash)

func _mount(rig: Skeleton3D,bone: String,id: String,mesh: ArrayMesh) -> MeshInstance3D:
	var socket := BoneAttachment3D.new()
	rig.add_child(socket)
	socket.bone_name = bone
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = mesh
	socket.add_child(part)
	return part

func shoot() -> void:
	last_draw = draw
	elapsed = 0.

func _process_modification_with_delta(delta: float) -> void:
	var rig := get_skeleton()
	if not rig: return
	# Scale the whole head chain together. The modifier runs after the gaze
	# animation and before the beard springs, including on paused portraits.
	var head := rig.find_bone("head")
	rig.set_bone_pose_scale(head,rig.get_bone_pose_scale(head)*HEAD_SCALE)
	rig.set_bone_pose_position(head,rig.get_bone_pose_position(head)+Vector3.UP*.014)
	if delta<=0.0: return
	if plume:
		var dt := minf(delta,.04)
		velocity += ((draft-lean)*110.-velocity*14.)*dt
		lean += velocity*dt
		var pivot := Vector3(-.139,.089,-.071)
		var bend := Basis.from_euler(Vector3(lean.y,0,lean.x))
		plume.transform = Transform3D(bend,pivot-bend*pivot)
	if pistol:
		_weapons(rig,delta)
	# Read the final upper arms after both the imported swing and offhand reach.
	_follow_plate(rig,"l")
	_follow_plate(rig,"r")

func _follow_plate(rig: Skeleton3D, side: String) -> void:
	# Both bones start on the shoulder and have the chest as parent.
	# Follow elevation, not twist around the humerus or the wrist.
	var arm := rig.find_bone("upper_"+side)
	var plate := rig.find_bone("pauldron_"+side)
	var rest := rig.get_bone_rest(arm).basis.y.normalized()
	var direction := rig.get_bone_pose(arm).basis.y.normalized()
	var swing := Quaternion(rest,direction)
	var angle := swing.get_angle()
	var travel := minf(angle*.62,.97)
	var tilt := Quaternion.IDENTITY.slerp(swing,travel/maxf(angle,.001))
	var socket := rig.get_bone_rest(plate)
	rig.set_bone_pose_rotation(plate,tilt*socket.basis.get_rotation_quaternion())
	rig.set_bone_pose_position(plate,rig.get_bone_pose(arm).origin+Vector3.UP*(.044*travel))

func _weapons(rig: Skeleton3D, delta: float) -> void:
	var hip := rig.get_bone_global_pose(rig.find_bone("hips"))*rig.get_bone_global_rest(rig.find_bone("hips")).affine_inverse()
	var sword := rig.get_bone_global_pose(rig.find_bone("weapon"))
	# Slip free of the belt on arrival, then follow every imported swing.
	draw_time = minf(draw_time+delta,1.)
	var stowed := hip*Transform3D(Basis(Vector3.RIGHT,2.52),Vector3(.302,1.22,-.08))
	if draw_time<.68 and not down:
		var right := rig.find_bone("hand_r")
		var to_hand := sword.affine_inverse()*rig.get_bone_global_pose(right)
		var pull := smoothstep(.13,.68,draw_time)
		var goal := stowed.interpolate_with(sword,pull)
		goal.origin += Vector3(.14,.24,-.12)*sin(PI*pull)
		_reach(rig,rig.find_bone("upper_r"),rig.find_bone("fore_r"),right,goal*to_hand,1.-smoothstep(.48,.68,draw_time))
		var held := rig.get_bone_global_pose(rig.find_bone("weapon"))
		blade.transform = (held.affine_inverse()*stowed).interpolate_with(Transform3D.IDENTITY,smoothstep(.04,.18,draw_time))
	else:
		blade.transform = Transform3D.IDENTITY
	elapsed += delta
	var lift := smoothstep(.035,.25,elapsed)
	draw = lerpf(last_draw,1.,lift)*(1.-smoothstep(.65,1.12,elapsed))
	var recoil := smoothstep(.25,.305,elapsed)*(1.-smoothstep(.305,.49,elapsed))
	flash.visible = not down and elapsed>=.25 and elapsed<.312
	if flash.visible:
		flash.scale = Vector3(1.,1.,1.75)*(1.-smoothstep(.257,.32,elapsed))
	var holster := hip*Transform3D(Basis(Vector3.RIGHT,-1.74),Vector3(-.27,1.20,.05))
	var upper := rig.find_bone("upper_l")
	var fore := rig.find_bone("fore_l")
	var hand := rig.find_bone("hand_l")
	var grip := Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.UP*.092)
	var weight := maxf(smoothstep(0.,.08,elapsed),last_draw)*(1.-smoothstep(1.05,1.23,elapsed))
	if down:
		weight = 0.
		draw = 0.
	if weight>0.:
		var shoulder := rig.get_bone_global_pose(upper).origin
		var aim := Transform3D(Basis(Vector3.RIGHT,.23*recoil),shoulder+Vector3(-.042,.015+.054*recoil,-.675+.061*recoil))
		var target := holster.interpolate_with(aim,draw)*grip.affine_inverse()
		_reach(rig,upper,fore,hand,target,weight)
	var wrist := rig.get_bone_global_pose(hand)
	pistol.transform = (wrist.affine_inverse()*holster).interpolate_with(grip,smoothstep(0.,.18,draw))

func _reach(rig: Skeleton3D,upper: int,fore: int,hand: int,target: Transform3D,weight: float) -> void:
	var arm := rig.get_bone_global_pose(upper)
	var elbow := rig.get_bone_global_pose(fore)
	var wrist := rig.get_bone_global_pose(hand)
	var a := arm.origin.distance_to(elbow.origin)
	var b := elbow.origin.distance_to(wrist.origin)
	var offset := target.origin-arm.origin
	var axis := offset.normalized()
	var d := clampf(offset.length(),absf(a-b)+.001,a+b-.001)
	var along := (a*a-b*b+d*d)/(2.*d)
	var pole := Vector3(.68 if hand==rig.find_bone("hand_r") else -.68,-1.,.48).slide(axis).normalized()
	var bend := arm.origin+axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	for joint in [upper,fore]:
		var pose := rig.get_bone_global_pose(joint)
		var endpoint := bend if joint==upper else arm.origin+axis*d
		var spin := Quaternion(pose.basis.y.normalized(),(endpoint-pose.origin).normalized())
		pose.basis = Basis(Quaternion.IDENTITY.slerp(spin,weight))*pose.basis
		rig.set_bone_global_pose(joint,pose)
	wrist = rig.get_bone_global_pose(hand)
	wrist.basis = wrist.basis.slerp(target.basis,weight)
	rig.set_bone_global_pose(hand,wrist)
