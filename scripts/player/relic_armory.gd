extends "res://scripts/player/armory.gd"
## One factory per weapon. Family selects the existing combat rig, never damage or reach.
const FAMILIES := ["sword","axe","hammer","glaive","staff"]
const SETS := ["Salt Court","Glassmere","Cairnmoor"]
const NAMES := [
	"The Keelbreaker","Widow's Sound","Nine Knells","The Drowned Choir","Eye of the Gale",
	"Amberwake","Antler Crown","Orchard of Hours","The Last Harvest","Still Autumn",
	"Gravetithe","Cinder Maw","The Black Belfry","Pike of the Pyre","Saint of Ash",
	"Locksplitter","Briar Corsair","Ashen Mutiny","Scales of Oran","Gloaming Bough","Widow Lantern",
	"The Last Light","Marrow Reaper","Ember Sentence","Sunshard","Tidewing","Twin Regents","Jade Wake","Blood Wake"]
const LANTHORN := 21
const Finish := preload("res://scripts/player/captain_finish.gd")
var binding := WOOD
const BOSS_IDS := {&"senan":15,&"oran":18,&"nine":2,&"dahan":4,&"lanthorn":LANTHORN}
const LOOKS := {&"locksplitter":15,&"orans_scales":18,&"nine_knells":2,&"gale_eye":4,&"last_light":LANTHORN,
	&"the_keelbreaker":0,
	&"widows_sound":1,
	&"the_drowned_choir":3,
	&"amberwake":5,
	&"antler_crown":6,
	&"orchard_of_hours":7,
	&"the_last_harvest":8,
	&"still_autumn":9,
	&"gravetithe":10,
	&"cinder_maw":11,
	&"the_black_belfry":12,
	&"pike_of_the_pyre":13,
	&"saint_of_ash":14,
	&"briar_corsair":16,
	&"ashen_mutiny":17,
	&"gloaming_bough":19,
	&"widow_lantern":20,
	&"marrow_reaper":22,
	&"ember_sentence":23,
	&"sunshard":24,
	&"tidewing":25,
	&"twin_regents":26,
	&"jade_wake":27,
	&"blood_wake":28,
}


const MARROW := 22
const JADE := 27
const NEW_FAMILIES := [3,0,0,0,1,5,5]
const NEW_COURTS := [1,2,1,0,1,0,2]


static func family_of(index: int) -> int:
	if index>=MARROW: return NEW_FAMILIES[index-MARROW]
	return index%5 if index<15 else (5 if index<18 else 4)


static func court_of(index: int) -> int:
	if index>=MARROW: return NEW_COURTS[index-MARROW]
	if index==LANTHORN: return 3
	return index%3 if index>=15 else floori(index/5.0)


static func fits(index: int, hero: StringName) -> bool:
	if index==LANTHORN: return hero in [&"stormcaller",&"ogham_seer"]
	return hero==_hero(index)


static func _hero(index: int) -> StringName:
	if index>=JADE: return &"wreck_captain"
	if index>=MARROW: return &"barrow_knight"
	if index>=18: return &"ogham_seer"
	if index>=15: return &"wreck_captain"
	return &"stormcaller" if index%5==4 else &"barrow_knight"
const PALETTE := [
	["132f3d","26838d","dbaf68","b7f5ed","42ffea"],
	["30202d","9e3b24","f0ad46","ffe5a0","ff9f28"],
	["201a30","67203a","ad8292","eacbcd","ff355c"],
	["172629","287967","c49149","c4e2be","ffda43"]]
var body: Color
var enamel: Color
var filigree: Color
var edge: Color
var fire: Color
var court: int


static func selection() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--relic="):
			var code := arg.trim_prefix("--relic=")
			if code.is_valid_int() and int(code)>=1 and int(code)<=NAMES.size():
				return int(code)-1
	return -1


func forge(index: int, offhand := false) -> ArrayMesh:
	assert(index>=0 and index<NAMES.size())
	court = court_of(index)
	var palette: Array = PALETTE[court]
	body = Color(Color(palette[0]),2+Sculpt.Stuff.IRON)
	enamel = Color(Color(palette[1]),2+Sculpt.Stuff.IRON)
	filigree = Color(Color(palette[2]),2+Sculpt.Stuff.BRONZE)
	edge = Color(Color(palette[3]),2+Sculpt.Stuff.IRON)
	fire = Color(palette[4])
	if Finish.selected()!=Finish.Pass.ORIGINAL:
		var gear := Finish.new(411)
		gear.design = index
		gear.family = family_of(index)
		gear.palette = palette
		gear.pistol = offhand
		gear.worn = Finish.selected()==Finish.Pass.WORN
		gear.floor_dark = 0.0
		gear.worn_edges = false
		gear.continuous_tubes = true
		s = gear
		binding = Color(WOOD,2+Finish.CORD)
		enamel.a = 2+Finish.ENAMEL
		edge.a = 2+Finish.HONED
	if index>=JADE:
		if offhand: _ghost_pistol()
		else: _wake()
		return _finish(index)
	if index>=15 and index<MARROW and index!=LANTHORN:
		if index>=18:
			_crook()
		elif offhand:
			_flintlock()
		else:
			_duelist()
		return _finish(index)
	var kind := family_of(index)
	var foot: float = [-0.34,-0.34,-0.34,-0.61,-0.68][kind]
	var neck: float = [0.32,0.95,0.94,1.04,0.56][kind]
	_wrap(-0.337,0.108,binding)
	if foot < -0.35:
		s.cyl(0.019,0.025,-0.33-foot,Vector3.UP*foot,body,12)
	s.cyl(0.026,0.036,neck-0.107,Vector3.UP*0.107,body,16)
	for j in 4:
		var a := TAU*j/4.0
		var path := []
		for k in 31:
			var t := k/30.0
			var theta := a+sin(t*PI*3.0)*0.45
			path.append(Vector3(cos(theta)*(0.026+t*0.01),lerpf(0.12,neck,t),sin(theta)*(0.026+t*0.01)))
		s.tube(path,0.003,0.005,filigree,6)
	for y: float in [foot,0.118,neck-0.09,neck-0.05,neck-0.01]:
		s.lathe([Vector2(0.034,0),Vector2(0.044,0.008),Vector2(0.043,0.016),Vector2(0.032,0.021)],Vector3.UP*y,filigree,14)
	s.ball(Vector3(0.044,0.059,0.044),Vector3.UP*(foot-0.027),filigree,0,1)
	s.cyl(0.002,0.031,0.105,Vector3.UP*(foot-0.14),edge,7)
	if index>=MARROW:
		_legend(index)
		return _finish(index)
	match kind:
		0: _sword()
		1: _axe()
		2: _hammer()
		3: _pole()
		4:
			if index==LANTHORN:
				_lanthorn()
			else:
				_staff()
	return _finish(index)


