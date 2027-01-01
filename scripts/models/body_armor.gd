extends RefCounted
## Hero fittings in the imported rig's rest metres. Only immutable meshes are shared.
const STEEL := Color(.21,.27,.31,2+Sculpt.Stuff.IRON)
const EDGE := Color(.56,.61,.62,2+Sculpt.Stuff.IRON)
const BRASS := Color(.65,.42,.19,2+Sculpt.Stuff.BRONZE)
const HIDE := Color(.28,.135,.076,2+Sculpt.Stuff.CLOTH)
const WELT := Color(.10,.058,.044,2+Sculpt.Stuff.CLOTH)
const WOOL := Color(.11,.17,.255,2+Sculpt.Stuff.CLOTH)
const RUSSET := Color(.36,.067,.041,2+Sculpt.Stuff.CLOTH)
const LEAF := Color(.18,.29,.115,2+Sculpt.Stuff.BARK)
const BARK := Color(.28,.17,.09,2+Sculpt.Stuff.BARK)
static var library := {}
var s: Sculpt

func fit(rig: Skeleton3D, hero: StringName, look: Dictionary) -> void:
	if hero==&"barrow_knight" and look.get("head",&"class")==&"class":
		var old := rig.find_child("head_barrow_knight",true,false)
		if old:
			old.hide()
			_mount(rig,"head","BurialHelm",_helm,true)
	if look.get("outfit",&"class")!=&"class" or hero==&"grief_binder":
		return
	match hero:
		&"barrow_knight": _mount(rig,"chest","BarrowCuirass",_knight)
		&"wreck_captain":
			_undercoat(rig)
			_mount(rig,"chest","SalvageBaldric",_captain)
		&"stormcaller": _mount(rig,"chest","StormMantle",_storm)
		&"ogham_seer": _mount(rig,"chest","BriarMantle",_seer)
		_: return
	_mount(rig,"hips",String(hero)+"Belt",_belt.bind(hero))
	if hero in [&"wreck_captain",&"barrow_knight"]:
		for side in ["l","r"]:
			_mount(rig,"shin_"+side,String(hero)+"Greave",_greave.bind(hero==&"wreck_captain"),true)

# The Captain borrows the Knight outfit. Tuck only its rigid, fully weighted
# shoulder pieces underneath the new shells. Leave the shared rig and sockets alone.
func _undercoat(rig: Skeleton3D) -> void:
	var outfit := rig.find_child("outfit_barrow_knight",true,false) as MeshInstance3D
	if not outfit or not outfit.skin: return
	var skin := outfit.skin.duplicate() as Skin
	for i in skin.get_bind_count():
		var joint := skin.get_bind_name(i)
		if joint==&"" and skin.get_bind_bone(i)>=0:
			joint = rig.get_bone_name(skin.get_bind_bone(i))
		if joint in [&"pauldron_r",&"pauldron_l"]:
			skin.set_bind_pose(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.19),Vector3.DOWN*.056)*skin.get_bind_pose(i))
	outfit.skin = skin

func _mount(rig: Skeleton3D, bone: String, id: String, build: Callable, local := false) -> void:
	var index := rig.find_bone(bone)
	if index<0: return
	if not library.has(id):
		s = Sculpt.new(723)
		s.floor_dark = 0
		s.worn_edges = false
		s.continuous_tubes = true
		build.call()
		library[id] = s.mesh(.08)
	var socket := BoneAttachment3D.new()
	rig.add_child(socket)
	socket.bone_name = bone
	var piece := MeshInstance3D.new()
	piece.name = id
	piece.mesh = library[id]
	if not local:
		piece.transform = rig.get_bone_global_rest(index).affine_inverse()
	socket.add_child(piece)

func _stud(p: Vector3, r := .009, color := BRASS) -> void:
	s.ball(Vector3(r,r,r*.64),p,color,0,1)

func _band(path: Array, across: Vector3, color: Color, trim: Color, wire := .004) -> void:
	var upper := []
	var lower := []
	for p: Vector3 in path:
		upper.append(p+across)
		lower.append(p-across)
	for i in range(1,path.size()):
		var a: Vector3 = path[i-1]+Vector3.FORWARD*.005
		var b: Vector3 = path[i]+Vector3.FORWARD*.005
		s.quad(lower[i-1],a,b,lower[i],color.darkened(.22))
		s.quad(a,upper[i-1],upper[i],b,color)
		s.quad(lower[i],upper[i],upper[i-1],lower[i-1],color)
	s.tube(upper,wire,wire,trim,7)
	s.tube(lower,wire,wire,trim,7)

func _brooch(p: Vector3, r: float, metal: Color) -> void:
	_stud(p,r,WELT)
	var loop := []
	for i in 35:
		var a := .28+5.72*i/34
		loop.append(p+Vector3(sin(a),-cos(a),-.56)*r*.88)
	s.tube(loop,.12*r,.12*r,metal,8)
	for i in [0,34]:
		_stud(loop[i],.19*r,metal)
	s.tube([p+Vector3(-.52,.92,-.63)*r,p+Vector3(.39,-1.36,-.69)*r],.115*r,.026*r,metal,7)

