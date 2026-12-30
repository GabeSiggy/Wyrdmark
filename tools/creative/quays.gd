extends RefCounted
## Small signs of trade at Glassmere and domestic life in the flooded streets.
## Local +Z faces the viewer. Keep each recipe a single cached prop.
const QUAY := ["Catch tray","Glass float","Crab pot","Balance scales","Mooring bollard","Oar pair"]
const QUAY_WALL := ["Fishmonger sign","Smoked fish line","Float garland","Tide gauge"]
const STREET := ["Baker basket","Soup kettle","Mended boots","Wash tub","Dyers bench","Market handcart"]
const STREET_WALL := ["Courtyard laundry","Shutter planter","Debt slate","Copper pan rack"]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const M := Sculpt.Stuff
const WOOD := Color("825333")
const DARK := Color("382725")
const GOLD := Color("cc9550")
const BRINE := Color("387577")
const PEARL := Color("d1d6ba")
const RED := Color("ab4937")
const ROPE := Color("b58d5a")
const METAL := Color("47464b")
const COPPER := Color("a35734")

static func hoop(s:Sculpt,at:Vector3,r:float,thick:float,hue:Color,flat:=false)->void:
	var points:=[]
	for i in 13:
		var a:=i*TAU/12
		points.append(at+(X*cos(a)+(Z if flat else Y)*sin(a))*r)
	s.tube(points,thick,thick,hue,4)

static func fish(s:Sculpt,at:Vector3,angle:float)->void:
	s.begin(at,0,1,Vector2(0,angle))
	s.stuff=M.BONE
	s.ball(Vector3(.235,.09,.054),O,BRINE,0,1)
	s.ball(Vector3(.193,.055,.05),Y*-.026+X*.021,PEARL,0,1)
	s.box(Vector3(.092,.17,.023),X*-.23,BRINE,Z*-90,Vector2(1.95,1))
	s.ball(Vector3.ONE*.015,Vector3(.155,.018,.04),DARK,0,0)
	for i in 3:
		s.tube([X*(i*.055-.08)+Y*.061+Z*.04,X*(i*.055-.064)+Z*.056],.01,.004,GOLD,4)
	s.end()

static func buoy(s:Sculpt,at:Vector3,r:float,hue:Color)->void:
	s.stuff=M.BRONZE
	s.ball(Vector3.ONE*r,at,hue,0,1)
	s.stuff=M.ROPE
	for i in 3:
		s.begin(at,60*i)
		hoop(s,O,r,.012,ROPE)
		s.end()
	hoop(s,at,r,.014,ROPE,true)
	s.cyl(r*.29,r*.19,.065,at+Y*(r-.01),WOOD,7)
	hoop(s,at+Y*(r+.074),.035,.012,ROPE)

static func tray(s:Sculpt)->void:
	s.stuff=M.WOOD
	for i in 5:s.box(Vector3(1,.052,.15),Vector3(0,.026,.16*(i-2)),WOOD)
	for d:float in [-1,1]:
		s.box(Vector3(1,.144,.04),Vector3(0,.104,.38*d),DARK)
		s.box(Vector3(.04,.18,.72),Vector3(.48*d,.122,0),WOOD)

