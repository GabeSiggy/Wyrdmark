extends RefCounted
## Lockkeeper A. Local coordinates, metres. Each moving part batches by surface.
const SKIN := Color(.43,.48,.45,2+Sculpt.Stuff.BONE)
const APRON := Color(.46,.19,.13,2+Sculpt.Stuff.CLOTH)
const HIDE := Color(.22,.116,.08,2+Sculpt.Stuff.CLOTH)
const METAL := Color(.35,.23,.13,2+Sculpt.Stuff.BRONZE)
const EDGE := Color(.8,.55,.27,2+Sculpt.Stuff.BRONZE)
const HAIR := Color(.075,.091,.092,2+Sculpt.Stuff.ROPE)
const IRON := Color(.19,.22,.23,2+Sculpt.Stuff.IRON)
var s := Sculpt.new(715)

func finish(parent:Node3D) -> void:
	s.floor_dark = 0
	s.commit(parent,.43)
	s = Sculpt.new(716)
	s.floor_dark = 0

# Rings ordered from bottom up: height, width, depth, forward offset.
func form(rows:Array, tint:Color, folds:=0.0, hem:=false) -> void:
	var points:Array[Vector3] = []
	var normals:Array[Vector3] = []
	var count := 48 if folds > 0 else 24
	for j in rows.size():
		var r:Vector4 = rows[j]
		for i in count:
			var a := TAU*i/count
			var ripple := folds*(sin(a*9+r.x*.8)+.4*sin(a*15-r.x))
			var drop := (.19*sin(5*a)+.15*cos(11*a)+.36*cos(a)) if hem and j==0 else 0.0
			points.append(Vector3(sin(a)*(r.y+ripple),r.x-drop,r.w-cos(a)*(r.z+ripple)))
	for i in points.size():
		var j := i % count
		var along := points[i-j+(j+1)%count]-points[i-j+(j+count-1)%count]
		var up := points[i+count if i+count<points.size() else i]-points[i-count if i>=count else i]
		normals.append(up.cross(along).normalized())
	for i in points.size()-count:
		var n := i+1 if (i+1)%count else i+1-count
		for tri in [[i,i+count,n],[n,i+count,n+count]]:
			var a:int=tri[0]
			var b:int=tri[1]
			var c:int=tri[2]
			s.smooth_tri([points[a],points[b],points[c]],[normals[a],normals[b],normals[c]],[tint,tint,tint])

func hoop(center:Vector3, u:Vector3, v:Vector3, radius:float, tint:Color, segments:=24) -> void:
	var path := []
	for i in segments+1:
		var a := TAU*i/segments
		path.append(center+u*cos(a)+v*sin(a))
	s.tube(path,radius,radius,tint,6)

func torso(root:Node3D,skirt:Node3D) -> void:
	form([Vector4(-.5,.85,.69,0),Vector4(.4,1.31,.98,0),Vector4(1.1,1.19,.87,0),Vector4(1.9,1.52,1.04,0),Vector4(2.64,1.83,1.05,0),Vector4(3.05,1.7,.88,.04),Vector4(3.5,.85,.67,.1),Vector4(3.66,.08,.13,.1)],SKIN)
	for side in [-1,1]:
		s.ball(Vector3(1,.5,.39),Vector3(side*.85,2.44,-.83),SKIN,.025,2,Vector3(0,side*-13,side*8))
		s.tube([Vector3(side*.3,3.45,0),Vector3(side*1.2,3,.09),Vector3(side*2,2.78,.1)],.47,.39,SKIN)
		# Work harness passing over the back as well as the chest.
		var strap := [Vector3(side*.74,.28,-.94),Vector3(side*.96,2,-1.19),Vector3(side*1.29,2.98,-.74),Vector3(side*1.27,3.26,.08),Vector3(side*1.15,2.82,.84),Vector3(side*.71,.3,.92)]
		s.tube(strap,.13,.12,HIDE)
		hoop(Vector3(side*.94,1.94,-1.31),Vector3.RIGHT*.2,Vector3.UP*.23,.047,EDGE)
	finish(root)
	# Folds, belt and scalloped lower edge.
	form([Vector4(-1.65,2.21,1.96,-.06),Vector4(-.85,2.06,1.73,0),Vector4(.24,1.69,1.21,0),Vector4(.9,1.33,1.03,0),Vector4(1.62,1.57,1.19,-.27)],APRON,.068,true)
	for i in 2:
		hoop(Vector3(0,.34+i*.19,0),Vector3(1.68,.16,0),Vector3(0,.03,1.2),.115,HIDE)
	for i in 19:
		var a := -1.5+i*.162
		hoop(Vector3(1.84*sin(a),.38-.7*cos(a),-1.49*cos(a)),Vector3(cos(a),0,sin(a))*.19,Vector3.UP.rotated(Vector3(cos(a),0,sin(a)),1.3*(i%2))*.11,.04,METAL,10)
	hoop(Vector3(.55,.17,-1.4),Vector3.RIGHT*.29,Vector3.UP*.3,.067,EDGE)
	finish(skirt)
	# One rounded, chased bronze shoulder.
	var cap := Vector3(-1.97,2.94,0)
	s.ball(Vector3(1.04,.86,1.01),cap,METAL,.025,2)
	for i in 2:
		hoop(cap+Vector3.UP*(.04+i*.21),Vector3(1.05,-.2,0),Vector3.BACK*1.01,.059,EDGE)
	var scroll := []
	for i in 48:
		var a := i*.28
		scroll.append(cap+Vector3(cos(a),sin(a),0)*(.035+i*.009)+Vector3.FORWARD*1.01)
	s.tube(scroll,.033,.051,EDGE)
	finish(root)

