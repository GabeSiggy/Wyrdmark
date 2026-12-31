extends RefCounted
## The joints and curbs use a common unit. Endpoints stay fixed regardless of bond.
const WALL:=["Quay ashlar","Chapel gable","Tide bricks","Guild timbers","Harbour arch"]
const ROAD:=["Offset paving","Basket paving","Runner paving","Patch paving","Diamond paving"]
const M:=Sculpt.Stuff
const GREY:=Color("68676a")
const PALE:=Color("938777")
const DARK:=Color("4a5051")
const OAK:=Color("563628")
const BRASS:=Color("a97642")

static func build(key:String,parent:Node)->MeshInstance3D:
	var s:=Sculpt.new(403)
	if key in WALL:facade(s,WALL.find(key))
	else:road(s,ROAD.find(key),4.,4.,ROAD.find(key))
	return s.commit(parent,.22,1.,false)

static func facade(s:Sculpt,style:int)->void:
	s.stuff=M.STONE
	# Courses return around the jamb, with a continuous plinth and crown.
	for side:float in [-1.,1.]:
		var rows:=12 if style==2 else (6 if style==0 else 8)
		var h:=2.76/rows
		for j in rows:
			var part:=.32 if j%2 else .69
			var start:=.73
			var tint:Color=[GREY,PALE,Color("77564a"),Color("817564"),DARK][style]
			for span:float in [part,1.27-part]:
				s.box(Vector3(span-.014,h-.013,.105),Vector3(side*(start+span*.5),.11+h*(j+.5),.054),s.vary(tint,.082))
				start+=span
		s.box(Vector3(1.28,.125,.17),Vector3(side*1.36,.064,.085),DARK)
		s.box(Vector3(.135,2.24,.178),Vector3(side*.755,1.12,.09),PALE if style==1 else DARK)
	s.box(Vector3(4,.124,.185),Vector3(0,2.934,.093),GREY)
	s.box(Vector3(1.49,.76,.09),Vector3(0,2.5,.045),DARK)
	if style in [1,4]:
		for i in 11:
			var a:=PI*(i+.5)/11
			s.box(Vector3(.207,.243,.175),Vector3(.8*cos(a),1.945+.8*sin(a),.108),s.vary(PALE if style==1 else GREY,.067),Vector3(0,0,rad_to_deg(a)-90))
	else:
		s.box(Vector3(1.87,.22,.23),Vector3(0,2.22,.117),PALE)
	s.stuff=M.WOOD
	for i in 7:
		var x:float=.193*(i-3)
		var top:=1.935+sqrt(.674*.674-x*x) if style in [1,4] else 2.12
		s.box(Vector3(.187,top,.081),Vector3(x,top*.5,.063),s.vary(OAK if style!=4 else Color("386060"),.06))
	for y:float in [.31,1.71]:s.box(Vector3(1.32,.108,.071),Vector3(0,y,.129),OAK.darkened(.26))
	if style in [1,3]:
		for side:float in [-1.,1.]:
			s.box(Vector3(.125,2.88,.18),Vector3(side*1.88,1.44,.097),OAK)
			s.box(Vector3(1.27,.108,.13),Vector3(side*1.43,2.41,.161),OAK,Vector3(0,0,side*38))
	s.stuff=M.BRONZE
	s.box(Vector3(.11,.27,.056),Vector3(.434,1.03,.133),BRASS)
	s.ball(Vector3(.06,.065,.07),Vector3(.434,1.04,.196),BRASS,0,0)

static func tile(s:Sculpt,x:float,z:float,w:float,d:float,c:Color,angle:=0.)->void:
	s.box(Vector3(w-.012,.023,d-.012),Vector3(x,.0115,z),s.vary(c,.053),Vector3(0,angle,0))

static func road(s:Sculpt,style:int,length:float,width:float,salt:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=45671+salt
	var half:=length*.5
	var field:=width-.4
	s.stuff=M.FLAGS
	for side:float in [-1.,1.]:
		for i in int(length):
			tile(s,i+.5-half,side*(width*.5-.1),1.,.2,DARK)
	if style==1:
		var n:=int(length*2)
		for i in n:
			for j in 6:
				var x:float=i*.5-half+.25
				var z:float=field*((j+.5)/6.-.5)
				for side:float in [-1.,1.]:
					if (i+j)%2:tile(s,x+side*.125,z,.25,field/6.,GREY)
					else:tile(s,x,z+side*field/24.,.5,field/12.,GREY)
	elif style==4:
		for i in int(length):
			var x:float=i+.5-half
			for side:float in [-1.,1.]:
				var d:float=(field-1.)*.5
				tile(s,x,side*(.5+d*.5),1.,d,GREY)
			tile(s,x,0,1.,1.,DARK)
			s.box(Vector3(.65,.013,.65),Vector3(x,.025,0),PALE,Vector3(0,45,0))
			s.box(Vector3(.46,.01,.46),Vector3(x,.035,0),GREY,Vector3(0,45,0))
	else:
		for j in 5:
			var z:float=field*((j+.5)/5.-.5)
			var x:float=-half
			while x<half-.001:
				var span:=.5 if j%2 and x==-half else 1.
				if style==3:span=[.5,.75,1.25][rng.randi_range(0,2)]
				if style==2 and j==2:span=.5
				span=minf(span,half-x)
				tile(s,x+span*.5,z,span,field/5.,PALE if style==2 and j==2 else GREY)
				x+=span
