extends RefCounted
## The back of every building attachment faces local -Z.
const KEYS:=["Herb balcony","Rope balcony","Fish awning","Wine awning","Drying rail","Alley clothesline","Running gutter"]
const M:=Sculpt.Stuff
const O:=Color("885738")
const D:=Color("4d3027")
const L:=Color("dfc594")
const T:=Color("33716f")
const R:=Color("983f31")
const G:=Color("bd8b53")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

static func build(key:String,parent:Node)->MeshInstance3D:
	var s:=Sculpt.new(244)
	s.stuff=M.WOOD
	match key:
		"Herb balcony","Rope balcony":balcony(s,key=="Herb balcony")
		"Fish awning","Wine awning":awning(s,key=="Fish awning")
		"Drying rail","Alley clothesline":wash(s,key=="Alley clothesline")
		"Running gutter":
			s.stuff=M.BRONZE
			for side:float in [-1,1]:
				s.box(Vector3(.88,.143,.19),Vector3(side*.44,2.84,.1),T,Vector3(0,0,side*3))
				s.box(Vector3(.1,.19,.21),Vector3(side*.68,2.86,.106),G)
			s.box(Vector3(.25,.34,.19),Vector3(0,2.73,.1),D)
			s.tube([Vector3(0,2.81,.14),Vector3(0,2.71,.43),Vector3(0,2.66,.62)],.155,.115,T,9)
			s.cyl(.14,.14,.08,Vector3(0,2.66,.56),G,9,X*90)
			s.cyl(.109,.109,.01,Vector3(0,2.66,.64),D,9,X*90)
	var obj:=s.commit(parent,.1,1.,false)
	if key=="Running gutter":preload("rainfall.gd").pour(obj.mesh)
	return obj

static func balcony(s:Sculpt,herbs:bool)->void:
	for i in 9:s.box(Vector3(.349,.12,1.16),Vector3((i-4)*.36,0,.58),s.vary(O,.09))
	for x:float in [-1.46,1.46]:
		s.box(Vector3(.14,.85,.17),Vector3(x,-.29,.092),D)
		s.box(Vector3(.16,.2,1.26),Vector3(x,-.15,.63),O)
		s.tube([Vector3(x,-.65,.08),Vector3(x,-.18,1.02)],.107,.073,O,6)
		for z:float in [.1,1.08]:
			s.box(Vector3(.14,1.19,.14),Vector3(x,.48,z),O)
			s.box(Vector3(.19,.12,.19),Vector3(x,1.075,z),G,Vector3.ZERO,Vector2(.63,.63))
		s.box(Vector3(.11,.105,1.),Vector3(x,.939,.59),D)
		for i in 3:s.box(Vector3(.055,.9,.06),Vector3(x,.50,.34+i*.24),O)
	s.box(Vector3(3.26,.16,.1),Vector3(0,-.022,1.155),D)
	s.box(Vector3(3.12,.105,.135),Vector3(0,.94,1.09),O)
	for i in 11:
		var x:float=(i-5)*.247
		s.box(Vector3(.062,.86,.066),Vector3(x,.49,1.08),D)
		if herbs:s.box(Vector3(.128,.26,.103),Vector3(x,.53,1.08),O,Vector3.ZERO,Vector2(.56,1))
	if herbs:
		s.box(Vector3(1.37,.27,.37),Vector3(-.38,.69,1.31),O,Vector3.ZERO,Vector2(1.09,1.07))
		s.box(Vector3(1.55,.056,.43),Vector3(-.38,.83,1.31),D)
		for i in 7:
			var a:=Vector3(-1.03+i*.213,.84,1.34)
			var tint:=Color("798544") if i%2 else Color("435e36")
			s.tube([a,a+Vector3(.05,.08,.2),a+Vector3(.09,-.14-.105*(i%4),.26)],.084,.02,tint,5)
			s.ball(Vector3(.089,.085,.145),a+Y*.09,tint,.17,0)
			if i%3==0:s.ball(Vector3.ONE*.059,a+Vector3(.02,.17,.11),L,.16,0)
	else:
		s.stuff=M.ROPE
		for i in 4:
			var loop:=[]
			for j in 17:loop.append(Vector3(.8+.22*cos(j*PI/8),.55+.425*sin(j*PI/8),1.19+i*.038))
			s.tube(loop,.022,.022,L,5)
		s.stuff=M.CLOTH
		s.box(Vector3(.76,1.03,.045),Vector3(-.59,.48,1.23),T)
		for y:float in [.047,.10,.857]:s.box(Vector3(.77,.022,.012),Vector3(-.59,y,1.259),L)