func _finish(index: int) -> ArrayMesh:
	if s is Finish and not s.pistol:
		_ferrule(s.family)
	var result := s.mesh(0.18,1.55)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scripts/player/relic_light.gdshader")
	glow.set_shader_parameter("court",court)
	result.surface_set_material(result.get_surface_count()-1,glow)
	result.resource_name = NAMES[index]
	return result


# A raised lip and recessed lozenges where the binding meets the shaft.
func _ferrule(kind: int) -> void:
	var h := .135 if kind==4 else .129
	var radius := .039 if kind==5 else .034
	var count: int = [6,8,10,6][court]
	s.lathe([Vector2(radius+.004,0),Vector2(radius,.006),Vector2(radius,.033),Vector2(radius+.004,.039)],Vector3.UP*h,body,24)
	for offset: float in [.002,.036]:
		s.cyl(radius+.005,radius+.005,.003,Vector3.UP*(h+offset),filigree,24)
	for i in count:
		var a := TAU*i/count
		var n := Vector3(cos(a),0,sin(a))
		var p := n*radius+Vector3.UP*(h+.020)
		var x := n.cross(Vector3.UP)*.008
		var y := Vector3.UP*.013
		s.tube([p-y,p+x,p+y,p-x,p-y],.0018,.0018,filigree,6)
		s.ball(Vector3.ONE*.004,p,enamel)


# Paired cross sections describe a solid, double-bevelled blade. Width can vary
# independently from the centreline, including at hooks and broken teeth.
func _blade(rows: Array, sign_x := 1.0, depth := 0.034, tint := Color.TRANSPARENT) -> void:
	var base := body if tint==Color.TRANSPARENT else tint
	var old := []
	var ridge := []
	for row: Vector3 in rows:
		var center := Vector3(row.x*sign_x,row.y,0)
		var width := Vector3.RIGHT*maxf(row.z,0.001)
		var z := Vector3.BACK*minf(depth,row.z*0.84)
		var ring := [center-width,center-width*0.72+z*0.6,center+z,center+width*0.72+z*0.6,center+width,center+width*0.72-z*0.6,center-z,center-width*0.72-z*0.6]
		if old.is_empty():
			for i in 8:
				s.tri(center,ring[(i+1)%8],ring[i],base)
		else:
			for i in 8:
				var j := (i+1)%8
				var c := edge if i in [0,3,4,7] else base
				s.quad(old[i],old[j],ring[j],ring[i],c)
		old = ring
		ridge.append(center+z)
	var top: Vector3 = (old[0]+old[4])*0.5
	for i in 8:
		s.tri(top,old[i],old[(i+1)%8],base)
	if ridge.size()>2:
		for side: float in [1,-1]:
			var line := []
			for v: Vector3 in ridge:
				line.append(Vector3(v.x,v.y,v.z*side))
			s.tube(line,0.006,0.001,filigree,6)
			s.layer = Sculpt.Layer.GLOW
			for j in range(1,line.size()):
				var u: Vector3 = line[j-1]
				var v: Vector3 = line[j]
				var lift := Vector3.BACK*side*0.004
				s.tube([u.lerp(v,0.12)+lift,u.lerp(v,0.77)+lift],0.0032,0.0009,fire,5)
			s.layer = Sculpt.Layer.SOLID


func _halo(at: Vector3, r: float, thick: float, color: Color, start := 0.0, arc := TAU) -> void:
	var path := []
	var steps := 16 if r<0.03 else 48
	for i in range(steps+1):
		var a := start+arc*i/steps
		path.append(at+Vector3(cos(a),sin(a),0)*r)
	s.tube(path,thick,thick if arc==TAU else 0.001,color,8)