func face(root:Node3D) -> void:
	s.ball(Vector3(.79,1.02,.82),Vector3.ZERO,SKIN,.03,2)
	s.ball(Vector3(.89,1.02,.93),Vector3(0,.16,.06),HAIR,.035,2)
	s.tube([Vector3(0,.24,-.77),Vector3(0,-.21,-1.01)],.11,.17,SKIN)
	for side in [-1,1]:
		s.tube([Vector3(side*.05,.11,-.86),Vector3(side*.64,.29,-.57)],.16,.1,SKIN)
		s.layer=Sculpt.Layer.GLOW
		s.ball(Vector3(.127,.07,.095),Vector3(.29*side,-.012,-.793),Color("88eeff"))
		s.layer=Sculpt.Layer.SOLID
	for i in 50:
		var a := .47+5.34*i/49
		var out := Vector3(sin(a),0,-cos(a))
		var fall := s.rng.randf_range(1.65,3.13)
		var sweep := Vector3(.16*sin(7*a),0,-.12)
		s.tube([out*.2+Vector3.UP*1.09,out*.86+Vector3.UP*.62,out*.94+Vector3.DOWN*.16,out*1.03+sweep+Vector3.DOWN*fall*.58,out*1.14+Vector3.DOWN*fall+sweep*1.7],.145,.008,HAIR.lightened(.055*(i%3)))
	for i in 25:
		var x := (i-12)*.052
		s.tube([Vector3(x,-.37,-.84+.5*x*x),Vector3(x,-.95,-1.03),Vector3(.68*x+.09,-1.98+x*x+s.rng.randf_range(-.45,.2),-1.31)],.11,.009,HAIR)
	finish(root)

func leg(root:Node3D, side:float) -> void:
	form([Vector4(-3.9,.44,.45,0),Vector4(-3.45,.37,.38,.02),Vector4(-2.65,.58,.54,.04),Vector4(-2.16,.51,.52,-.25),Vector4(-1.82,.57,.59,-.29),Vector4(-.92,.77,.79,-.08),Vector4(.08,.67,.66,0)],SKIN)
	s.ball(Vector3(.61,.36,1.01),Vector3(0,-3.87,-.38),SKIN,.03,2)
	for i in 5:
		s.ball(Vector3(.165,.18,.34-i*.02),Vector3(side*(i-2)*.222,-4.045,-1.24+.045*i),SKIN)
	for i in 3:
		hoop(Vector3(0,-3.48+i*.127,.01),Vector3.RIGHT*(.41+i*.038),Vector3.BACK*(.44+i*.03),.073,METAL if i==1 else HIDE)
	finish(root)

