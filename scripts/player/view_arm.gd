extends Node3D
## FP5. Skin in grip space. Imported bind transforms retain Blender's bone rolls.
const SKINS := {
	&"barrow_knight": preload("res://assets/models/view_arm.glb"),
	&"stormcaller": preload("res://assets/models/storm_arm.glb"),
	&"ogham_seer": preload("res://assets/models/seer_arm.glb"),
	&"wreck_captain": preload("res://assets/models/captain_arm.glb"),
	&"grief_binder": preload("res://assets/models/binder_arm.glb")
}
var style: StringName = &"barrow_knight"
const CaptainFinish := preload("res://scripts/player/captain_finish.gd")
const CAPTAIN := {"Tar":"CaptainGlove","Boot leather":"CaptainCuff","Salvage":"CaptainBrass","Hemp":"CaptainHemp"}
const FINISH := {
	"Blued steel":"BluePlate", "Pewter":"Metal", "Silver":"BrightSilver", "Bronze":"OldGold",
	"Rose gold":"Crown", "Old gold":"OldGold", "Salvage":"Crown", "Inlay":"BrightSilver",
	"Slate linen":"FineLinen", "Sailcloth":"FineLinen", "Lichen wool":"MossWool", "Velvet":"Main",
	"Hide":"Saddle", "Oxblood":"Saddle", "Weathered leather":"Saddle", "Binding":"FineLinen",
	"Buckskin":"Suede", "Myrtle":"MossWool",
	"Hemp":"Rope", "Brocade":"Trim", "Antler":"Bone"
}
var bones: Skeleton3D
var socket: BoneAttachment3D
var elbow := Vector3.ZERO
var limit_flex := false
var wrist := Vector3.ZERO
var forearm := -1
var shoulder := -1
var hand := -1
var digits: Array[int] = []
var sleeve: MeshInstance3D
var fittings: MeshInstance3D
static var bracers := {}


# Metres along the forearm from the Blender grip origin (tools/blender/eye_arm.py).
func _bracer() -> ArrayMesh:
	if bracers.has(style):
		return bracers[style]
	var s := CaptainFinish.standard(701,4)
	var steel := Color(.45,.51,.57,2+CaptainFinish.HONED)
	var gold := Color(.74,.49,.25,2+CaptainFinish.BRASS)
	var blue := Color(.13,.19,.24,2+CaptainFinish.BLUED)
	for i in 8:
		var a := TAU*i/8
		var n := Vector3(0,cos(a),sin(a))
		var tangent := Vector3.RIGHT.cross(n)
		match style:
			&"barrow_knight":
				# Fluted ribs, capped in alternating brass and silver studs.
				var start := Vector3.RIGHT*.137+n*.059
				var end := Vector3.RIGHT*.205+n*.071
				s.tube([start,start.lerp(end,.6)+n*.004,end],.005,.003,blue,8)
				s.ball(Vector3.ONE*.0045,end,gold if i%2==0 else steel)
			&"wreck_captain":
				# Cross stitches between the two existing turns of rope.
				var p := Vector3.RIGHT*.212+n*.069
				for side: float in [-1,1]:
					var d := Vector3.RIGHT*.010+tangent*.007*side
					s.tube([p-d-n*.003,p+n*.003,p+d],.0017,.0017,gold,6)
			&"stormcaller":
				var p := Vector3.RIGHT*.185+n*.060
				var x := Vector3.RIGHT*.013
				var y := tangent*.008
				s.tube([p-x,p+y,p+x,p-y,p-x],.0018,.0018,steel,6)
				s.ball(Vector3.ONE*.003,p,blue)
			&"ogham_seer":
				var stem := Vector3.RIGHT*.150+n*.065
				var tip := Vector3.RIGHT*.209+n*.076
				s.tube([stem,stem.lerp(tip,.5)+n*.003,tip],.0027,.001,gold,6)
				for side: float in [-1,1]:
					s.tube([stem.lerp(tip,.36)+n*.002,stem.lerp(tip,.65)+tangent*.009*side],.0017,.0006,gold,5)
	bracers[style] = s.mesh()
	return bracers[style]


func _ready() -> void:
	var scene: PackedScene = SKINS.get(style,SKINS[&"barrow_knight"])
	var skin := scene.instantiate()
	add_child(skin)
	if style == &"barrow_knight":
		# Extend only the cloth beyond the shoulder seam, outside the bone hierarchy.
		sleeve = MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.bottom_radius = 0.093
		tube.top_radius = 0.11
		tube.height = 1.0
		tube.radial_segments = 16
		sleeve.mesh = tube
		sleeve.material_override = RealSurfaces.dress("Cloth",Color(0.085,0.067,0.054),true)
		sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sleeve)
	bones = skin.find_child("*Skeleton*",true,false) as Skeleton3D
	for mesh in skin.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.extra_cull_margin = 2.0
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.resource_name != "Garnet":
				var finish: String = FINISH.get(mat.resource_name,"Skin")
				var captain := style==&"wreck_captain" and CaptainFinish.selected()!=CaptainFinish.Pass.ORIGINAL
				if captain:
					finish = CAPTAIN.get(mat.resource_name,finish)
				var surface := RealSurfaces.dress(finish,mat.albedo_color,true)
				if captain and CaptainFinish.selected()==CaptainFinish.Pass.CLEAN:
					surface = surface.duplicate()
					surface.set_shader_parameter("worn_amount",0.0)
					surface.set_shader_parameter("dirt_amount",0.0)
				mesh.set_surface_override_material(i,surface)
	forearm = bones.find_bone("Elbow")
	shoulder = bones.find_bone("Shoulder")
	hand = bones.find_bone("Wrist")
	wrist = bones.get_bone_global_rest(hand).origin
	if style in [&"barrow_knight",&"stormcaller",&"wreck_captain",&"ogham_seer"] and CaptainFinish.selected()!=CaptainFinish.Pass.ORIGINAL:
		fittings = MeshInstance3D.new()
		fittings.mesh = _bracer()
		fittings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fittings)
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
	if limit_flex:
		var bend := Vector3(0,axis.y,axis.z).limit_length(0.60)
		axis = Vector3(sqrt(1.0-bend.length_squared()),bend.y,bend.z)
	elbow = wrist + axis*0.336
	var upper := (shoulder_at-elbow).normalized()
	var root := elbow + upper*0.33
	_pose(shoulder,root,upper)
	if sleeve:
		var length := elbow.distance_to(shoulder_at)-0.308
		sleeve.visible = length>0.025
		if sleeve.visible:
			sleeve.position = shoulder_at-upper*length*0.5
			sleeve.basis = Basis(Quaternion(Vector3.UP,upper))*Basis.from_scale(Vector3(1,length,1))
	_pose(forearm,elbow,axis)
	if fittings:
		var turn := Basis(Quaternion(Vector3.RIGHT,axis))
		fittings.transform = Transform3D(turn,wrist-turn*wrist)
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