func _jewel(at: Vector3, r: float, rays := 8) -> void:
	_halo(at,r*1.08,r*0.15,filigree)
	s.ball(Vector3(r,r*1.08,r*0.70),at,enamel,0,1)
	for i in rays:
		var a := i*TAU/rays
		var dir := Vector3(cos(a),sin(a),0)
		s.tube([at+dir*r*1.37,at+dir*r*0.85+Vector3.BACK*r*0.5],r*0.12,r*0.025,filigree,6)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1,1]:
		_halo(at+Vector3.BACK*r*0.46*side,r*0.75,r*0.035,fire)
		var center := at+Vector3.BACK*r*0.71*side
		match court:
			0:
				for j in 3:
					var a := TAU*j/3.0
					var v := Vector3(cos(a),sin(a),0)
					_halo(center+v*r*0.22,r*0.27,r*0.047,fire,a+0.9,5.0)
			1:
				for j in 5:
					var a := TAU*j/5.0
					var v := Vector3(cos(a),sin(a),0)
					s.ball(Vector3(0.23,0.088,0.065)*r,center+v*r*0.31,fire,0,1,Vector3(0,0,rad_to_deg(a)))
			2:
				s.ball(Vector3(0.19,0.53,0.17)*r,center,fire,0,1)
	s.layer = Sculpt.Layer.SOLID


func _sword() -> void:
	for d: float in [-1,1]:
		match court:
			0:
				_blade([Vector3(0.05,0.29,0.05),Vector3(0.105,0.57,0.071),Vector3(0.139,0.86,0.061),Vector3(0.127,1.11,0.095),Vector3(0.067,1.39,0.063),Vector3(0,1.57,0.001)],d)
				_blade([Vector3(0.05,0.38,0.045),Vector3(0.21,0.5,0.076),Vector3(0.26,0.67,0.002)],d,0.045,enamel)
				_halo(Vector3(0,0.94,0.038*d),0.115,0.009,filigree)
			1:
				for i in 5:
					var y := 0.41+0.155*i
					var x := 0.22-0.024*i
					_blade([Vector3(0.036,y,0.034),Vector3(x*0.64,y+0.12,0.063),Vector3(x,y+0.3,0.002)],d,0.026,enamel if i%2==0 else filigree)
			2:
				_blade([Vector3(0.04,0.3,0.04),Vector3(0.106,0.6,0.1),Vector3(0.1,1.03,0.092),Vector3(0.145,1.18,0.125),Vector3(0.135,1.22,0.039),Vector3(0.18,1.44,0.002)],d,0.059)
				for j in 4:
					var y := 0.63+j*0.115
					s.tube([Vector3(0.02*d,y,0.036),Vector3(0.154*d,y+0.06,0.052)],0.011,0.002,filigree,7)
		var hook := -0.16 if court==2 else 0.18
		s.tube([Vector3(0,0.34,0),Vector3(0.19*d,0.38,0),Vector3(0.31*d,0.36+hook,0)],0.048,0.001,filigree,9)
	if court!=0:
		_blade([Vector3(0,0.32,0.068),Vector3(0,0.77,0.09),Vector3(0,1.25,0.064),Vector3(0,1.62,0.002)],1,0.061,enamel)
	else:
		_jewel(Vector3(0,0.94,0),0.054)
	for z: float in [-0.055,0.055]:
		_jewel(Vector3(0,0.42,z),0.073)


func _axe() -> void:
	for d: float in [-1,1]:
		if court==1 and d<0:
			_blade([Vector3(0.045,0.87,0.045),Vector3(0.14,0.99,0.09),Vector3(0.26,1.34,0.002)],d,0.05,filigree)
			continue
		var r: float = [0.35,0.435,0.31][court]
		var y: float = [0.62,0.48,0.72][court]
		_blade([Vector3(r*1.11,y,0.002),Vector3(r*0.88,0.82,0.078),Vector3(r*0.74,1.04,0.113),Vector3(r*0.88,1.19,0.076),Vector3(r*1.12,1.36,0.002)],d,0.054)
		_blade([Vector3(0.03,0.84,0.03),Vector3(r*0.44,0.95,0.118),Vector3(r*0.75,1.15,0.052),Vector3(r*0.89,1.23,0.004)],d,0.042,enamel)
		for i in 4:
			var h := 0.82+0.066*i
			var p := Vector3(d*r*0.69,h,0)
			var q := Vector3(d*(r*0.36-i*0.018),h+(-0.14 if court==2 else 0.135),0)
			s.tube([p,q],0.029,0.001,filigree,7)
		if court==2:
			for i in 3:
				_blade([Vector3(0.12+i*0.052,1.06,0.042),Vector3(0.08+i*0.044,1.27+i*0.05,0.001)],d,0.03,enamel)
		s.tube([Vector3(0,0.77,0),Vector3(d*0.08,0.86,0),Vector3(d*r*0.83,0.95,0)],0.029,0.01,filigree,8)
	_blade([Vector3(0,0.89,0.067),Vector3(0,1.13,0.041),Vector3(0,1.39 if court==2 else 1.22,0.001)])
	for z: float in [-0.052,0.052]:
		_jewel(Vector3(0,0.98,z),0.086,12)


