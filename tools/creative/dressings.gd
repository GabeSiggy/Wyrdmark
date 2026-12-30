extends RefCounted
## Forge only. The front of a hanging faces local +Z. All parts bake into one mesh.
const Ferry = preload("ferry.gd")
const Quays = preload("quays.gd")
const GROUND := [
	"Oak barrel", "Barrel on its side", "Open brine barrel", "Quayside barrel pair",
	"Pilgrim bag", "Flour bags", "Open coin bag", "Rope bucket",
	"Ledger book", "Book stack", "Open book", "Scroll bundle",
	"Broken flagstones", "Mossy rocks", "Beach pebbles", "Fallen masonry",
	"Skull", "Scattered bones", "Lost pilgrim skeleton", "Skull cairn",
	"Candle stubs", "Broken cart wheel", "Bottle cluster", "Tackle chest",
] + Quays.QUAY + Quays.STREET + Ferry.LANDING + Ferry.SHELTER
const WALL := [
	"Torn tapestry", "Narrow pennant", "Fishing net", "Drying herbs",
	"Book shelf", "Apothecary shelf", "Votive shelf", "Bone shrine",
	"Wall chains", "Gaol keys", "Iron grille", "Boarded opening",
	"Bell bracket", "Hanging tools", "Candle sconce", "Wall wheel",
] + Quays.QUAY_WALL + Quays.STREET_WALL + Ferry.SIGNS + Ferry.HOME
const OAK := Color("815334")
const TAR := Color("442d23")
const IRON := Color("474643")
const BRASS := Color("c29154")
const PAPER := Color("d4bb88")
const BONE := Color("ccbb97")
const INK := Color("211d1b")
const MOSS := Color("56643c")
const ROPE := Color("b38c59")
const WINE := Color("813a35")
const SEA := Color("346365")
const ROCK := Color("767875")
const O := Vector3.ZERO
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const M := Sculpt.Stuff

static func build(key:String, parent:Node) -> MeshInstance3D:
	if key in Ferry.ALL:return Ferry.build(key,parent)
	if key in Quays.QUAY or key in Quays.QUAY_WALL or key in Quays.STREET or key in Quays.STREET_WALL:
		return Quays.build(key,parent)
	var s:=Sculpt.new(473)
	if key in WALL:
		_hanging(s,key)
	else:
		_ground(s,key)
	return s.commit(parent,0.03,1.0,false)

static func _barrel(s:Sculpt, open:bool) -> void:
	s.stuff=M.WOOD
	var rings:=[Vector2(.33,0),Vector2(.38,.21),Vector2(.4,.5),Vector2(.38,.79),Vector2(.33,1)]
	if open:
		rings.append_array([Vector2(.30,1),Vector2(.34,.84)])
	s.lathe(rings,O,OAK,8)
	for i in 16:
		s.begin(O,22.5*i)
		s.tube(rings.map(func(r:Vector2): return Vector3(0,r.y,r.x)),.006,.006,TAR,3)
		s.end()
	s.stuff=M.IRON
	for y:float in [.09,.44,.85]:
		var a:=.4-.23*absf(.5-y)
		if y==.44:a=.407
		s.cyl(a+.025,a+.025,.06,Y*y,IRON,8)
	if open:
		s.cyl(.319,.319,.018,Y*.91,SEA,8)
	else:
		s.cyl(.045,.045,.018,Vector3(.14,1,0),BRASS,7)

static func _sack(s:Sculpt, open:bool) -> void:
	s.stuff=M.CLOTH
	var lip:=.17 if open else .064
	s.lathe([Vector2(.18,0),Vector2(.26,.12),Vector2(.23,.32),Vector2(lip,.45),Vector2(lip+.045,.52)],O,ROPE,7)
	s.stuff=M.ROPE
	s.cyl(lip+.025,lip+.021,.036,Y*.435,TAR,7)
	if open:
		s.stuff=M.GOLD
		for i in 12:
			var at:=X.rotated(Y,i*2.4)*(.046*sqrt(i))
			s.cyl(.039,.039,.013,at+Y*(.55-.003*i),BRASS,7,Vector3(i%4*6,0,i%3*5))

