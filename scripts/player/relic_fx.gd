extends MeshInstance3D
## One local ribbon and at most four world-space echoes. No gameplay timers or RNG.
const Vault := preload("res://scripts/player/relic_armory.gd")
var lines := ImmediateMesh.new()
var strikes: Array[Dictionary] = []
var path: Array[Vector3] = []
var times: Array[float] = []
var age := 0.0
var flash := 0.0
var tint: Color
var court: int
var id: int
var hits := 0


func _init(index: int) -> void:
	id = index
	court = Vault.court_of(id)
	tint = Color(Vault.PALETTE[court][4])
	mesh = lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


func impact(hit: HitInfo, enemy: EnemyBase) -> void:
	if not is_visible_in_tree() or hit.amount<=0 or not is_instance_valid(enemy):
		return
	var rig := get_parent() as Node3D
	var center := enemy.center()
	var dir := center.direction_to(rig.global_position)
	var key := enemy.get_instance_id()
	for strike in strikes:
		if strike.key==key and age-strike.start<0.12:
			return
	if strikes.size()>=4:
		strikes.pop_front()
	strikes.append({"key":key,"at":center+dir*minf(0.6,center.distance_to(rig.global_position)*0.32),"start":age})
	hits += 1
	flash = 1.0


func reset_fx() -> void:
	path.clear()
	times.clear()
	strikes.clear()
	flash = 0.0
	lines.clear_surfaces()


func step(delta: float, tip: Vector3, swinging: bool) -> void:
	age += delta
	flash = move_toward(flash,0,delta*3.6)
	while not times.is_empty() and (age-times[0]>0.125 or times.size()>=16):
		times.pop_front()
		path.pop_front()
	if swinging and tip.z< -0.22:
		if not path.is_empty() and path.back().distance_to(tip)>0.8:
			path.clear()
			times.clear()
		if path.is_empty() or path.back().distance_to(tip)>0.009:
			path.append(tip)
			times.append(age)
	while not strikes.is_empty() and age-strikes[0].start>=0.63:
		strikes.pop_front()
	lines.clear_surfaces()
	if path.size()<2 and strikes.is_empty():
		return
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if path.size()>1:
		var points := PackedVector3Array(path)
		points.reverse()
		HitLook._strip(lines,points,Vector3.ZERO,0.013*(1.0-smoothstep(0.02,0.125,age-times.back())),0.02,tint)
	for strike in strikes:
		var at := to_local(strike.at)
		var t: float = (age-strike.start)/0.63
		if id==Vault.MARROW:
			_embers(at,t)
		elif id==Vault.LANTHORN:
			_wisps(at,t)
		elif id==Vault.BOSS_IDS[&"senan"]:
			_split_lock(at,t)
		elif id==Vault.BOSS_IDS[&"oran"]:
			_balance(at,t)
		elif id==Vault.BOSS_IDS[&"dahan"]:
			_gale(at,t)
		elif court==0:
			_bells(at,t)
		elif court==1:
			_leaves(at,t)
		else:
			_embers(at,t)
	lines.surface_end()


func _wisps(at: Vector3, t: float) -> void:
	# The false lights separate and then return to a single point.
	for i in 3:
		var pts := PackedVector3Array()
		for j in 10:
			var u := maxf(0,t-j*0.018)
			var a := TAU*(i/3.0+u*0.56)
			pts.append(at+Vector3.UP*3.8*u+Vector3(cos(a),sin(a),0)*sin(PI*u)*3.0)
		HitLook._strip(lines,pts,Vector3.ZERO,0.23*(1.0-smoothstep(.8,1,t)),0.03,tint)


func _split_lock(at: Vector3, t: float) -> void:
	# A snapped shackle splits away from the rapier cut.
	for side: float in [-1,1]:
		var pts := PackedVector3Array()
		for j in 17:
			var a := PI*j/16.0
			pts.append(at+Vector3(side*(sin(a)*1.6+t*3.4),cos(a)*1.6-t*t*2,0))
		HitLook._strip(lines,pts,Vector3.ZERO,0.13*(1-t),0.35,tint)


func _balance(at: Vector3, t: float) -> void:
	var tilt := sin(TAU*t)*(1-t)
	for side: float in [-1,1]:
		var end := at+Vector3(side*2.8,1.2+side*tilt,0)
		var pts := PackedVector3Array([at+Vector3.UP*1.2,end,end+Vector3(-0.9,-1.5,0),end+Vector3(0,-1.9,0),end+Vector3(0.9,-1.5,0),end])
		HitLook._strip(lines,pts,Vector3.ZERO,0.068*(1-t),0.7,tint)


func _gale(at: Vector3, t: float) -> void:
	for i in 5:
		var pts := PackedVector3Array()
		for j in 12:
			var a := TAU*i/5.0+t*3+j*0.14
			pts.append(at+Vector3(cos(a),sin(a),0)*(0.3+j*0.18+t*3))
		HitLook._strip(lines,pts,Vector3.ZERO,0.11*(1-t),0.02,tint)


func _bells(at: Vector3, t: float) -> void:
	for i in (3 if id==2 else 2):
		var u := maxf(0,t-i*0.14)
		var ring := PackedVector3Array()
		for j in 33:
			var a := j*TAU/32.0
			var r := (1.0-pow(1.0-u,3))* (5.6 if id==2 else 3.6)
			ring.append(at+Vector3(cos(a)*r,sin(a)*r*0.52+u*1.7,0))
		HitLook._strip(lines,ring,Vector3.ZERO,0.083*(1.0-t)*smoothstep(0,0.065,u),1.0,tint)


func _leaves(at: Vector3, t: float) -> void:
	# Motion stops between the unfurl and the fall. World time keeps advancing.
	var u := minf(t,0.29)+maxf(0,t-0.56)
	for i in 13:
		var angle := i*2.4
		var radial := Vector3(cos(angle),sin(angle)+0.47,0.1)
		var center := at+radial*(1-exp(-6*u))*4.3-Vector3.UP*u*u*7.0
		var spin := angle+u*8.0
		var leaf := Vector3(cos(spin),sin(spin),0)*0.53*(1.0-smoothstep(0.65,1.0,t))
		var width := Vector3(-leaf.y,leaf.x,0)*0.47*cos(2.0*spin)
		for d: float in [-1,1]:
			lines.surface_set_color(tint if d>0 else Color("9b3114"))
			lines.surface_add_vertex(center-leaf)
			lines.surface_add_vertex(center+width*d)
			lines.surface_set_color(Color("ffed94"))
			lines.surface_add_vertex(center+leaf)


func _embers(at: Vector3, t: float) -> void:
	for i in 14:
		var a := i*2.4
		var v := Vector3(cos(a),sin(a)+0.68,0.18)*(5+i%5)
		var tail := maxf(0,t-0.14)
		var pts := PackedVector3Array([at+v*t-Vector3.UP*t*t*3.1,at+v*tail-Vector3.UP*tail*tail*3.1])
		HitLook._strip(lines,pts,Vector3.ZERO,0.105*(1.0-t),0.02,tint)