func _hammer() -> void:
	var center := Vector3.UP*FACE_Y
	var sides: int = [12,6,8][court]
	for d: float in [-1,1]:
		var axis := Vector3.RIGHT*d
		var spin := Vector3(0,0,-90*d)
		s.lathe([Vector2(0.115,0),Vector2(0.15,0.11),Vector2(0.136,0.17),Vector2(0.192,0.212),Vector2(0.172,FACE_X-0.02)],center,body,sides,spin)
		s.cyl(0.17,0.155,0.02,center+axis*(FACE_X-0.02),edge,sides,spin)
		if s is Finish:
			# Countersunk pins sit behind the striking plane.
			for i in sides:
				var a := TAU*(i+.5)/sides
				var p := center+axis*(FACE_X-.004)+Vector3(0,cos(a),sin(a))*.116
				s.cyl(.012,.010,.003,p,body,10,spin)
				s.cyl(.006,.006,.0035,p,filigree,8,spin)
		for x: float in [0.097,0.161,0.21,0.237]:
			var r := 0.155 if x<0.2 else 0.194
			s.cyl(r,r,0.012,center+axis*x,filigree,sides,spin)
		for i in 12:
			var a := i*TAU/12
			var v := Vector3(0,cos(a),sin(a))
			s.tube([center+axis*0.093+v*0.149,center+axis*0.155+v*0.148,center+axis*0.21+v*0.192],0.014,0.007,enamel,6)
		if court==0:
			_halo(center+Vector3.BACK*d*0.13,0.121,0.014,filigree)
			for k in 4:
				var a := PI*(k+1)*0.2
				s.ball(Vector3.ONE*0.014,center+Vector3(0.12*cos(a),0.12*sin(a),d*0.145),edge)
		elif court==1:
			for j in 3:
				var x := d*(0.045+0.057*j)
				s.tube([center+Vector3(x,0.08,0),center+Vector3(x,0.18+j*0.022,0),center+Vector3(x*0.68,0.35-j*0.032,0)],0.04,0.001,filigree,7)
		else:
			s.box(Vector3(0.135,0.37,0.32),center+axis*0.155,body)
			for j in 3:
				s.box(Vector3(0.038,0.095+j*0.019,0.285),center+Vector3(d*(0.097+j*0.05),0.198,0),filigree if j==1 else enamel)
		_jewel(center+Vector3.BACK*d*0.145,0.085)
	if court==0:
		s.lathe([Vector2(0.108,0),Vector2(0.095,0.036),Vector2(0.061,0.066),Vector2(0.053,0.155)],Vector3.UP*0.66,filigree,20)
	else:
		_blade([Vector3(0,1.01,0.085),Vector3(0,1.19,0.065),Vector3(0,1.4,0.002)],1,0.065,enamel)


func _lanthorn() -> void:
	# Old Lanthorn's head is part of one skinned mesh. The horn bounds locate
	# the bronze cage and separate its wisp from those on the shepherd's crook.
	var boss := (load("res://assets/models/wispmire/old_lanthorn.glb") as PackedScene).instantiate()
	var source := (boss.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).mesh
	var parts := {}
	for i in source.get_surface_count():
		parts[source.surface_get_material(i).resource_name] = i
	var horn: PackedVector3Array = source.surface_get_arrays(parts["Horn"])[Mesh.ARRAY_VERTEX]
	var bounds := AABB(horn[0],Vector3.ZERO)
	for p in horn:
		bounds = bounds.expand(p)
	var pivot := bounds.get_center()
	for part in ["Iron","Hairy","Horn","Eyes"]:
		var data := source.surface_get_arrays(parts[part])
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var color := Color(.31,.19,.085,2+Sculpt.Stuff.BRONZE)
		if part in ["Horn","Eyes"]:
			s.layer = Sculpt.Layer.GLOW
			color = Color("ffcf44",0.0) if part=="Horn" else Color("fffad3",0.0)
		for i in range(0,indices.size(),3):
			var a := verts[indices[i]]-pivot
			if part=="Hairy":
				# The cape ends well below the rush hat.
				if a.y<0.06:
					continue
				color = Color(.22,.14,.065,2+Sculpt.Stuff.WOOD)
			elif absf(a.x)>0.20 or absf(a.z)>0.20 or a.y< -0.24:
				continue
			var center := Vector3.UP*0.705
			var face := Vector3(-.73,.73,-.73)
			if part=="Hairy":
				# Keep the silhouette while clearing the Seer's sightline.
				face *= Vector3(.64,1,.64)
			var b := center+(verts[indices[i+2]]-pivot)*face
			var c := center+(verts[indices[i+1]]-pivot)*face
			s.tri(center+a*face,b,c,color)
			if part=="Hairy":
				# In first person we see the underside of the rushes.
				s.tri(center+a*face,c,b,color)
	boss.free()
	s.layer = Sculpt.Layer.SOLID
	# Splayed bronze ferrule under the lantern foot.
	s.lathe([Vector2(.033,0),Vector2(.048,.04),Vector2(.099,.08),Vector2(.107,.094)],Vector3.UP*.48,filigree,12)