static func _book(s:Sculpt, hue:Color) -> void:
	s.stuff=M.CLOTH
	s.box(Vector3(.31,.064,.42),Y*.044,PAPER)
	for h:float in [.006,.082]:
		s.box(Vector3(.34,.012,.44),Y*h,hue)
	s.box(Vector3(.03,.084,.44),Vector3(-.154,.044,0),hue)
	s.stuff=M.BRONZE
	for z:float in [-.15,.15]:
		s.box(Vector3(.052,.092,.019),Vector3(-.15,.044,z),BRASS)
	s.box(Vector3(.09,.006,.09),Y*.09,BRASS,Vector3(0,45,0))

static func _skull(s:Sculpt) -> void:
	s.stuff=M.BONE
	s.ball(Vector3(.118,.119,.135),Y*.156,BONE,.045,1)
	s.box(Vector3(.145,.082,.087),Vector3(0,.075,.061),BONE,O,Vector2(1.21,1))
	s.box(Vector3(.121,.029,.093),Vector3(0,.022,.06),BONE)
	for side:float in [-1,1]:
		s.ball(Vector3(.038,.039,.028),Vector3(side*.053,.137,.111),INK,0,0)
	s.ball(Vector3(.014,.025,.013),Vector3(0,.095,.117),INK,0,0)
	for i in 6:
		s.box(Vector3(.015,.025,.012),Vector3((i-2.5)*.018,.042,.111),PAPER)

static func _bone(s:Sculpt, a:Vector3,b:Vector3) -> void:
	s.stuff=M.BONE
	s.tube([a,b],.019,.015,BONE,5)
	for at in [a,b]:
		s.ball(Vector3(.036,.029,.033),at,BONE,.16,0)

static func _skeleton(s:Sculpt) -> void:
	s.begin(Vector3(0,.14,-.76),-13,1,Vector2(-85,0))
	_skull(s)
	s.end()
	_bone(s,Vector3(0,.06,-.75),Vector3(0,.055,-.09))
	for side:float in [-1,1]:
		for i in 7:
			var z:float=-.62+.052*i
			var w:=side*(.155-.003*absf(i-3)*absf(i-3))
			s.tube([Vector3(0,.06,z),Vector3(w,.08,z),Vector3(w,.177,z),Vector3(.035*side,.227,z-.018)],.013,.008,BONE,5)
		s.ball(Vector3(.093,.044,.097),Vector3(side*.086,.065,-.09),BONE,.19,0)
		_bone(s,Vector3(0,.068,-.65),Vector3(.15*side,.064,-.64))
		var elbow:=Vector3(.34*side,.039,-.39)
		var knee:=Vector3(.135*side,.048,.34)
		_bone(s,Vector3(.15*side,.064,-.64),elbow)
		_bone(s,elbow,Vector3(side*.23,.04,-.135))
		_bone(s,Vector3(.088*side,.059,-.05),knee)
		_bone(s,knee,Vector3(.19*side,.034,.76))
		_bone(s,Vector3(.19*side,.034,.76),Vector3(.31*side,.05,.84))

static func _bottle(s:Sculpt,hue:Color) -> void:
	s.stuff=M.BRONZE
	s.lathe([Vector2(.073,0),Vector2(.08,.19),Vector2(.033,.245),Vector2(.032,.33),Vector2(.043,.35)],O,hue,6)
	s.cyl(.027,.026,.03,Y*.35,OAK)
	s.box(Vector3(.074,.077,.012),Vector3(0,.129,.075),PAPER)

static func _wax(s:Sculpt,h:float) -> void:
	s.stuff=M.WAX
	s.cyl(.055,.049,h,O,PAPER,7)
	s.cyl(.005,.005,.024,Y*h,INK,4)
	s.ball(Vector3(.011,h*.32,.012),Vector3(.024,h*.7,.044),PAPER,.06,0)

static func _wheel(s:Sculpt,broken:bool) -> void:
	s.stuff=M.WOOD
	s.cyl(.097,.09,.16,Y*-.08,OAK)
	for i in (9 if broken else 12):
		s.begin(O,i*30.0)
		s.box(Vector3(.55,.052,.054),X*.28,OAK)
		s.box(Vector3(.076,.079,.299),X*.545,TAR)
		s.end()
	s.stuff=M.IRON
	s.cyl(.05,.05,.18,Y*-.09,IRON)