static func dock(s:Sculpt,key:String)->void:
	match key:
		"Catch tray":
			tray(s)
			for i in 4:
				s.begin(Vector3(.03*(i%2),.112,(i-1.5)*.17),(-1 if i%2 else 1)*12,1.12,Vector2(-90,0))
				fish(s,O,0)
				s.end()
		"Glass float":
			buoy(s,Y*.235,.23,BRINE)
		"Crab pot":
			s.stuff=M.ROPE
			for i in 6:hoop(s,Y*(.02+i*.086),.425-.03*i,.017,WOOD,true)
			for i in 12:
				s.begin(O,30*i)
				s.tube([Z*.425+Y*.02,Z*.276+Y*.45,Z*.118+Y*.409,Z*.09+Y*.24],.014,.009,ROPE)
				s.end()
			hoop(s,Y*.41,.118,.014,DARK,true)
			hoop(s,Y*.24,.09,.012,DARK,true)
		"Balance scales":
			s.stuff=M.BRONZE
			s.cyl(.198,.154,.07,O,METAL)
			s.cyl(.04,.019,.78,Y*.07,GOLD)
			s.ball(Vector3.ONE*.052,Y*.85,GOLD)
			s.tube([X*-.4+Y*.71,X*.4+Y*.81],.026,.026,GOLD)
			for d:float in [-1,1]:
				var p:=X*(.395*d)+Y*(.76+d*.05)
				for j in 3:
					s.tube([p,p-Y*.34+X.rotated(Y,j*TAU/3)*.17],.008,.008,GOLD,4)
				s.cyl(.064,.18,.073,p-Y*.41,COPPER,10)
				hoop(s,p-Y*.337,.172,.009,GOLD,true)
		"Mooring bollard":
			s.stuff=M.IRON
			s.cyl(.32,.26,.09,O,METAL)
			s.cyl(.16,.15,.56,Y*.09,METAL)
			s.cyl(.21,.195,.091,Y*.65,COPPER)
			s.tube([X*-.33+Y*.52,X*.33+Y*.52],.045,.045,METAL,7)
			s.stuff=M.ROPE
			for i in 4:hoop(s,Y*(.13+.068*i),.19,.035,ROPE,true)
		"Oar pair":
			s.stuff=M.WOOD
			for d:float in [-1,1]:
				s.begin(X*(d*.13)+Y*.039,8*d,1,Vector2(90,0))
				s.cyl(.031,.026,1.42,-Y*.82,WOOD)
				s.box(Vector3(.155,.54,.049),Y*.68,BRINE,O,Vector2(1.48,1))
				s.box(Vector3(.209,.049,.054),Y*.838,GOLD)
				s.cyl(.046,.04,.15,-Y*.96,DARK)
				s.end()
		"Fishmonger sign":
			s.stuff=M.WOOD
			s.box(Vector3(.96,.47,.077),Z*.06,DARK)
			s.box(Vector3(.89,.404,.023),Z*.103,WOOD)
			for d:float in [-1,1]:
				s.tube([X*.36*d+Y*.23+Z*.06,Y*.48],.017,.017,ROPE)
				s.ball(Vector3.ONE*.028,Vector3(d*.397,.15,.118),GOLD)
			s.begin(Z*.17,0,1.34)
			fish(s,O,0)
			s.end()
		"Smoked fish line","Float garland":
			s.stuff=M.ROPE
			var line:=[]
			for i in 5:
				var p:=Vector3(.3*(i-2),.028*pow(i-2,2),.15)
				line.append(p)
				if i in [0,4]:s.tube([p,p-Z*.15],.031,.03,DARK)
				if i in [1,3]:continue
				if key=="Float garland":
					buoy(s,p-Y*.2,.124,BRINE if i%2 else GOLD)
				else:
					s.tube([p,p-Y*.135],.009,.009,ROPE)
					fish(s,p-Y*.35,-90+(i%3-1)*8)
			s.stuff=M.ROPE
			s.tube(line,.017,.017,ROPE)
		"Tide gauge":
			s.stuff=M.WOOD
			s.box(Vector3(.23,1.84,.082),Z*.041,BRINE)
			for i in 18:
				s.box(Vector3(.176 if i%3==0 else .084,.026,.016),Vector3(0 if i%3==0 else -.046,.097*(i-8.5),.086),RED if i>=14 else PEARL)
			for d:float in [-1,1]:s.ball(Vector3.ONE*.028,Y*.878*d+Z*.079,GOLD)

