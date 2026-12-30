extends RefCounted
## Everyday objects for the last departure and an abandoned flood shelter.
const Q = preload("quays.gd")
const LANDING := ["Fare table","Quay capstan","Tide lantern","Tied luggage","Passenger trunk","Reed hamper"]
const SIGNS := ["Ferry sign","Cork rescue ring","Storm pennants","Cargo pulley"]
const SHELTER := ["Rocking cradle","Toy sailboat","Quilt pallet","Supper for two","Chipped ewer","Kindling stack"]
const HOME := ["Patchwork cover","Hooded coat","Family keepsakes","Flood tally"]
const ALL := LANDING + SIGNS + SHELTER + HOME
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const M := Sculpt.Stuff
const W := Q.WOOD
const D := Q.DARK
const A := Q.GOLD
const C := Q.COPPER
const T := Q.BRINE
const P := Q.PEARL
const R := Q.RED
const B := Q.ROPE
const I := Q.METAL

static func build(key:String,parent:Node)->MeshInstance3D:
	var s:=Sculpt.new(1811)
	s.stuff=M.WOOD
	if key in LANDING:landing(s,key)
	elif key in SIGNS:signs(s,key)
	elif key in SHELTER:shelter(s,key)
	else:home(s,key)
	return s.commit(parent,.03,1.0,false)

static func lantern(s:Sculpt)->void:
	s.stuff=M.BRONZE
	s.cyl(.159,.146,.07,O,C,6)
	s.cyl(.143,.143,.32,Y*.07,A,6)
	for j in 6:
		s.begin(O,j*60)
		s.tube([Z*.144+Y*.047,Z*.144+Y*.41],.014,.014,D,4)
		s.end()
	s.cyl(.177,.062,.115,Y*.388,T,6)
	s.cyl(.061,.063,.048,Y*.503,C,6)
	Q.hoop(s,Y*.629,.089,.012,I)

static func landing(s:Sculpt,key:String)->void:
	match key:
		"Fare table":
			for x:float in [-.54,.54]:
				for z:float in [-.25,.25]:
					s.box(Vector3(.08,.8,.08),Vector3(x,.4,z),D)
				s.box(Vector3(.078,.063,.55),Vector3(x,.24,0),W)
			s.box(Vector3(1.13,.065,.061),Y*.239,W)
			for i in 4:s.box(Vector3(1.36,.064,.167),Y*.832+Z*(i-1.5)*.175,W)
			s.box(Vector3(.405,.015,.253),Y*.876,P,Y*13)
			for j in 7:
				s.cyl(.036,.036,.022,Vector3(.25+.073*(j%3),.864+.022*floori(j/3.0),.09),A,7)
			s.begin(Vector3(-.466,.865,-.12),-16,.78)
			lantern(s)
			s.end()
		"Quay capstan":
			s.lathe([Vector2(.39,0),Vector2(.39,.1),Vector2(.236,.16),Vector2(.2,.56),Vector2(.32,.63),Vector2(.32,.85)],O,W,10)
			for i in 2:s.box(Vector3(1.59,.076,.077),Y*(.69+i*.078),D,Y*i*90)
			s.stuff=M.IRON
			s.cyl(.351,.329,.042,Y*.85,T,10)
			s.cyl(.091,.068,.06,Y*.89,A)
			s.stuff=M.ROPE
			for j in 5:Q.hoop(s,Y*(.192+.071*j),.264-.006*j,.037,B,true)
		"Tide lantern":
			lantern(s)
		"Tied luggage":
			s.stuff=M.CLOTH
			for j in 2:
				s.begin(Y*(.12+j*.227),j*14,1-.16*j)
				s.box(Vector3(.714,.239,.427),O,T if j==0 else B,O,Vector2(.92,.92))
				for d:float in [-1,1]:
					s.box(Vector3(.059,.26,.432),X*.218*d,D)
					s.box(Vector3(.06,.058,.015),X*.218*d+Z*.218,A)
				s.tube([Vector3(-.09,.125,0),Vector3(-.057,.199,0),Vector3(.057,.199,0),Vector3(.09,.125,0)],.019,.019,D)
				s.end()
		"Passenger trunk":
			s.box(Vector3(.95,.48,.525),Y*.24,T)
			s.box(Vector3(.99,.104,.569),Y*.52,W)
			for d:float in [-1,1]:
				s.box(Vector3(.075,.58,.579),Y*.29+X*.325*d,D)
				for h:float in [.064,.526]:s.ball(Vector3.ONE*.021,Vector3(.325*d,h,.291),A,0,0)
			s.box(Vector3(.132,.14,.044),Y*.452+Z*.283,A)
			Q.hoop(s,Y*.316+Z*.298,.06,.012,I)
		"Reed hamper":
			s.stuff=M.ROPE
			s.cyl(.231,.306,.51,O,B,12)
			for j in 9:Q.hoop(s,Y*(.03+.057*j),.229+.009*j,.023,W if j%4==0 else B,true)
			s.cyl(.344,.237,.079,Y*.511,B,12)
			for i in 8:
				s.begin(O,i*45)
				s.tube([Z*.246,Z*.323+Y*.507,Z*.23+Y*.595],.016,.011,D,4)
				s.end()
			Q.hoop(s,Y*.614,.066,.014,D)