static func _ground(s:Sculpt,key:String) -> void:
	match key:
		"Oak barrel", "Open brine barrel": _barrel(s,key=="Open brine barrel")
		"Barrel on its side":
			s.begin(Y*.4-Z*.5,15,1,Vector2(90,0))
			_barrel(s,false)
			s.end()
		"Quayside barrel pair":
			for side:float in [-1,1]:
				s.begin(X*side*.4,30*side,.9+.1*side)
				_barrel(s,side<0)
				s.end()
		"Pilgrim bag","Open coin bag": _sack(s,key=="Open coin bag")
		"Flour bags":
			for i in 3:
				s.begin(Vector3(.466*i,0,.22*(i%2)),i*32,.98-.06*i,Vector2(0,(i-1)*-11))
				_sack(s,false)
				s.end()
		"Rope bucket":
			s.stuff=M.WOOD
			s.lathe([Vector2(.18,0),Vector2(.235,.44),Vector2(.21,.44),Vector2(.16,.04)],O,OAK)
			s.stuff=M.ROPE
			s.tube([X*-.23+Y*.38,Vector3(-.163,.58,0),Y*.65,Vector3(.163,.58,0),X*.23+Y*.38],.018,.018,ROPE)
			s.stuff=M.IRON
			for i in 2:
				s.cyl(.197+.037*i,.202+.037*i,.035,Y*(.06+.29*i),IRON)
		"Ledger book": _book(s,WINE)
		"Book stack":
			for i in 4:
				s.begin(Y*.092*i,[0,12,-9,3][i],1-.035*i)
				_book(s,[SEA,WINE,TAR,MOSS][i])
				s.end()
		"Open book":
			s.stuff=M.CLOTH
			for side:float in [-1,1]:
				s.begin(O,0,1,Vector2(0,side*9))
				s.box(Vector3(.33,.02,.44),X*.165*side,TAR)
				s.box(Vector3(.315,.045,.42),X*.1575*side+Y*.033,PAPER)
				for i in 8:
					s.box(Vector3(.16+.024*(i%4),.002,.005),Vector3(.154*side,.056,i*.039-.146),TAR)
				s.end()
			s.box(Vector3(.02,.005,.53),Y*.06,WINE)
		"Scroll bundle":
			for i in 3:
				s.begin(Vector3(.112*(i-1),.062+.096*(i%2),-.19+i*.015),0,1,Vector2(90,0))
				s.cyl(.061,.061,.42,O,PAPER)
				s.cyl(.065,.065,.036,Y*.16,WINE)
				s.cyl(.022,.022,.004,Y*.42,OAK)
				s.end()
		"Broken flagstones","Fallen masonry":
			s.stuff=M.STONE
			for i in 7:
				if key=="Broken flagstones":
					var at:=X.rotated(Y,2.4*i)*sqrt(i)*.31
					s.box(Vector3(.46,.079,.34),at,s.vary(ROCK,.23),Vector3(i%2*3,i*29,i),Vector2(.81,.91))
				else:
					var at:=Vector3((i%3-1)*.51,floorf(i/3.0)*.234,(i%2)*.13)
					s.box(Vector3(.5,.25,.34),at,s.vary(ROCK,.23),Vector3(i%2*7,i*19,3*i),Vector2(.94,.97))
		"Mossy rocks","Beach pebbles","Skull cairn":
			s.stuff=M.ROCK
			var pebble:=key=="Beach pebbles"
			for i in (19 if pebble else 8):
				var at:=X.rotated(Y,2.4*i)*sqrt(i)*.27
				var r:=Vector3(.32,.21,.273)*(.44 if pebble else 1.0)*(1-.027*i)
				s.ball(r,at+Y*r.y*.66,s.vary(ROCK,.23),.25,0)
				if key=="Mossy rocks": s.ball(r*Vector3(.88,.42,.72),at+Y*r.y*1.38,MOSS,.22,0)
			if key=="Skull cairn":
				s.begin(Y*.296,-13)
				_skull(s)
				s.end()
		"Skull": _skull(s)
		"Scattered bones":
			for i in 8:
				s.begin(X.rotated(Y,2.4*i)*sqrt(i)*.19,i*53)
				_bone(s,Z*-.17,Z*.21)
				s.end()
		"Lost pilgrim skeleton": _skeleton(s)
		"Candle stubs","Bottle cluster":
			for i in 5:
				s.begin(X.rotated(Y,2.4*i)*sqrt(i)*.137,i*15,1-.08*i)
				if key=="Candle stubs": _wax(s,.24-.036*i)
				else: _bottle(s,[SEA,MOSS,OAK,SEA,TAR][i])
				s.end()
		"Broken cart wheel": _wheel(s,true)
		"Tackle chest":
			s.stuff=M.WOOD
			for i in 4:
				s.box(Vector3(.94,.1,.52),Y*i*.105,s.vary(OAK))
			s.stuff=M.IRON
			for x:float in [-.36,.36]:
				s.box(Vector3(.066,.435,.54),X*x+Y*.155,IRON)
			s.box(Vector3(.103,.16,.032),Y*.202+Z*.271,BRASS)
			s.cyl(.024,.024,.02,Y*.2+Z*.285,INK,6,Vector3(90,0,0))

