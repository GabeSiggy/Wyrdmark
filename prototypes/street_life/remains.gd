extends RefCounted
## Original articulated remains. Local +Z looks into the lane.
const D = preload("res://tools/creative/dressings.gd")
const KEYS := ["Seated ferryman","Kneeling mourner","Stripped ribs","Chained wrist"]
const B := D.BONE

static func ribs(s:Sculpt) -> void:
	D._bone(s,Vector3(0,.04,0),Vector3(0,.55,0))
	for side:float in [-1,1]:
		for i in 7:
			var y:=.21+.047*i
			var w:=side*(.17-.004*(i-3)*(i-3))
			s.tube([Vector3(0,y,0),Vector3(w,y-.02,.03),Vector3(w,y-.05,.125),Vector3(.027*side,y-.04,.208)],.014,.009,B,5)
		D._bone(s,Vector3(0,.51,.07),Vector3(side*.195,.48,.08))
	D._bone(s,Vector3(0,.48,.2),Vector3(0,.26,.202))

static func build(key:String,parent:Node) -> MeshInstance3D:
	var s:=Sculpt.new(711)
	if key=="Stripped ribs":
		s.begin(Vector3(0,.057,-.29),17,1,Vector2(90,0))
		ribs(s)
		s.end()
	elif key=="Chained wrist":
		for x:float in [-.026,.026]:
			D._bone(s,Vector3(x,.045,-.22),Vector3(x*.65,.048,.14))
		for i in 5:
			var x:float=(i-2)*.022
			s.tube([Vector3(0,.048,.14),Vector3(x,.036,.21),Vector3(x*1.5,.016,.26+.01*(i%2))],.012,.008,B,5)
		s.stuff=D.M.IRON
		s.cyl(.065,.065,.056,Vector3(0,.065,.105),D.IRON,9,Vector3(90,0,0))
		for i in 5:
			var a:=Vector3(.06+i*.075,.032,.11-.02*i)
			s.tube([a,a+Vector3(.045,.006,-.04),a+Vector3(.09,0,0),a+Vector3(.045,0,.03),a],.011,.011,D.IRON,4)
	else:
		var kneel:=key=="Kneeling mourner"
		var hip:=Vector3(0,.285 if kneel else .1,0)
		var pitch:=36. if kneel else -11.
		var lean:=Basis(Vector3.RIGHT,deg_to_rad(pitch))
		s.begin(hip,0,1,Vector2(pitch,0))
		ribs(s)
		s.begin(Vector3(0,.505,.15),-22 if kneel else 17,1,Vector2(27,-12))
		D._skull(s)
		s.end()
		s.end()
		for side:float in [-1,1]:
			var pelvis:=hip+Vector3(.084*side,0,.02)
			s.ball(Vector3(.1,.064,.088),pelvis,B,.17,0)
			var knee:=Vector3(side*.158,.06,.34) if kneel else Vector3(side*.20,.28 if side>0 else .075,.385)
			var ankle:=Vector3(side*.169,.048,-.076) if kneel else Vector3(side*.26,.045,.72)
			D._bone(s,pelvis,knee)
			D._bone(s,knee,ankle)
			D._bone(s,ankle,ankle+Vector3(side*.079,0,-.098 if kneel else .12))
			var elbow:=hip+Vector3(.24*side,.19,.24 if kneel else .04)
			var hand:=hip+Vector3(.03*side,.06,.43) if kneel else Vector3(.29*side,.046,.265)
			D._bone(s,hip+lean*Vector3(side*.195,.48,.08),elbow)
			D._bone(s,elbow,hand)
	return s.commit(parent,.06,1.,false)