func _pole() -> void:
	var y := 1.04
	if court==1:
		# One sweeping sickle, cut on its underside.
		var inside := []
		var outside := []
		for i in 41:
			var t := i/40.0
			var p := Vector3(0.046-t*0.74,y+0.18+0.17*sin(t*PI)-0.36*t*t,0)
			inside.append(p)
			outside.append(p+Vector3(-0.033-0.26*t*t,0.165,0)*(1.0-t*t))
		for j in 40:
			var u := 1.0-j/40.0
			var v := 1.0-(j+1)/40.0
			for d: float in [-1,1]:
				var a: Vector3 = inside[j]+Vector3.BACK*d*u*0.054
				var b: Vector3 = inside[j+1]+Vector3.BACK*d*v*0.054
				var c := b.lerp(outside[j+1],0.77)
				var e := a.lerp(outside[j],0.77)
				_facet(a,b,c,e,d,enamel)
				_facet(e,c,outside[j+1],outside[j],d,edge)
			s.quad(inside[j]-Vector3.BACK*u*0.054,inside[j]+Vector3.BACK*u*0.054,inside[j+1]+Vector3.BACK*v*0.054,inside[j+1]-Vector3.BACK*v*0.054,filigree)
		s.tube(inside,0.019,0.001,filigree,8)
		for i in 5:
			var p: Vector3 = inside[3+i*5]
			s.tube([p,p+Vector3(-0.105,-0.138+i*0.013,0)],0.021,0.001,edge,7)
		_blade([Vector3(0,1.0,0.049),Vector3(0.05,1.28,0.079),Vector3(0.24,1.58,0.001)])
	else:
		_blade([Vector3(0,0.91,0.036),Vector3(0,1.27,0.071),Vector3(0,1.51,0.052),Vector3(0,1.89,0.001)],1,0.041,enamel)
		for d: float in [-1,1]:
			if court==0:
				_blade([Vector3(0.02,1.02,0.022),Vector3(0.16,1.23,0.053),Vector3(0.13,1.45,0.036),Vector3(0.18,1.69,0.001)],d)
				s.tube([Vector3(d*0.16,1.23,0),Vector3(d*0.26,1.37,0)],0.026,0.001,filigree,7)
			else:
				for j in 3:
					var h := 0.91+j*0.124
					_blade([Vector3(0.023,h,0.022),Vector3(0.11,h+0.141,0.056),Vector3(0.27-j*0.045,h+0.21,0.001)],d,0.034,filigree if j==1 else body)
				s.tube([Vector3(d*0.13,1.03,0),Vector3(d*0.156,0.79,0)],0.015,0.001,edge,6)
	for d: float in [-1,1]:
		_jewel(Vector3(0,1.105,0.046*d),0.062)


func _staff() -> void:
	var focus := Vector3.UP*0.72
	_jewel(focus,0.063)
	s.layer = Sculpt.Layer.GLOW
	s.sway(1.0,-1,0.1)
	for j in 12:
		var a := TAU*j/12.0
		var v := Vector3(cos(a),sin(a),0)
		var radius := 0.153+0.042*(j%2) if court==0 else 0.093+0.021*(j%3)
		var at := focus+v*radius+Vector3.BACK*0.012
		s.ball(Vector3(0.005,0.012,0.005),at,fire,0,1,Vector3(0,0,rad_to_deg(a)))
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID
	match court:
		0:
			for i in 3:
				var radius := 0.112+0.042*i
				_halo(focus,radius,0.009,filigree if i!=1 else edge,i*2.1,5.75)
				for j in 6:
					var angle := j*TAU/6.0+i*2.1
					var v := Vector3(cos(angle),sin(angle),0)
					s.ball(Vector3.ONE*(0.023 if j==0 else 0.009),focus+v*radius,enamel,0,1)
			for d: float in [-1,1]:
				_blade([Vector3(0.034,0.49,0.028),Vector3(0.16,0.57,0.045),Vector3(0.267,0.85,0.001)],d)
		1:
			for d: float in [-1,1]:
				var path := [Vector3(0,0.46,0),Vector3(0.116*d,0.62,0),Vector3(0.17*d,0.81,0),Vector3(0.128*d,0.98,0),Vector3(0.058*d,1.07,0)]
				s.tube(path,0.039,0.001,filigree,9)
				for i in range(1,4):
					var p: Vector3 = path[i]
					s.tube([p,p+Vector3(0.092*d,0.05,0),p+Vector3(0.116*d,0.17,0)],0.021,0.001,filigree,7)
					s.ball(Vector3(0.018,0.045,0.007),p+Vector3(d*0.058,0.1,0),enamel,0,1,Vector3(0,0,d*34))
					s.layer = Sculpt.Layer.GLOW
					s.ball(Vector3.ONE*0.008,p+Vector3(d*0.116,0.17,0),fire)
					s.layer = Sculpt.Layer.SOLID
		2:
			_halo(focus,0.151,0.023,body)
			for i in 11:
				var a := PI*(i-5)/8.0
				var v := Vector3(sin(a),cos(a),0)
				var len := 0.32 if i%2==1 else 0.22
				s.tube([focus+v*0.124,focus+v*0.18,focus+v*len],0.035,0.001,filigree if i%2 else enamel,6)
				s.ball(Vector3.ONE*0.009,focus+v*0.153+Vector3.BACK*0.024,edge)
			for d: float in [-1,1]:
				s.tube([Vector3(0,0.41,0),Vector3(0.1*d,0.59,0)],0.038,0.011,enamel,7)