static func cloth(s:Sculpt,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	s.quad(a,b,c,d,tint)
	s.quad(d,c,b,a,tint)

static func awning(s:Sculpt,striped:bool)->void:
	s.box(Vector3(3.54,.12,.15),Vector3(0,.04,.075),D)
	for x:float in [-1.59,1.59]:
		s.box(Vector3(.103,1.04,.117),Vector3(x,-.405,.06),O)
		s.tube([Vector3(x,-.88,.055),Vector3(x,-.45,1.47)],.055,.044,O,6)
	s.tube([Vector3(-1.8,-.45,1.46),Vector3(1.8,-.45,1.46)],.046,.046,D,7)
	s.stuff=M.CLOTH
	for i in 10:
		var x:float=(i-5)*.34
		var tint:=T if striped else R
		if i%2:tint=L if striped else Color("74342e")
		var a:=Vector3(x,.08,.044)
		for j in range(1,7):
			var u:=j/6.
			var b:=Vector3(x,.08-.49*u-.134*sin(u*PI),.044+1.45*u)
			cloth(s,a,a+X*.34,b+X*.34,b,tint)
			a=b
		var tip:=a-Y*(.185 if striped else .25)+Z*.03
		cloth(s,a,a+X*.34,tip+X*.34,tip,tint)
		cloth(s,tip,tip+X*.34,tip+X*.34-Y*.034,tip-Y*.034,L)
		s.tri(tip-Y*.033,tip+X*.17-Y*.138,tip+X*.34-Y*.033,tint)

static func wash(s:Sculpt,across:bool)->void:
	var span:=3.6 if across else 3.1
	if across:s.begin(Z*(span*.5+.045),-90)
	else:s.begin(Z*.43)
	for side:float in [-1,1]:
		var x:=side*span*.5
		s.box(Vector3(.08,.28,.105) if across else Vector3(.105,.28,.43),X*x if across else X*x-Z*.215,D)
		s.ball(Vector3.ONE*.071,X*x,G,.01,0)
	var path:=[]
	for j in 25:
		var t:=j/24.
		path.append(Vector3(span*(t-.5),-.31*sin(PI*t),0))
	s.stuff=M.ROPE
	s.tube(path,.017,.017,L,5)
	for i in 5:
		var tint:Color=[L,R,Color("a6b9b5"),T,L][i]
		var w:=span*.145
		var h:float=[.78,.42,.66,.84,.53][i]
		var x:=span*(i-2)*.178
		s.stuff=M.CLOTH
		for j in 6:
			var a:=x+w*(j/6.-.5)
			var b:=a+w/6.
			var v:=Vector3(a,-.31*cos(PI*a/span),.018)
			var u:=Vector3(b,-.31*cos(PI*b/span),.018)
			var va:=v+Vector3(-.043,-h,.046*cos(j*PI*.68))
			var ub:=u+Vector3(-.043,-h,.046*cos((j+1)*PI*.68))
			cloth(s,v,u,ub,va,tint)
			cloth(s,va,ub,ub-Y*.03,va-Y*.03,T if i%2==0 else L)
		s.stuff=M.WOOD
		for sign_x:float in [-1,1]:
			var px:=x+sign_x*w*.41
			s.box(Vector3(.034,.115,.046),Vector3(px,-.31*cos(PI*px/span),.022),O)
	s.end()