static func hull(s:Sculpt,at:Vector3)->void:
	s.box(Vector3(.46,.108,.164),at,T,O,Vector2(1.44,1.34))
	s.box(Vector3(.672,.029,.231),at+Y*.061,W)
	s.cyl(.014,.012,.416,at+Y*.074,D,6)
	s.box(Vector3(.238,.283,.021),at+Vector3(.135,.275,.014),P,Z*12,Vector2(.37,1))
	s.box(Vector3(.134,.177,.018),at+Vector3(-.099,.215,.018),R,Z*-15,Vector2(.22,1))

static func signs(s:Sculpt,key:String)->void:
	match key:
		"Ferry sign":
			s.box(Vector3(.956,.736,.092),Z*.046,D)
			s.box(Vector3(.854,.653,.024),Z*.1,C)
			s.begin(Vector3(0,-.21,.151))
			hull(s,O)
			s.end()
			for d:float in [-1,1]:s.tube([X*(d*.362)+Y*.35+Z*.052,Y*.59],.019,.019,B)
		"Cork rescue ring":
			s.stuff=M.ROPE
			var path:=[]
			for i in 25:path.append(Vector3(.342*cos(i*TAU/24),.342*sin(i*TAU/24),.093))
			s.tube(path,.087,.087,B,8)
			Q.hoop(s,Z*.095,.458,.015,D)
			for i in 4:
				s.begin(Z*.093,0,1,Vector2(0,45+90*i))
				s.box(Vector3(.112,.238,.18),Y*.346,R)
				s.box(Vector3(.044,.242,.184),Y*.346,P)
				s.end()
		"Storm pennants":
			s.stuff=M.CLOTH
			s.tube([X*-.871+Y*.334,Y*.215+Z*.09,X*.871+Y*.334],.016,.016,B)
			for i in 5:
				var d:=i-2
				var pos:=Vector3(d*.323,.014+.045*absf(d),.09-.028*absf(d))
				s.box(Vector3(.026,.428,.021),pos,[R,T,P][i%3],Z*(4*d),Vector2(10,1))
				s.box(Vector3(.17,.046,.029),pos+Y*.11,D)
		"Cargo pulley":
			s.stuff=M.IRON
			s.cyl(.16,.16,.098,Z*.052,A,12,X*90)
			Q.hoop(s,Z*.1,.173,.027,B)
			for d:float in [-1,1]:
				s.tube([X*d*.176+Z*.103,X*d*.176+Z*.103-Y*(.62+.13*d)],.024,.024,B)
				Q.hoop(s,X*d*.176+Z*.106-Y*(.67+.13*d),.047,.019,I)
			s.box(Vector3(.09,.38,.045),Z*.173+Y*.11,D)
			s.ball(Vector3.ONE*.038,Z*.203,C)
			s.tube([Y*.27,Y*.27+Z*.19],.041,.041,I)

static func quilt(s:Sculpt)->void:
	s.stuff=M.CLOTH
	for j in 5:
		for i in 4:
			var p:=Vector3(.247*(i-1.5),.244*(j-2),0)
			s.box(Vector3(.246,.243,.047),p,[T,D,R][(i+j)%3])
			s.box(Vector3(.131,.131,.05),p,[B,P,A][(i+2*j)%3],Z*45)
	for d:float in [-1,1]:
		s.box(Vector3(1.03,.032,.051),Y*.61*d,B)
		s.box(Vector3(.032,1.22,.051),X*.497*d,B)

static func bowl(s:Sculpt,p:Vector3)->void:
	s.stuff=M.STONE
	s.lathe([Vector2(.062,0),Vector2(.129,.082),Vector2(.122,.088),Vector2(.052,.014)],p,C)
	s.cyl(.104,.107,.009,p+Y*.063,A,10)
	s.tube([p+Y*.08,p+Y*.16+X*.194],.011,.008,D)