# Split only the trial variant. Vertices stay in the same rest coordinates.
func folding_leg(root:Node3D,shin:Node3D,boot:Node3D,side:float) -> void:
	form([Vector4(-2.16,.51,.52,-.25),Vector4(-1.82,.57,.59,-.29),Vector4(-.92,.77,.79,-.08),Vector4(.08,.67,.66,0)],SKIN)
	s.ball(Vector3(.55,.55,.56),Vector3(0,-2,-.2),SKIN,.018,2)
	finish(root)
	form([Vector4(-3.9,.44,.45,0),Vector4(-3.45,.37,.38,.02),Vector4(-2.65,.58,.54,.04),Vector4(-2.16,.51,.52,-.25),Vector4(-1.92,.49,.5,-.2)],SKIN)
	for i in 3:
		hoop(Vector3(0,-3.48+i*.127,.01),Vector3.RIGHT*(.41+i*.038),Vector3.BACK*(.44+i*.03),.073,METAL if i==1 else HIDE)
	finish(shin)
	s.ball(Vector3(.61,.36,1.01),Vector3(0,-3.87,-.38),SKIN,.03,2)
	for i in 5:
		s.ball(Vector3(.165,.18,.34-i*.02),Vector3(side*(i-2)*.222,-4.045,-1.24+.045*i),SKIN)
	finish(boot)

# Long axis -Y. Profiles include the joint to keep flexion seams covered.
func arm(root:Node3D, fore:bool) -> void:
	if fore:
		form([Vector4(-2.35,.33,.33,0),Vector4(-1.64,.41,.42,0),Vector4(-.83,.59,.55,.05),Vector4(-.42,.57,.52,0),Vector4(0,.43,.43,0)],SKIN)
		for i in 3:
			hoop(Vector3(0,-2.07+.14*i,0),Vector3.RIGHT*.424,Vector3.BACK*.435,.086,EDGE if i==1 else HIDE)
		for side in [-1,1]:
			s.tube([Vector3(side*.24,-.37,-.38),Vector3(side*.14,-.94,-.52),Vector3(side*.19,-1.71,-.35)],.08,.036,SKIN)
	else:
		form([Vector4(-2.34,.34,.36,0),Vector4(-1.84,.49,.55,0),Vector4(-1.34,.62,.63,0),Vector4(-.64,.65,.64,0),Vector4(0,.65,.6,0)],SKIN)
		s.ball(Vector3(.78,.91,.78),Vector3(0,-.22,0),SKIN,.025,2)
		s.ball(Vector3(.51,.87,.41),Vector3(0,-1.18,-.31),SKIN,.02,2)
		s.ball(Vector3.ONE*.49,Vector3(0,-2.25,0),SKIN)
	finish(root)

func hand(root:Node3D,side:float) -> void:
	s.ball(Vector3(.45,.44,.55),Vector3(side*.21,0,0),SKIN,.02,2)
	for i in 4:
		var z := (i-1.5)*.223
		s.tube([Vector3(side*.34,-.18,z),Vector3(side*.11,-.38,z),Vector3(-side*.27,-.34,z),Vector3(-side*.38,.06,z)],.146,.109,SKIN)
	s.tube([Vector3(side*.38,.11,-.34),Vector3(side*.16,.39,-.4),Vector3(-side*.23,.32,-.28)],.19,.12,SKIN)
	finish(root)

func key(root:Node3D) -> void:
	s.tube([Vector3.BACK*1.08,Vector3.FORWARD*6.55],.212,.262,IRON,12)
	for i in 2:
		hoop(Vector3.BACK*1.98,Vector3.UP*(.91-i*.21),Vector3.BACK*(.91-i*.21),.122,EDGE if i==1 else METAL,32)
	for z in [.91,.73,-1.7,-1.88,-4.42,-4.62,-6.32,-6.51]:
		s.tube([Vector3.BACK*z,Vector3.BACK*(z+.11)],.32,.32,EDGE,10)
	for i in 3:
		var z := -5.0-.65*i
		s.box(Vector3(.44,1.31,.49),Vector3(0,-.645,z),METAL)
		s.box(Vector3(.48,.17,.53),Vector3(0,-1.225,z),EDGE)
		s.box(Vector3(.46,.71,.16),Vector3(0,-.68,z),IRON)
	for j in 2:
		var spiral := []
		for i in 54:
			var a := i*.27+j*PI
			spiral.append(Vector3(.242*sin(a),.242*cos(a),-1.91-.046*i))
		s.tube(spiral,.034,.037,EDGE)
	finish(root)