static func _ring(s:Sculpt,at:Vector3,rx:float,ry:float,thick:float,hue:Color) -> void:
	var path:=[]
	for i in 13:
		var a:=i*TAU/12
		path.append(at+Vector3(rx*cos(a),ry*sin(a),0))
	s.tube(path,thick,thick,hue,4)

static func _hanging(s:Sculpt,key:String) -> void:
	match key:
		"Torn tapestry","Narrow pennant":
			var wide:=key=="Torn tapestry"
			var width:=1.44 if wide else .52
			s.stuff=M.WOOD
			s.cyl(.038,.038,width+.23,Vector3(-width*.5-.115,0,.053),OAK,7,Vector3(0,0,-90))
			s.stuff=M.CLOTH
			for i in 12:
				var h:float=1.7-.07*((i*7)%5) if wide else 1.55-.074*absf(i-5.5)
				var x:=width*((i+.5)/12-.5)
				var z:=.074+.027*cos(i*PI/2)
				var hue:=BRASS if i in [0,11] else (WINE if wide else SEA)
				s.box(Vector3(width/12+.002,h,.031),Vector3(x,-h*.5,z),hue)
				s.box(Vector3(width/12,.043,.035),Vector3(x,-.43-.69*absf(x),z),BRASS)
		"Fishing net":
			s.stuff=M.ROPE
			for i in 10:
				var nodes:=[]
				var cross_nodes:=[]
				for j in 10:
					nodes.append(Vector3(.19*i,-.14*j-.23*sin(i*PI/9),.06))
					cross_nodes.append(Vector3(.19*j,-.14*i-.23*sin(j*PI/9),.06))
				s.tube(nodes,.009,.009,ROPE,3)
				s.tube(cross_nodes,.009,.009,ROPE,3)
				if i%2==0: s.ball(Vector3(.055,.082,.05),nodes.back(),TAR,.12,0)
		"Drying herbs":
			s.stuff=M.WOOD
			s.box(Vector3(1.12,.069,.09),O,OAK)
			for i in 5:
				s.stuff=M.ROPE
				var peg:=X*(i*.215-.43)+Z*.08
				s.tube([peg,peg-Y*.19],.011,.012,ROPE)
				s.stuff=M.CLOTH
				for j in 6:
					var tip:=peg+X*(j-2.5)*.033-Y*(.49+.05*((j+i)%4))
					s.tube([peg-Y*.15,tip],.008,.029,MOSS if i%2 else ROPE,4)
		"Book shelf","Apothecary shelf","Votive shelf","Bone shrine":
			s.stuff=M.WOOD
			s.box(Vector3(1.38,.068,.38),Z*.19,TAR)
			for side:float in [-1,1]:
				s.tube([Vector3(side*.53,-.31,.035),Vector3(side*.53,-.029,.335)],.038,.038,OAK,4)
			for i in 5:
				s.begin(Vector3((i-2)*.258,.035,.19),i*5-10,.83)
				match key:
					"Bone shrine": _skull(s)
					"Book shelf":
						for j in 3:
							var scale_by:=.76+.035*((i+2*j)%4)
							s.begin(Vector3(.125-.083*j,.22*scale_by,0),0,scale_by,Vector2(90,-90))
							_book(s,[SEA,TAR,WINE,MOSS,TAR][(i+j)%5])
							s.end()
					"Apothecary shelf": _bottle(s,[SEA,MOSS,OAK,SEA,WINE][i])
					"Votive shelf": _wax(s,.15+.038*((i*7)%5))
				s.end()
		"Wall chains","Gaol keys":
			s.stuff=M.IRON
			s.box(Vector3(.81,.076,.07),O,IRON)
			for i in 3:
				var peg:=X*(i-1)*.29+Z*.09
				s.cyl(.022,.022,.12,peg-Z*.07,BRASS,5,Vector3(90,0,0))
				if key=="Wall chains":
					for j in (6+i*2):
						_ring(s,peg-Y*(.07+.128*j),.05 if j%2 else .02,.078,.014,IRON)
				else:
					_ring(s,peg-Y*.069,.062,.069,.014,BRASS)
					var end:=peg-Y*(.36+i*.048)
					s.tube([peg-Y*.138,end],.016,.016,BRASS)
					s.box(Vector3(.085,.057,.023),end+X*.026,BRASS)
		"Iron grille","Boarded opening":
			s.stuff=M.WOOD
			s.box(Vector3(1.13,1.27,.034),O,INK)
			for side:float in [-1,1]:
				s.box(Vector3(.11,1.41,.12),X*side*.56,TAR)
				s.box(Vector3(1.09,.11,.12),Y*side*.65,TAR)
			if key=="Iron grille":
				s.stuff=M.IRON
				for i in 7: s.cyl(.028,.028,1.25,Vector3(.146*(i-3),-.625,.035),IRON,5)
				s.box(Vector3(1.1,.075,.04),Z*.071,IRON)
			else:
				for i in 5:
					s.box(Vector3(1.34,.17,.051),Y*(i-2)*.247+Z*(.094+.06*(i%2)),s.vary(OAK),Vector3(0,0,6 if i%2 else -4))
		"Bell bracket","Candle sconce":
			s.stuff=M.IRON
			s.box(Vector3(.13,.45,.068),O,IRON)
			s.tube([Y*.174,Y*.174+Z*.34],.035,.032,IRON)
			s.stuff=M.BRONZE
			if key=="Bell bracket":
				s.lathe([Vector2(.21,0),Vector2(.155,.068),Vector2(.121,.264),Vector2(.046,.344)],Z*.313-Y*.168,BRASS)
				s.ball(Vector3.ONE*.061,Z*.313-Y*.19,IRON)
			else:
				s.cyl(.078,.125,.062,Z*.275+Y*.164,BRASS)
				s.begin(Z*.275+Y*.226)
				_wax(s,.24)
				s.end()
		"Hanging tools":
			s.stuff=M.WOOD
			s.box(Vector3(1.1,.11,.086),O,OAK)
			for i in 3:
				var peg:=X*(i-1)*.36+Z*.119
				s.stuff=M.WOOD
				s.cyl(.023,.023,.58,peg-Y*.52,OAK)
				s.stuff=M.IRON
				s.box(Vector3(.26,.11,.125),peg,IRON)
				if i!=1: s.box(Vector3(.089,.212,.134),peg+X*.114-Y*.05,IRON,O,Vector2(.85,.56))
		"Wall wheel":
			s.begin(Z*.097,0,1,Vector2(90,0))
			_wheel(s,false)
			s.end()