func _duelist() -> void:
	_wrap(-0.118,0.12,binding)
	s.ball(Vector3(0.038,0.043,0.038),Vector3.DOWN*0.15,filigree,0,2)
	_blade([Vector3(0,0.11,0.038),Vector3(0,0.26,0.058),Vector3(0,0.44,0.032),Vector3(0,1.02,0.014),Vector3(0,1.21,0.001)],1,0.019,enamel)
	for side: float in [-1,1]:
		var loop := []
		for i in 26:
			var a := PI*i/25.0
			loop.append(Vector3(-sin(a)*0.109,0.138*cos(a),side*0.061*sin(a)))
		s.tube(loop,0.016,0.006,filigree,14 if s is Finish else 8)
		_jewel(Vector3(0,0.16,0.035*side),0.047)
		match court:
			0:
				var center := Vector3(0.093*side,0.135,0)
				_halo(center,0.07,0.014,filigree)
				if s is Finish:
					for face: float in [-1,1]:
						_halo(center+Vector3.BACK*.012*face,.07,.003,body)
						for i in 9:
							var a := (i-4)*.32
							var pos := center+Vector3(cos(a)*side,sin(a),0)*.07
							s.ball(Vector3(.003,.005,.0026),pos+Vector3.BACK*.014*face,filigree,0,1,Vector3(0,0,rad_to_deg(a*side)))
				s.tube([Vector3(0.08*side,0.07,0),Vector3(0.19*side,0.23,0)],0.018,0.003,edge)
			1:
				for j in 4:
					var x := 0.05+j*0.035
					_blade([Vector3(x,0.111,0.045),Vector3(x+0.038,0.18,0.034),Vector3(x,0.35-j*0.04,0.001)],side,0.015,filigree if j%2 else enamel)
			2:
				_blade([Vector3(0.19,-0.045,0.001),Vector3(0.125,0.105,0.061),Vector3(0.055,0.18,0.053),Vector3(0.145,0.45,0.001)],side,0.033,body)
	if court==0:
		for i in 3:
			s.box(Vector3(0.076 if i!=1 else 0.044,0.026,0.02),Vector3(0.028,0.8+i*0.063,0),filigree)


func _flintlock() -> void:
	_pistol_frame(binding)
	if s is Finish:
		# The lock plate, pan and barrel bands sit on the existing frame.
		for side: float in [-1,1]:
			s.ball(Vector3(.008,.022,.067),Vector3(.022*side,.109,-.019),body,0,2)
			for z: float in [.018,-.044]:
				s.cyl(.006,.006,.006,Vector3(.027*side,.11,z),filigree,16,Vector3(0,0,-90*side))
				s.box(Vector3(.001,.0018,.009),Vector3(.033*side,.11,z),body,Vector3(32,0,0))
		for z: float in [-.06,-.192,-.275]:
			s.cyl(.024,.024,.003,Vector3(0,.127,z),filigree,24,Vector3(-90,0,0))
	for side: float in [-1,1]:
		var path := []
		for j in 18:
			var t := j/17.0
			path.append(Vector3(side*0.025,0.122+0.014*sin(t*TAU*2),-0.296*t))
		s.tube(path,0.006,0.002,filigree,6)
		for j in 3:
			var at := Vector3(side*0.021,0.135,-0.09-j*0.055)
			var tip := at+Vector3(side*0.031,0.062,0.075-j*0.017)
			if court==0:
				if s is Finish:
					# Small inlaid bezels, with the light recessed inside.
					var turn := Vector3(0,0,-90*side)
					s.lathe([Vector2(.019,0),Vector2(.018,.006),Vector2(.015,.009)],at,filigree,12,turn)
					s.cyl(.014,.013,.002,at+Vector3.RIGHT*side*.009,enamel,18,turn)
					s.cyl(.008,.006,.002,at+Vector3.RIGHT*side*.011,filigree,12,turn)
				else:
					s.box(Vector3(0.015,0.035,0.035),at,enamel)
			elif court==1:
				s.ball(Vector3(0.014,0.017,0.042),at+Vector3(0,0.017,0),enamel,0,1,Vector3(-38,0,0))
			else:
				s.tube([at,tip],0.016,0.001,edge,7)
			s.layer = Sculpt.Layer.GLOW
			if s is Finish:
				s.ball(Vector3(.002,.004,.004),at+Vector3.RIGHT*side*.013,fire,0,1)
			else:
				s.ball(Vector3.ONE*0.005,at+Vector3(side*0.01,0.012,0),fire)
			s.layer = Sculpt.Layer.SOLID
	_jewel(Vector3(0,0.127,0.049),0.024,6)


func _crook() -> void:
	_wrap(-0.13,0.13,binding)
	s.cyl(0.019,0.024,1.11,Vector3.DOWN*0.65,WOOD,16)
	for i in 3:
		var vine := []
		for j in 44:
			var a := TAU*(i/3.0+j/40.0)
			vine.append(Vector3(0.023*cos(a),0.135+j*0.008,0.023*sin(a)))
		s.tube(vine,0.005,0.012,filigree if i==0 else body,8)
	var center := Vector3.UP*0.69
	for side: float in [-1,1]:
		match court:
			0:
				s.tube([Vector3.UP*0.44,center,Vector3(side*0.23,0.75,0)],0.034,0.013,filigree,10)
				_halo(center,0.12,0.009,edge,side*PI,PI)
				for j: float in [-1,1]:
					s.tube([Vector3(side*0.213,0.744,0),Vector3(side*0.213+j*0.068,0.539,0)],0.004,0.003,filigree)
				s.lathe([Vector2(0.001,0),Vector2(0.073,0.04),Vector2(0.077,0.052)],Vector3(side*0.213,0.49,0),filigree,16)
				s.ball(Vector3.ONE*0.033,Vector3(side*0.213,0.55,0),enamel)
			1:
				_halo(center,0.216,0.032,WOOD,-PI*0.5,side*5.1)
				for j in 7:
					var a := side*(0.33+j*0.37)-PI*0.5
					var at := center+Vector3(cos(a),sin(a),0)*0.205
					s.ball(Vector3(0.086,0.03,0.01),at,filigree if j%2 else enamel,0.04,1,Vector3(0,0,rad_to_deg(a)+32*side))
					s.ball(Vector3.ONE*0.015,at+Vector3.BACK*0.025,edge)
			2:
				for j in 3:
					var w := 0.115+j*0.035
					var z := (j-1)*0.066
					s.tube([Vector3.UP*0.44,Vector3(w*side,0.57,z),Vector3(w*0.67*side,0.82,z),Vector3.UP*0.93],0.018,0.004,filigree if j==1 else body,7)
				s.tube([Vector3.UP*0.87,Vector3(side*0.11,1.06,0)],0.03,0.001,edge)
	_jewel(center,0.081)
	_blade([Vector3(0,0.42,0.032),Vector3(0,0.51,0.067),Vector3(0,0.63,0.004)],1,0.025,enamel)