func _helm() -> void:
	# The visor overhangs the recessed slit. A pointed comb replaces the horns.
	s.ball(Vector3(.127,.159,.147),Vector3(0,.022,0),WELT,0,2)
	for top in [true,false]:
		var last := []
		var rows := [[.026,.148,.186],[.038,.155,.192],[.064,.149,.174],[.139,.127,.139],[.193,.071,.089],[.216,.008,.010]] if top else [[-.168,.084,.122],[-.155,.109,.139],[-.058,.135,.178],[-.014,.142,.182]]
		for row: Array in rows:
			var ring := []
			for i in 41:
				var a := TAU*i/40
				var keel := pow(maxf(0,cos(a)),14)
				var p := Vector3(sin(a)*row[1],row[0]-.017*keel,-cos(a)*row[2]-.033*keel)
				ring.append(p)
				if i>0 and not last.is_empty():
					s.quad(last[i-1],ring[i-1],p,last[i],STEEL)
			if row==rows.front() or row==rows.back():
				s.tube(ring,.006,.006,BRASS,8)
			last = ring
	s.tube([Vector3(0,-.175,-.155),Vector3(0,-.028,-.218),Vector3(0,.023,-.229),Vector3(0,.126,-.184),Vector3(0,.231,-.016),Vector3(0,.143,.129)],.008,.016,EDGE,9)
	for side: float in [-1,1]:
		for i in 4:
			var x := .03+.019*i
			var p := Vector3(side*x,-.055+.005*i,-.181+.005*i+.003*i*i)
			s.tube([p,p+Vector3(-.008*side,-.066+.008*i,.021)],.005,.003,WELT,6)
			_stud(p+Vector3(0,.013,0),.0045)
		s.layer = Sculpt.Layer.GLOW
		s.tube([Vector3(.018*side,-.003,-.162),Vector3(.088*side,.012,-.123)],.004,.002,Color(.27,.83,.77))
		s.layer = Sculpt.Layer.SOLID

func _knight() -> void:
	for side: float in [-1,1]:
		var path := [Vector3(.106*side,1.69,-.144),Vector3(.153*side,1.60,-.193),Vector3(.123*side,1.48,-.209),Vector3(.172*side,1.38,-.155)]
		_band(path,Vector3(.028,0,.012*side),WELT,BRASS,.003)
		for j in [1,2]:
			_stud(path[j]+Vector3.FORWARD*.011,.012)
	for i in 3:
		var rim := []
		for j in 21:
			var t := (j-10)/10.0
			rim.append(Vector3(.219*t,1.26+.055*i+.078*absf(t),-.211-.014*i+.123*t*t))
		_band(rim,Vector3(0,.028,.003),STEEL,EDGE,.003)
		for j in [3,17]:
			_stud(rim[j]+Vector3.FORWARD*.008)

func _captain() -> void:
	var strap := [Vector3(-.18,1.686,-.116),Vector3(-.16,1.595,-.193),Vector3(-.096,1.49,-.212),Vector3(0,1.389,-.228),Vector3(.087,1.302,-.189),Vector3(.19,1.205,-.135)]
	_band(strap,Vector3(.041,.033,0),HIDE,WELT,.007)
	_brooch(strap[2]+Vector3.FORWARD*.02,.055,BRASS)
	for j in range(3,5):
		for side: float in [-1,1]:
			_stud(strap[j]+Vector3(.026*side,.022*side,-.009),.007)
	for i in 3:
		var path := []
		for j in 17:
			var t := (j-8)/8.0
			path.append(Vector3(.214*t,1.585+.029*i+.062*t*t,-.219+.083*t*t-.008*i))
		_band(path,Vector3.UP*.021,RUSSET,WELT,.004)

func _storm() -> void:
	for side: float in [-1,1]:
		# Fan the mantle back from the raised collar, leaving the arms clear.
		for j in 4:
			var a := Vector3(.113*side,1.75-.026*j,-.109)
			var b := Vector3((.19+.029*j)*side,1.79-.054*j,.011)
			var c := Vector3((.264+.036*j)*side,1.59-.069*j,.229)
			var fold := Vector3((.196+.023*j)*side,1.656-.034*j,.084)
			for panel in [[a,b,c,fold],[fold,c,b,a]]:
				s.quad(panel[0],panel[1],panel[2],panel[3],WOOL)
			s.tube([a,b,c],.008,.003,EDGE,7)
		var lapel := [Vector3(.094*side,1.451,-.234),Vector3(.17*side,1.559,-.213),Vector3(.226*side,1.652,-.119),Vector3(.18*side,1.794,-.048),Vector3(.15*side,1.816,.098)]
		_band(lapel,Vector3(.035,0,.038*side),WOOL,EDGE,.004)
		_stud(lapel[1]+Vector3.FORWARD*.014,.022,EDGE)
		for i in 3:
			var p := Vector3(.14*side,1.38-.047*i,-.209)
			_stud(p,.011,EDGE)
			s.tube([p,Vector3(.068*side,p.y-.016,-.217),Vector3(0,p.y-.047,-.229)],.006,.004,BRASS,7)
	for i in 2:
		var links := []
		for j in 25:
			var t := (j-12)/12.0
			links.append(Vector3(.165*t,1.48-.045*i+(.073+.045*i)*t*t,-.25+.016*t*t))
		s.tube(links,.004,.004,EDGE,7)
	_brooch(Vector3(0,1.421,-.247),.033,BRASS)