## Test the masonry itself (58 cm wide), excluding the projecting coping on top.
## Work in the wall frame so a turned or scaled wall still accepts either face.
static func mount(w,origin:Vector3,ray:Vector3,ground_hit:Variant) -> Variant:
	var nearest:=INF if ground_hit==null else origin.distance_to(ground_hit)
	var pose:Variant=null
	var size:float=w.size_factor
	var item:AABB=w.footprint(w.ghost)
	for i in w.actors.size():
		var wall:MeshInstance3D=w.actors[i]
		if not wall.visible:continue
		var key:String=w.layout.items[i][0]
		if not (key.begins_with("Wall / ") or key.begins_with("Low wall / ")):continue
		var local:=wall.to_local(origin)
		var travel:=wall.global_basis.inverse()*ray
		var side:=signf(local.z)
		if absf(local.z)<.29 or side*travel.z>=-.00001:continue
		var at:=local+travel*((side*.29-local.z)/travel.z)
		var height:=1.0 if key.begins_with("Low") else 3.0
		if absf(at.x)>2 or at.y<0 or at.y>height:continue
		var distance:=origin.distance_to(wall.to_global(at))
		if distance>=nearest:continue
		nearest=distance
		var half:=item.size*size*.5/wall.global_basis.get_scale()
		if half.x>2 or half.y>height*.5:
			pose=false
			continue
		if w.snap: at=at.snapped(Vector3(.25,.25,0))
		at.x=clampf(at.x,-2+half.x,2-half.x)
		at.y=clampf(at.y,half.y,height-half.y)
		var orient:=wall.global_basis.orthonormalized()
		if side<0:orient=orient*Basis(Y,PI)
		orient=orient.scaled(Vector3.ONE*size)
		var back:=item.get_center()
		back.z=item.position.z
		pose=Transform3D(orient,wall.to_global(at)-orient*back)
	return pose