# Profile rows describe the centre, height and half-width in metres.
func _leaf(rows: Array, tint: Color, side := 1.0, depth := .036) -> void:
	var sections := []
	for r: Array in rows:
		sections.append(Vector3(r[0],r[1],r[2]))
	_blade(sections,side,depth,tint)


func _coal(at: Vector3, radius: float, tint: Color) -> void:
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3.ONE*radius,at,Color(tint,0),0,2)
	s.layer = Sculpt.Layer.SOLID


func _legend(index: int) -> void:
	match index:
		MARROW: _marrow()
		23: _sentence()
		24: _sunshard()
		25: _tidewing()
		26: _regents()


func _marrow() -> void:
	var ivory := Color("d4bd90",2+Sculpt.Stuff.BONE)
	body = Color("223240",2+Sculpt.Stuff.IRON)
	fire = Color("ff9b26")
	_leaf([[0,1,.035],[0,1.21,.126],[.032,1.32,.169],[.053,1.41,.136],[.033,1.54,.114],[-.017,1.69,.09],[-.067,1.77,.073],[-.113,1.84,.052],[-.252,1.985,0]],body,1,.055)
	_leaf([[0,1.2,.055],[.04,1.33,.115],[.042,1.42,.08],[.018,1.55,.071],[-.035,1.69,.052],[-.072,1.768,.039],[-.11,1.82,.023],[-.205,1.94,0]],ivory,1,.067)
	for i in 3:
		var x := -.073-.024*i
		var y := 1.32+.147*i
		_leaf([[x+.073,y-.064,.032],[x+.017,y,.092],[x-.08,y+.034,.034],[x-.134,y+.103,0]],ivory,1,.048)
	# Open jaws bridge the collar and the blade. The eye sits under the brow.
	_coal(Vector3(0,1.147,0),.072,fire)
	_coal(Vector3(0,-.64,0),.048,fire)
	for face: float in [-1,1]:
		var z := face*.074
		for side: float in [-1,1]:
			s.tube([Vector3(0,1,.018*face),Vector3(.082*side,1.088,z*.7),Vector3(.105*side,1.18,z*.78),Vector3(.069*side,1.293,z)],.015,.026,ivory,12)
			s.tube([Vector3(0,1.022,.022*face),Vector3(.038*side,1.11,z),Vector3(.061*side,1.197,z),Vector3(.02*side,1.245,z)],.009,.014,filigree,9)
		s.tube([Vector3(-.122,1.38,0),Vector3(-.048,1.343,z),Vector3(.042,1.316,z),Vector3(.113,1.278,z*.82),Vector3(.171,1.225,z*.49),Vector3(.183,1.167,z*.27),Vector3(.152,1.096,0)],.054,.002,ivory,16)
		s.tube([Vector3(-.079,1.258,z),Vector3(-.028,1.225,z*1.23),Vector3(.09,1.248,z)],.023,.012,ivory,12)
		s.ball(Vector3(.045,.032,.019),Vector3(.012,1.27,z*1.32),body,0,2)
		_coal(Vector3(.014,1.27,z*1.54),.009,Color("55ffff"))
		for i in 4:
			var p := Vector3(.048+.026*i,1.248-.017*i,z*.78)
			s.tube([p,p+Vector3(-.014,-.045,0)],.012,.001,ivory,8)


func _sentence() -> void:
	_leaf([[0,.28,.04],[0,.46,.152],[0,.78,.097],[0,1.3,.136],[0,1.57,.01]],enamel)
	for side: float in [-1,1]:
		_leaf([[.3,.25,0],[.197,.384,.096],[.146,.55,.07],[.186,.97,.06],[.258,1.35,.105],[.254,1.48,.142],[.226,1.57,.095],[.25,1.76,0]],body,side,.057)
		_leaf([[.14,1.316,.06],[.09,1.404,.056],[.058,1.61,0]],body,side)
		for i in 4:
			var y := .48+i*.219
			for face: float in [-1,1]:
				s.tube([Vector3(-.168*side,y,.036*face),Vector3(-.083*side,y+.018,.045*face),Vector3(0,y+.105,.058*face),Vector3(.071*side,y+.186,.045*face),Vector3(.181*side,y+.22,.036*face)],.015,.009,body,8)
		_jewel(Vector3(0,.394,.041*side),.1)