static func street(s:Sculpt,key:String)->void:
	match key:
		"Baker basket":
			s.stuff=M.ROPE
			s.cyl(.257,.327,.26,O,WOOD,12)
			for i in 6:hoop(s,Y*(.024+.047*i),.269+.012*i,.023,ROPE,true)
			for i in 3:
				s.begin(Vector3(.153*(i-1),.337,.02*(i%2)),0,.86,Vector2(0,-17*(i-1)))
				s.ball(Vector3(.094,.25,.117),O,GOLD,.05,1)
				for j in 3:
					s.box(Vector3(.10,.018,.024),Vector3(0,.059*j,.107-j*.008),WOOD,Z*18)
				s.end()
		"Soup kettle":
			s.stuff=M.IRON
			s.lathe([Vector2(.18,0),Vector2(.29,.11),Vector2(.28,.26),Vector2(.23,.317),Vector2(.245,.34)],O,METAL,10)
			s.cyl(.221,.224,.014,Y*.341,COPPER,10)
			hoop(s,Y*.333,.234,.019,GOLD,true)
			for d:float in [-1,1]:hoop(s,X*(d*.286)+Y*.22,.062,.014,DARK)
			s.tube([Y*.354+X*.09,Y*.58+X*.32],.018,.027,WOOD,6)
			for i in 6:s.ball(Vector3(.037,.018,.024),Y*.357+X.rotated(Y,i*2.4)*(.06+.019*i),PEARL if i%2 else RED,0,0)
		"Mended boots":
			for d:float in [-1,1]:
				s.begin(X*.113*d+Z*.045*d,d*14)
				s.stuff=M.CLOTH
				s.ball(Vector3(.094,.078,.18),Y*.097+Z*.056,WOOD,.03,1)
				s.box(Vector3(.173,.034,.318),Y*.017+Z*.058,DARK)
				s.cyl(.083,.11,.242,Y*.076-Z*.046,WOOD)
				s.cyl(.126,.106,.074,Y*.261-Z*.046,DARK)
				for i in 3:s.tube([Vector3(-.055,.159+i*.034,.036),Vector3(.055,.171+i*.034,.036)],.009,.009,ROPE,4)
				s.end()
		"Wash tub":
			s.stuff=M.WOOD
			s.cyl(.34,.426,.396,O,WOOD,12)
			for i in 2:hoop(s,Y*(.079+i*.235),.36+.05*i,.025,METAL,true)
			s.cyl(.398,.398,.01,Y*.398,BRINE,12)
			s.begin(Y*.46+Z*.06,23,1,Vector2(-26,0))
			s.box(Vector3(.29,.66,.036),O,DARK)
			for i in 10:s.box(Vector3(.234,.024,.037),Y*(i-4)*.051+Z*.018,ROPE)
			s.end()
		"Dyers bench":
			s.stuff=M.WOOD
			for d:float in [-1,1]:
				s.box(Vector3(.096,.54,.41),X*.48*d+Y*.27,DARK)
			s.box(Vector3(1.3,.082,.54),Y*.58,WOOD)
			s.box(Vector3(1.1,.086,.075),Y*.22,WOOD)
			s.stuff=M.CLOTH
			for i in 3:
				var tint:Color=[BRINE,RED,GOLD][i]
				var p:=X*(i-1)*.35+Y*.636
				s.box(Vector3(.303,.036,.555),p,tint)
				s.box(Vector3(.303,.28+.082*i,.033),p+Z*.27-Y*(.13+.041*i),tint)
				s.box(Vector3(.305,.022,.037),p+Z*.27-Y*(.22+.082*i),PEARL)
		"Market handcart":
			s.stuff=M.WOOD
			s.begin(Y*.48,0,1.25)
			tray(s)
			s.end()
			s.box(Vector3(1.63,.083,.088),Y*.41,METAL)
			for d:float in [-1,1]:
				s.begin(X*.734*d+Y*.408,90)
				hoop(s,O,.373,.038,DARK)
				for i in 4:s.box(Vector3(.71,.033,.058),O,WOOD,Z*i*45)
				s.cyl(.079,.079,.167,-Z*.084,COPPER,8,X*90)
				s.end()
				s.box(Vector3(.068,.092,1.91),Vector3(.385*d,.478,.452),WOOD,X*-6)
				s.box(Vector3(.067,.48,.068),Vector3(.385*d,.24,-.27),DARK)
		"Courtyard laundry":
			s.stuff=M.ROPE
			s.tube([Vector3(-.95,.39,0),Vector3(-.95,.39,.1),Vector3(0,.29,.1),Vector3(.95,.39,.1),Vector3(.95,.39,0)],.016,.016,ROPE)
			for i in 3:
				s.begin(Vector3(.608*(i-1),.29+.064*abs(i-1),.1),0,1,Vector2(0,(i-1)*6))
				s.stuff=M.CLOTH
				var tint:Color=[PEARL,BRINE,RED][i]
				var h:=.51+.139*i
				for j in 5:s.box(Vector3(.104,h,.023),Vector3((j-2)*.1,-h*.5,.013*(j%2)),tint,Y*(11 if j%2 else -11))
				for d:float in [-1,1]:s.box(Vector3(.029,.108,.043),X*.18*d,WOOD)
				s.box(Vector3(.499,.032,.036),-Y*(h-.072)+Z*.019,GOLD)
				s.end()
		"Shutter planter":
			s.stuff=M.WOOD
			s.box(Vector3(1.34,1.18,.106),Z*.054,DARK)
			for i in 8:s.box(Vector3(.142,1.054,.061),X*(i-3.5)*.15+Z*.132,BRINE)
			for d:float in [-1,1]:
				for k:float in [-1,1]:
					s.box(Vector3(.55,.067,.048),Vector3(.31*d,k*.36,.186),WOOD)
				s.box(Vector3(.067,.86,.042),Vector3(.31*d,0,.184),WOOD,Z*32*d)
			s.box(Vector3(1.24,.255,.291),Vector3(0,-.526,.32),COPPER,O,Vector2(1.11,1.14))
			for i in 11:
				var p:=Vector3((i-5)*.107,-.403,.382)
				s.tube([p,p+Vector3(.032,.103+.063*(i%3),.087)],.047,.004,Color("658443"),5)
				s.ball(Vector3.ONE*.043,p+Vector3(.016,.09+.044*(i%3),.065),GOLD if i%2 else RED,.11,0)
		"Debt slate":
			s.stuff=M.WOOD
			s.box(Vector3(.75,.88,.084),Z*.042,WOOD)
			s.box(Vector3(.63,.75,.019),Z*.09,METAL)
			s.box(Vector3(.72,.042,.134),Z*.115-Y*.393,DARK)
			for i in 4:
				for j in 4-i:
					s.box(Vector3(.013,.094,.009),Vector3(-.204+j*.071,.234-i*.156,.101),PEARL,Z*(j*3-7))
				s.box(Vector3(.102,.013,.009),Vector3(.169,.234-i*.156,.101),GOLD)
			s.tube([Vector3(-.266,-.356,.141),Vector3(-.137,-.356,.141)],.017,.017,PEARL)
		"Copper pan rack":
			s.stuff=M.WOOD
			s.box(Vector3(1.38,.118,.087),Y*.31+Z*.044,DARK)
			for i in 3:
				var p:=Vector3(.43*(i-1),-.146+.057*(i%2),.158)
				s.stuff=M.IRON
				s.tube([X*p.x+Y*.31,X*p.x+Y*.31+Z*.181],.023,.022,GOLD)
				s.box(Vector3(.058,.512,.041),p+Y*.23,METAL)
				s.stuff=M.BRONZE
				s.cyl(.145,.201,.077,p-Z*.04,COPPER,12,X*90)
				hoop(s,p+Z*.04,.198,.012,GOLD)

static func build(key:String,parent:Node)->MeshInstance3D:
	var s:=Sculpt.new(621)
	if key in QUAY or key in QUAY_WALL:dock(s,key)
	else:street(s,key)
	return s.commit(parent,.03,1.0,false)
