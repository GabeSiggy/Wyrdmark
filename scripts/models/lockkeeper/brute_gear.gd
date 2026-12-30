extends "res://scripts/models/lockkeeper/carve.gd"
## A salvage diver. Author in bind-pose axes and let the Bell-Warden
## skeleton carry the helmet and two separate pauldrons through the wash.
const LIGHT:=Color("ffab42")
const PATINA:=Color(.14,.36,.33,2+Sculpt.Stuff.BRONZE)

func mount(bones:Skeleton3D,id:StringName) -> Node3D:
	var socket:=BoneAttachment3D.new()
	socket.bone_name=id
	bones.add_child(socket)
	var pivot:=Node3D.new()
	socket.add_child(pivot)
	pivot.basis=bones.get_bone_global_rest(bones.find_bone(id)).basis.inverse()
	return pivot

func dress(model:RealTrashModel) -> void:
	var bones:=model._body.get_parent() as Skeleton3D
	var crown:=mount(bones,&"head")
	s.ball(Vector3(.205,.232,.225),Vector3(0,.024,0),PATINA,.016,2)
	for side in [-1,1]:
		hoop(Vector3(side*.193,.01,0),Vector3.BACK*.087,Vector3.UP*.087,.019,EDGE)
		s.tube([Vector3(side*.15,-.05,-.06),Vector3(side*.215,-.13,-.02),Vector3(side*.185,-.16,.13),Vector3(side*.12,-.08,.23)],.032,.039,IRON,8)
	var glass:=Vector3(0,.012,-.205)
	hoop(glass,Vector3.RIGHT*.161,Vector3.UP*.155,.026,METAL)
	hoop(glass+Vector3.FORWARD*.019,Vector3.RIGHT*.141,Vector3.UP*.135,.009,EDGE)
	s.layer=Sculpt.Layer.GLOW
	s.ball(Vector3(.139,.132,.041),glass,LIGHT)
	s.layer=Sculpt.Layer.SOLID
	for j in range(-2,3):
		var h:=sqrt(.143*.143-pow(j*.051,2))
		s.tube([glass+Vector3(.051*j,-h,-.021),glass+Vector3(.051*j,0,-.054),glass+Vector3(.051*j,h,-.021)],.012,.013,IRON)
	for j in 12:
		var a:=j*TAU/12
		s.ball(Vector3.ONE*.011,glass+Vector3(.162*sin(a),.157*cos(a),-.025),EDGE)
	finish(crown)
	var left:=mount(bones,&"pauldron_l")
	s.ball(Vector3(.236,.16,.262),Vector3(-.092,-.028,.025),IRON,.024,2)
	for i in 3:
		hoop(Vector3(-.09,-.07+i*.052,.022),Vector3.RIGHT*(.231-i*.008),Vector3.BACK*.255,.013,EDGE if i==0 else METAL)
	finish(left)
	var right:=mount(bones,&"pauldron_r")
	var bell:=Vector3(.142,-.05,.032)
	s.tube([bell,bell+Vector3.UP*.09,bell+Vector3.UP*.21,bell+Vector3.UP*.34],.244,.11,PATINA,20)
	for i in 4:
		var r:=.241-i*.041
		hoop(bell+Vector3.UP*(i*.105),Vector3.RIGHT*r,Vector3.BACK*r,.022,EDGE if i%2==0 else METAL)
	hoop(bell+Vector3.UP*.397,Vector3.RIGHT*.079,Vector3.UP*.085,.023,METAL)
	s.layer=Sculpt.Layer.GLOW
	hoop(bell+Vector3.UP*.048,Vector3.RIGHT*.229,Vector3.BACK*.229,.014,LIGHT)
	s.layer=Sculpt.Layer.SOLID
	for i in 9:
		var a:=i*.35-1.4
		s.ball(Vector3.ONE*.019,bell+Vector3(.219*sin(a),.086,-.219*cos(a)),EDGE)
	finish(right)