func _sunshard() -> void:
	edge = filigree
	fire = Color("ffba31")
	_leaf([[0,.28,.047],[0,.74,.108],[0,1.25,.128],[0,1.78,0]],enamel,1,.068)
	for side: float in [-1,1]:
		for k in 2:
			var x := .113+k*.105
			_leaf([[.02,.44,.016],[x,.84,.084],[x+.035,1.09-.14*k,.069],[x+.14,1.52-.25*k,0]],enamel,side)
			_leaf([[.032,.35,.023],[x+.085,.71,.038],[x+.109,.94,.018],[x+.222,1.26-.19*k,0]],filigree,side)
		_halo(Vector3(0,.408,.048*side),.125,.014,filigree)
		_jewel(Vector3(0,.408,.055*side),.095,12)
		for i in 5:
			var a := -.84+i*.38
			var d := Vector3(cos(a)*side,sin(a),0)
			s.tube([Vector3.UP*.411+d*.108,Vector3.UP*.42+d*.194,Vector3.UP*.441+d*(.32 if i%2==0 else .238)],.027,.001,filigree,10)


func _tidewing() -> void:
	_leaf([[0,.27,.043],[0,.46,.107],[.066,.95,.135],[.093,1.21,.17],[.071,1.4,.105],[-.109,1.74,0]],enamel,1,.055)
	for i in 3:
		var y := .407+i*.307
		_leaf([[-.34,y-.167,0],[-.25,y,.048],[-.101,y+.087,.14],[.005,y+.22,.041],[.052,y+.28,0]],body,1,.033)
	for face: float in [-1,1]:
		_jewel(Vector3(0,.386,.052*face),.083)
		s.tube([Vector3(.052,.4,0),Vector3(.201,.32,.03*face),Vector3(.231,.179,.048*face),Vector3(.305,.128,.082*face),Vector3(.337,.028,.08*face)],.016,.002,Color("9b2632",2+Sculpt.Stuff.CLOTH),8)


func _regents() -> void:
	enamel = Color("193457",2+Sculpt.Stuff.IRON)
	edge = Color("ffe3a1",2+Sculpt.Stuff.BRONZE)
	for side: float in [-1,1]:
		_leaf([[.458,.515,0],[.426,.691,.102],[.328,.858,.167],[.305,.958,.177],[.34,1.066,.142],[.439,1.215,.073],[.462,1.397,0]],filigree,side,.062)
		_leaf([[0,.846,.045],[.116,.952,.127],[.163,1.034,.058],[.102,1.189,0]],filigree,side)
		for face: float in [-1,1]:
			var z := face*.052
			_halo(Vector3(.246*side,.955,z),.147,.014,filigree)
			s.tube([Vector3(0,.94,z),Vector3(.132*side,.81,z),Vector3(.23*side,.842,z),Vector3(.29*side,.979,z),Vector3(.221*side,1.099,z),Vector3(.146*side,1.08,z)],.033,.012,edge,12)
		_jewel(Vector3(0,.947,.062*side),.105)
	s.cyl(.036,.005,.23,Vector3.UP*1.005,filigree,10)


func _wake() -> void:
	_wrap(-.118,.12,binding)
	s.ball(Vector3(.04,.052,.04),Vector3.DOWN*.157,filigree,0,2)
	_leaf([[0,.108,.038],[0,.24,.111],[0,.49,.086],[0,.97,.113],[0,1.19,0]],enamel,1,.034)
	for side: float in [-1,1]:
		_leaf([[.181,.069,0],[.106,.18,.063],[.086,.276,.034],[.158,.354,0]],body,side)
		_jewel(Vector3(0,.193,.04*side),.071)
		for i in 4:
			var pos := Vector3(0,.373+i*.163,side*.034)
			var scroll := []
			for step in 28:
				var u := step/27.0
				var a := u*TAU*1.18+PI*i
				scroll.append(pos+Vector3(cos(a),sin(a),0)*(.008+.05*u))
			s.tube(scroll,.002,.008,filigree,7)
		for sign_x: float in [-1,1]:
			s.tube([Vector3(.04*sign_x,.25,.029*side),Vector3(.069*sign_x,.37,.021*side),Vector3(.056*sign_x,.56,.025*side),Vector3(.08*sign_x,.951,.019*side),Vector3(0,1.159,0)],.009,.002,filigree,8)
		s.tube([Vector3(0,-.15,0),Vector3(.035*side,-.226,0),Vector3(.01*side,-.31,.02)],.014,.003,enamel,8)


func _ghost_pistol() -> void:
	_pistol_frame(binding)
	for side: float in [-1,1]:
		for i in 3:
			var p := Vector3(.023*side,.127+(i-1)*.014,-.051)
			s.tube([p,p+Vector3.FORWARD*.253],.008,.007,IRON,10)
			s.layer = Sculpt.Layer.GLOW
			var seam := p+Vector3.RIGHT*.007*side
			s.tube([seam,seam+Vector3.FORWARD*.247],.003,.003,Color(.21,.73,1,0),8)
			s.layer = Sculpt.Layer.SOLID
	s.tube([Vector3(0,-.094,0),Vector3(0,-.063,-.061),Vector3(0,.011,-.099),Vector3(0,.087,-.115)],.012,.009,IRON,12)
	for i in 4:
		var p := Vector3(0,-.062+.025*i,-.061-.013*i)
		s.tube([p,p+Vector3(0,-.012,-.032)],.009,.001,SILVER,8)
