extends RefCounted
## Drowned city funerary props. Reuse exactly the same four poses as the street scene.
const R = preload("res://prototypes/street_life/remains.gd")
const D = preload("dressings.gd")
const GROUND := R.KEYS + ["Ossuary box","Stag skull"]
const WALL := ["Bone chimes","Iron skull cage","Crossed bones","Burial wreath"]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const M := Sculpt.Stuff

static func build(key:String,parent:Node)->MeshInstance3D:
	if key in R.KEYS:return R.build(key,parent)
	var s:=Sculpt.new(293)
	match key:
		"Ossuary box": casket(s)
		"Stag skull": stag(s)
		"Bone chimes": chimes(s)
		"Iron skull cage": cage(s)
		"Crossed bones": plaque(s)
		"Burial wreath": wreath(s)
	return s.commit(parent,.035,1.,false)

static func casket(s:Sculpt)->void:
	s.stuff=M.WOOD
	s.box(Vector3(.76,.04,.42),Y*.02,D.TAR)
	for side:float in [-1,1]:
		s.box(Vector3(.76,.205,.035),Vector3(0,.127,side*.195),D.OAK)
		s.box(Vector3(.035,.23,.35),Vector3(.36*side,.13,0),D.TAR)
		for j:float in [-1,1]:
			s.stuff=M.IRON
			s.box(Vector3(.06,.23,.02),Vector3(.29*j,.12,.215*side),D.IRON)
			s.ball(Vector3.ONE*.018,Vector3(.29*j,.185,.23*side),D.BRASS,0,0)
			s.stuff=M.WOOD
	s.box(Vector3(.63,.12,.32),Y*.1,D.INK)
	for i in 5:
		D._bone(s,Vector3(-.29,.185+.019*i,.058*i-.12),Vector3(.285,.203+.012*i,.04*i-.085))
	s.begin(Vector3(-.15,.235,0),17,.9,Vector2(-12,21))
	D._skull(s)
	s.end()

static func stag(s:Sculpt)->void:
	s.stuff=M.BONE
	s.ball(Vector3(.154,.11,.175),Y*.123,D.BONE,.07,1)
	s.tube([Y*.12,Vector3(0,.095,.22),Vector3(0,.048,.38)],.117,.044,D.BONE,7)
	for side:float in [-1,1]:
		s.ball(Vector3(.051,.038,.057),Vector3(.109*side,.158,.104),D.INK,.03,1)
		s.tube([Vector3(side*.07,.18,0),Vector3(side*.21,.29,-.1),Vector3(side*.4,.24,-.27),Vector3(side*.52,.34,-.47)],.043,.006,D.PAPER,6)
		for i in 3:
			var base:=Vector3(side*(.21+.089*i),.285-.024*i,-.1-.08*i)
			s.tube([base,base+Vector3(side*.02,.118,.02),base+Vector3(-side*.067,.22-.026*i,.051)],.029,.002,D.BONE,5)
		s.tube([Vector3(side*.032,.064,.298),Vector3(side*.018,.068,.383)],.014,.009,D.INK,4)

static func chimes(s:Sculpt)->void:
	s.stuff=M.IRON
	s.box(Vector3(.09,.14,.028),Vector3(0,.31,-.148),D.IRON)
	s.tube([Vector3(0,.3,-.15),Vector3(0,.3,.02),Vector3(0,.335,.027)],.017,.013,D.BRASS,6)
	s.stuff=M.WOOD
	s.tube([-X*.52,X*.52],.038,.029,D.OAK,7)
	s.tube([-X*.47,Y*.32,X*.47],.012,.012,D.ROPE,4)
	for i in 7:
		var a:=X*(i-3)*.141
		var b:=a-Y*(.125+.047*(i%3))
		s.stuff=M.WOOD
		s.tube([a,b],.009,.009,D.ROPE,4)
		D._bone(s,b,b-Y*(.52-abs(i-3)*.079)+X*(.024 if i%2 else -.019))
		s.stuff=M.IRON
		s.cyl(.027,.028,.042,b-Y*.085,D.BRASS,7)

static func cage(s:Sculpt)->void:
	s.stuff=M.IRON
	s.box(Vector3(.067,.57,.064),Vector3(0,.37,-.23),D.IRON)
	s.box(Vector3(.06,.05,.3),Vector3(0,.64,-.11),D.IRON)
	s.tube([Y*.64,Y*.47],.02,.02,D.BRASS)
	s.cyl(.211,.211,.051,Vector3.ZERO,D.IRON,12)
	s.cyl(.16,.041,.11,Y*.39,D.IRON,12)
	for i in 8:
		var r:=X.rotated(Y,TAU*(i+.5)/8.)*.192
		s.tube([r,r+Y*.32,r*.78+Y*.4],.012,.012,D.IRON,4)
	s.begin(Y*.051,-13,1.07,Vector2(9,4))
	D._skull(s)
	s.end()

static func plaque(s:Sculpt)->void:
	s.stuff=M.WOOD
	for i in 5:
		s.box(Vector3(.154,.74-.082*abs(i-2),.061),X*(i-2)*.163,D.TAR if i%2 else D.OAK)
	for side:float in [-1,1]:
		var z:=.077+side*.023
		D._bone(s,Vector3(-.304,side*.216,z),Vector3(.304,-side*.216,z))
	s.begin(Vector3(0,-.104,.165),0,.87)
	D._skull(s)
	s.end()

static func wreath(s:Sculpt)->void:
	s.stuff=M.WOOD
	for i in 18:
		var a:=TAU*i/18.
		var r:=Y.rotated(Z,a)
		var t:=X.rotated(Z,a)
		s.tube([r*.337,r.rotated(Z,TAU/18.)*.337],.036,.036,D.MOSS,6)
		s.tube([r*.315+Z*.04,r.rotated(Z,.35)*.315+Z*.04],.011,.013,D.ROPE,4)
		if i%3==0:
			D._bone(s,r*.244+Z*.074,r*.431+Z*.064+t*.053)
			s.stuff=M.WOOD
	for j:float in [-1,1]:
		s.stuff=M.CLOTH
		s.box(Vector3(.084,.32,.021),Vector3(j*.064,-.475,.02),D.WINE,Vector3(0,0,j*9))
	s.begin(Vector3(0,-.145,.023))
	D._skull(s)
	s.end()
	s.stuff=M.WOOD
	s.tube([Y*.33,Y*.11],.01,.01,D.ROPE,4)
