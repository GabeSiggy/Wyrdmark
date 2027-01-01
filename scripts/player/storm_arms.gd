extends "res://scripts/player/armory.gd"
## Metres in the wrist socket. The luminous inlay follows the blade bevels.
const SKY := Color(0.13,0.82,1.0)
const INK := Color(0.04,0.115,0.19,2+Sculpt.Stuff.IRON)
const LEAF := Color(0.92,0.74,0.42,2+Sculpt.Stuff.CLOTH)


func build(id: String) -> ArrayMesh:
	match id:
		"wand": _wand()
		"book": _book()
		"blades": _blade()
		"hammer": _maul()
	return s.mesh(0.04, 2.25)


func _gem(at: Vector3, r: float) -> void:
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(r,1.45*r,r),at,SKY,0,1)
	s.layer = Sculpt.Layer.SOLID


func _wand() -> void:
	_wrap(-0.125,0.115)
	s.cyl(0.022,0.009,0.42,Vector3.UP*0.1,INK,10)
	for y: float in [-0.125,0.112,0.15,0.36,0.39]:
		s.cyl(0.027,0.022,0.018,Vector3.UP*y,BRASS,12)
	for side: float in [-1,1]:
		var path := []
		for i in 24:
			var t := i/23.0
			path.append(Vector3(side*(0.016+0.06*sin(t*PI)),0.39+t*0.25,0.025*sin(TAU*t)))
		s.tube(path,0.015,0.004,BRASS,8)
	_gem(Vector3.UP*0.529,0.033)
	_gem(Vector3.UP*0.652,0.014)


func _book() -> void:
	var root := Vector3(0,0.125,0)
	s.cyl(0.022,0.022,0.24,Vector3.DOWN*0.12,BRASS,10)
	s.box(Vector3(0.032,0.29,0.045),root,BRASS)
	for side: float in [-1,1]:
		var page := root + Vector3.RIGHT*0.103*side
		s.box(Vector3(0.211,0.294,0.023),page,INK)
		s.box(Vector3(0.19,0.273,0.028),page+Vector3.BACK*0.024,LEAF)
		for y in [-1,1]:
			s.box(Vector3(0.055,0.027,0.049),page+Vector3(0.08*side,y*0.132,0.013),BRASS)
		for i in 11:
			if i in [2,3,4,5,6]:
				continue
			s.box(Vector3(0.107+0.012*(i%3),0.004,0.003),page+Vector3(0,0.104-0.021*i,0.039),INK)
		var mid := page + Vector3(0,0.021,0.041)
		for ring in 2:
			var line := []
			for i in 33:
				var a := TAU*i/32
				line.append(mid+Vector3(cos(a),sin(a),0)*(0.042+0.009*ring))
			s.tube(line,0.002,0.002,INK)
		s.layer = Sculpt.Layer.GLOW
		s.tube([mid+Vector3.UP*0.046,mid+Vector3.LEFT*0.017,mid+Vector3.RIGHT*0.014,mid+Vector3.DOWN*0.046],0.005,0.003,SKY)
		s.layer = Sculpt.Layer.SOLID


func _blade() -> void:
	_wrap(-0.123,0.115)
	s.ball(Vector3(0.03,0.047,0.03),Vector3.DOWN*0.14,BRASS)
	for side: float in [-1,1]:
		s.tube([Vector3.UP*0.118,Vector3(0.085*side,0.145,0),Vector3(0.135*side,0.21,0)],0.025,0.004,BRASS,10)
	var spine := []
	for i in 22:
		var t := i/21.0
		spine.append(Vector3(0.077*t*t,0.135+t*0.69,0))
	for side: float in [-1,1]:
		var edge := []
		for i in spine.size():
			var t := i/21.0
			edge.append(spine[i]+Vector3.RIGHT*side*(0.045+0.014*sin(t*PI))*(1-smoothstep(0.68,1,t)))
		_ribbon(spine,edge,0.012,INK if side>0 else SILVER)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1,1]:
		var bolt := []
		for i in 20:
			bolt.append(spine[i]+Vector3(0.009*sin(i*1.6),0,side*0.019))
		s.tube(bolt,0.007,0.002,SKY)
	s.layer = Sculpt.Layer.SOLID
	_gem(Vector3(0,0.14,0.025),0.021)


func _maul() -> void:
	_wrap(-0.34,0.12)
	s.cyl(0.036,0.03,0.65,Vector3.UP*0.11,INK,14)
	for i in 6:
		s.cyl(0.041,0.04,0.018,Vector3.UP*(0.125+0.084*i),BRASS,12)
	var mid := Vector3.UP*0.725
	s.box(Vector3(0.47,0.23,0.22),mid,INK)
	for side: float in [-1,1]:
		for i in 3:
			s.box(Vector3(0.042,0.29-0.03*i,0.265-0.023*i),mid+Vector3.RIGHT*side*(0.23-0.042*i),SILVER if i==0 else BRASS if i==1 else IRON)
		var jewel := mid+Vector3.BACK*side*0.118
		s.box(Vector3(0.16,0.16,0.025),jewel,BRASS,Vector3(0,0,45))
		s.box(Vector3(0.123,0.123,0.031),jewel,IRON,Vector3(0,0,45))
		_gem(jewel+Vector3.BACK*side*0.017,0.045)
		s.layer = Sculpt.Layer.GLOW
		for i in [-1,1]:
			s.box(Vector3(0.015,0.225,0.23),mid+Vector3.RIGHT*side*(0.113+i*0.021),SKY)
		s.layer = Sculpt.Layer.SOLID


## A short tapered strip follows the last few positions of each cutting edge.
static func trail(parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	node.material_override = mat
	node.mesh = ImmediateMesh.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func draw_cut(node: MeshInstance3D, t: float, side: float, field: float, bob: float) -> void:
	var lines := node.mesh as ImmediateMesh
	lines.clear_surfaces()
	if t <= 0 or t >= 0.89:
		return
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 12:
		var f := i/11.0
		var wave := sin(PI*maxf(0,t-0.23*f))
		var pos := Vector3(side*(0.42-0.4*wave)*field,(-0.35+side*bob+0.19*wave)*field,-0.57-0.23*wave)
		var rot := Basis.from_euler(Vector3(-0.716-0.593*wave,side*0.105,side*(-0.07+1.536*wave)))
		var alpha := (1.0-f)*0.52*(1.0-smoothstep(0.60,0.89,t))
		lines.surface_set_color(Color(0.1,0.55,1.0,0.0))
		lines.surface_add_vertex(pos+rot*Vector3(0.012*side,0.31,0))
		lines.surface_set_color(Color(0.32,0.82,1.0,alpha))
		lines.surface_add_vertex(pos+rot*Vector3(0.075*side,0.81,0))
	lines.surface_end()