static func shelter(s:Sculpt,key:String)->void:
	match key:
		"Rocking cradle":
			for d:float in [-1,1]:
				var p:=X*.39*d
				s.tube([p-Z*.371+Y*.138,p-Z*.166+Y*.047,p+Y*.035,p+Z*.166+Y*.047,p+Z*.371+Y*.138],.037,.037,W,6)
				s.box(Vector3(.052,.481,.353),p+Y*.282,T,O,Vector2(1,1.38))
				s.ball(Vector3.ONE*.049,p+Y*.55,A)
				s.box(Vector3(.812,.054,.051),Vector3(0,.389,.216*d),W)
				for i in 9:s.cyl(.017,.017,.233,Vector3((i-4)*.081,.148,.206*d),W,5)
			s.box(Vector3(.785,.095,.438),Y*.132,D)
			s.ball(Vector3(.338,.089,.208),Y*.224,P,.029)
			s.box(Vector3(.379,.073,.365),X*.125+Y*.283,R)
		"Toy sailboat":
			hull(s,Y*.054)
		"Quilt pallet":
			s.stuff=M.CLOTH
			s.box(Vector3(.947,.147,1.83),Y*.074,B)
			s.ball(Vector3(.444,.102,.254),Y*.218-Z*.621,P,.075)
			s.begin(Y*.174+Z*.264,0,1,Vector2(-90,0))
			quilt(s)
			s.end()
		"Supper for two":
			s.cyl(.375,.376,.047,O,W,12)
			bowl(s,Vector3(-.167,.05,.067))
			bowl(s,Vector3(.121,.05,-.065))
			s.ball(Vector3(.128,.063,.071),Vector3(.12,.107,.18),B,.032)
		"Chipped ewer":
			s.stuff=M.STONE
			s.lathe([Vector2(.128,0),Vector2(.187,.076),Vector2(.212,.257),Vector2(.104,.413),Vector2(.119,.542),Vector2(.097,.534),Vector2(.074,.439)],O,T,10)
			s.tube([X*.139+Y*.161,X*.295+Y*.217,X*.308+Y*.412,X*.107+Y*.433],.024,.03,C,6)
			s.cyl(.105,.104,.012,Y*.542,D)
			Q.hoop(s,Y*.263,.209,.014,B,true)
			s.tube([Z*.183+Y*.302,Z*.116+Y*.408+X*.023,Z*.105+Y*.443-X*.015,Z*.119+Y*.537],.004,.009,D)
		"Kindling stack":
			for j in 3:
				for i in 4-j:
					var at:=Vector3((i-1.5+j*.5)*.175,.09+j*.151,-.33+.027*i)
					s.stuff=M.BARK
					var h:=.648+.051*((i+2*j)%3)
					s.cyl(.091,.086,h,at,D,7,X*90)
					s.stuff=M.WOOD
					s.cyl(.075,.076,.008,at+Z*h,B,7,X*90)
					s.cyl(.027,.029,.006,at+Z*(h+.008),W,5,X*90)
			for d:float in [-1,1]:
				s.tube([X*.332*d+Z*.048,Y*.489+Z*.048+X*.13*d],.019,.016,B)
			s.tube([X*-.13+Y*.489+Z*.048,X*.13+Y*.489+Z*.048],.017,.017,B)

static func home(s:Sculpt,key:String)->void:
	match key:
		"Patchwork cover":
			quilt(s)
			s.tube([X*-.611+Y*.618,X*.611+Y*.618],.032,.032,W,7)
			for i in 13:
				var a:=X*((i-6)*.076)-Y*.62
				s.tube([a,a-Y*(.075+.025*(i%2))],.013,.006,B)
		"Hooded coat":
			s.box(Vector3(.81,.082,.091),Y*.477+Z*.045,W)
			s.stuff=M.CLOTH
			s.box(Vector3(.537,.951,.197),Z*.184-Y*.117,T,O,Vector2(.749,1))
			s.ball(Vector3(.201,.233,.182),Y*.413+Z*.202,T,.045)
			s.ball(Vector3(.147,.164,.061),Y*.411+Z*.336,D,.036)
			for d:float in [-1,1]:
				s.box(Vector3(.144,.681,.143),X*.302*d+Z*.18,T,Z*21*d)
				s.box(Vector3(.15,.071,.152),X*.411*d+Z*.18,B,Z*21*d)
				s.tube([X*.151*d+Y*.253+Z*.279,Z*.288+Y*.076],.017,.017,B)
			for j in 4:s.ball(Vector3.ONE*.022,Y*(.066-.101*j)+Z*.296,A,0,0)
		"Family keepsakes":
			for j in 3:
				var x:=(j-1)*.391
				var p:=Vector3(x,-.104*absf(j-1),.046)
				s.box(Vector3(.347,.414,.091),p,W)
				s.box(Vector3(.291,.365,.023),p+Z*.053,[T,R,B][j])
				s.ball(Vector3(.078,.095,.015),p+Y*.043+Z*.066,D)
				s.ball(Vector3(.124,.056,.015),p-Y*.09+Z*.066,D)
				s.tube([p-X*.136+Y*.206,p+Y*.351,p+X*.136+Y*.206],.011,.011,B)
		"Flood tally":
			s.box(Vector3(.354,1.285,.07),Z*.035,W)
			s.box(Vector3(.362,.492,.077),Z*.037-Y*.395,T)
			for j in 6:
				var p:=Vector3(-.078,.505-.18*j,.089)
				s.tube([p,p+X*(.112+.028*(j%3))],.016,.015,P,4)
				s.ball(Vector3.ONE*.027,p+X*.193,A,0,0)
			s.tube([Vector3(-.21,-.151,.081),Vector3(.213,-.151,.081)],.024,.024,R)