func _seer() -> void:
	for side: float in [-1,1]:
		var branch := [Vector3(.165*side,1.43,-.142),Vector3(.285*side,1.536,-.063),Vector3(.357*side,1.635,.013),Vector3(.439*side,1.677,.09)]
		s.tube(branch,.029,.004,BARK,9)
		for i in [1,2]:
			var tip: Vector3 = branch[i]+Vector3(.108*side,.028,.012)
			s.tube([branch[i],tip],.016,.002,BARK,8)
			for j in 3:
				_stud(tip+Vector3(-.033*side,.013*j,-.015),.009,RUSSET)
		for j in 7:
			var root := Vector3(side*(.118+.025*j),1.57-.011*j,-.242+.013*j)
			var end := root+Vector3(side*(.013+.016*j),-.17-.066*sin(j*1.5),.034)
			var ridge := root.lerp(end,.45)+Vector3.FORWARD*.037
			var edge := Vector3(.034*side,.015,0)
			for sign_x: float in [-1,1]:
				var p := ridge+edge*sign_x+Vector3.BACK*.021
				var color := BARK if j%3==0 else LEAF
				s.quad(root,p,end,ridge,color)
				s.quad(root,ridge,end,p,color)
			s.tube([root,ridge,end],.005,.001,BRASS if j%3==0 else BARK,6)
	_brooch(Vector3(-.124,1.472,-.267),.046,BRASS)

func _greave(captain: bool) -> void:
	# Local +Y travels towards the ankle, +Z points out of the shin.
	var metal := BRASS if captain else EDGE
	for y: float in [.094,.153,.354]:
		var r := .102 if y<.2 else .079
		s.lathe([Vector2(r-.01,0),Vector2(r,.006),Vector2(r,.036),Vector2(r-.006,.042)],Vector3.UP*y,HIDE if captain else STEEL,18)
		s.cyl(r+.002,r+.002,.005,Vector3.UP*(y+.009),metal,18)
	if captain:
		s.lathe([Vector2(.094,0),Vector2(.117,.018),Vector2(.113,.084),Vector2(.1,.09)],Vector3.UP*.048,WELT,20)
		s.cyl(.116,.117,.009,Vector3.UP*.074,HIDE,20)
	else:
		s.tube([Vector3(0,.019,.089),Vector3(0,.123,.108),Vector3(0,.35,.079),Vector3(0,.429,.069)],.015,.005,STEEL,8)
		for d: float in [-1,1]:
			s.tube([Vector3(.065*d,.038,.071),Vector3(0,.126,.114),Vector3(-.018*d,.173,.104)],.008,.003,BRASS,7)

func _belt(hero: StringName) -> void:
	var high := hero==&"stormcaller"
	var y := 1.186 if high else (1.119 if hero==&"ogham_seer" else 1.157)
	var path := []
	for j in 33:
		var a := TAU*j/32
		var back := .162 if hero==&"ogham_seer" else .183
		path.append(Vector3(.241*sin(a),y+.02*sin(a),-(.215 if cos(a)>0 else back)*cos(a)))
	_band(path,Vector3.UP*.031,RUSSET if hero==&"wreck_captain" else HIDE,WELT,.005)
	var buckle := Vector3(0,y,-.228)
	var x := Vector3.RIGHT*.042
	var up := Vector3.UP*.033
	s.tube([buckle-x-up,buckle-x+up,buckle+x+up,buckle+x-up,buckle-x-up],.007,.007,EDGE if high else BRASS,8)
	s.tube([buckle-x,buckle+x],.004,.003,BRASS)
	for i in range(1,5):
		_stud(path[i]+Vector3.FORWARD*.01,.0055,WELT)
	var d := -1.0 if hero==&"wreck_captain" else 1.0
	var p := Vector3(.173*d,y-.066,-.174)
	s.pen = Transform3D(Basis(Vector3.UP,-.59*d),p)
	s.pen.basis = s.pen.basis.scaled_local(Vector3(1,1,.64))
	s.lathe([Vector2(.028,-.075),Vector2(.067,-.059),Vector2(.076,-.019),Vector2(.062,.024),Vector2(.051,.042),Vector2(.056,.058)],Vector3.ZERO,HIDE,15)
	s.cyl(.06,.059,.009,Vector3.UP*.036,WELT,16)
	for i in 10:
		var n := Vector3(sin(i*TAU/10),0,cos(i*TAU/10))
		s.tube([n*.037-Vector3.UP*.069,n*.075-Vector3.UP*.023,n*.056+Vector3.UP*.037],.003,.005,WELT)
	s.tube([Vector3(0,.073,.011),Vector3(0,.051,-.061),Vector3(0,.001,-.081)],.016,.009,HIDE)
	_stud(Vector3(0,.004,-.088),.01)
	s.pen = Transform3D.IDENTITY
