extends Node3D
## Temporary Forge shots. Keep every effect under this node and restore the ambient bank.
var cam := Camera3D.new()
var time := 0.
var shot := 0
var originals: Array[MeshInstance3D] = []
var figures: Array[MeshInstance3D] = []
var sparks := MultiMeshInstance3D.new()
var beacon := Node3D.new()
var bell: Node3D
var bell_rest: Transform3D
var gate: DungeonGate
var backdrop: Environment
var exposure: float
var fog: Color

func begin(index: int) -> void:
	for obj in [sparks,beacon,flash,blaze]:
		add_child(obj)
	shot = index
	add_child(cam)
	cam.current = true
	cam.far = 1200
	backdrop = get_viewport().world_3d.environment
	exposure = backdrop.tonemap_exposure
	fog = backdrop.fog_light_color
	flash.light_energy = 0.
	if shot == 0: marsh()
	elif shot == 1: sea()
	else: storm()
	frame(0.)

func restore() -> void:
	backdrop.tonemap_exposure = exposure
	backdrop.fog_light_color = fog
	for src in originals: src.show()
	if bell:
		bell.transform = bell_rest
		if gate: gate.set_process(true)

func frame(t: float) -> void:
	time = t
	var mood := smoothstep(0.,2.,t)*(1.-smoothstep(12.,14.,t))
	backdrop.tonemap_exposure = exposure*lerpf(1.,[.58,.43,.33][shot],mood)
	backdrop.fog_light_color = fog.lerp(Color("537489"),mood*.81)
	if shot == 0: trinity(t)
	elif shot == 1: toll(t)
	else: kindle(t)

func light_mat(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 5.
	mat.disable_fog = true
	return mat

func fireflies(tint: Color) -> void:
	var bead := SphereMesh.new()
	bead.radius = .25
	bead.height = .5
	bead.radial_segments = 6
	bead.rings = 3
	bead.material = light_mat(tint)
	sparks.multimesh = MultiMesh.new()
	sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	sparks.multimesh.mesh = bead
	sparks.multimesh.instance_count = 480
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func marsh() -> void:
	for node in get_parent().ground.root.get_children():
		if not node is MeshInstance3D or not node.is_in_group("forge_lanthorns"): continue
		originals.append(node)
		node.hide()
		var copy := MeshInstance3D.new()
		copy.mesh = node.mesh
		copy.transform = node.transform
		var mat := node.mesh.material.duplicate() as ShaderMaterial
		mat.set_shader_parameter("echo",false)
		copy.material_override = mat
		add_child(copy)
		figures.append(copy)
	fireflies(Color("ffb23b"))
	Scenery.halo(beacon,Vector3(12.32,2.16,34),Color("ffb238"),2.,2.)

func trinity(t: float) -> void:
	var push := smoothstep(0.,7.,t)-smoothstep(10.6,14.,t)
	var gather := smoothstep(4.,7.65,t)
	var grow := smoothstep(5.4,8.,t)
	var fade := smoothstep(9.6,11.7,t)
	cam.position = Vector3(14,1.95+.45*push,25+5*push)
	cam.look_at(Vector3(25,26.+33.*push-19.*smoothstep(11.,14.,t),210))
	cam.fov = 52.-16.*push
	var focus := Vector3(30,36+19*grow,212)
	for i in figures.size():
		var side := i-1
		var figure := figures[i]
		var src := originals[i]
		var jump := smoothstep(1.3+i*.43,1.53+i*.43,t)-smoothstep(3.1+i*.28,3.32+i*.28,t)
		var pos := src.position+Vector3(side*24.,5.,0.)*jump
		figure.position = pos.lerp(focus,gather)
		figure.scale = Vector3.ONE*(1.+.51*grow if i==1 else 1.-.37*gather)
		var mat := figure.material_override as ShaderMaterial
		mat.set_shader_parameter("dissolve",fade if i==1 else smoothstep(4.15,6.95,t))
		mat.set_shader_parameter("lit",1.-smoothstep(9.1,9.65,t))
		mat.set_shader_parameter("fracture",sin(PI*jump) if i!=1 else 0.)
		if i!=1:
			var front := figures[1].mesh.material as ShaderMaterial
			mat.set_shader_parameter("pose",front.get_shader_parameter("pose") if t>3.66 else src.mesh.material.get_shader_parameter("pose"))
			mat.set_shader_parameter("wick",front.get_shader_parameter("wick") if t>3.66 else src.mesh.material.get_shader_parameter("wick"))
	sparks.visible = t>4. and t<8.
	if sparks.visible:
		for j in 480:
			var side := 1 if j%2 else -1
			var p := clampf((t-4.-(j%23)*.065)/2.45,0.,1.)
			var wave := sin(PI*p)
			var pos := Vector3(30+side*(55+sin(j*3.)*8),46+sin(j*1.73)*22,220)
			pos = pos.lerp(focus+Vector3(-4,35,0),p)
			pos.y += wave*(14.*sin(j%7+4*p)+6.)
			pos.x += wave*cos(p*9+j)*4
			sparks.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3(3.8,1.3,1.3)*maxf(.001,wave)),pos))
	beacon.visible = t>11.6

var city: MeshInstance3D
var sentinel: Node3D
var wave: MeshInstance3D

func sea() -> void:
	bell = get_parent().find_child("move_bell",true,false)
	if bell:
		bell_rest = bell.transform
		for node in get_parent().get_children():
			if node is DungeonGate and node.is_ancestor_of(bell):
				gate = node
				gate.set_process(false)
	var s := Sculpt.new(213)
	for i in 32:
		var x := s.rng.randf_range(-294,-236)
		var z := s.rng.randf_range(-113,-42)
		var h := s.rng.randf_range(4,19)
		s.tube([Vector3(x,-4,z),Vector3(x,h,z)],4.,3.,Color.WHITE,8)
		s.tube([Vector3(x,h,z),Vector3(x,h+9,z)],3.8,.1,Color.WHITE,8)
	city = s.commit(self,0,1.8,false)
	var ghost := light_mat(Color("31727e"))
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.emission_energy_multiplier = 1.2
	city.material_override = ghost
	wave = MeshInstance3D.new()
	var rim := TorusMesh.new()
	rim.inner_radius = .98
	rim.outer_radius = 1.
	rim.rings = 128
	rim.material = light_mat(Color("70cbc4"))
	wave.mesh = rim
	wave.position = Vector3(-131,-.58,-24)
	add_child(wave)
	sentinel = preload("res://assets/salt_court/models/senan.glb").instantiate()
	add_child(sentinel)
	for part in sentinel.find_children("*","MeshInstance3D",true,false):
		var shade := StandardMaterial3D.new()
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.albedo_color = Color("24313b")
		shade.disable_fog = false
		part.material_override = shade
	# The 9 m figure is a distant apparition. Animated mesh bounds include the extended chain.
	sentinel.scale = Vector3.ONE*7.4
	sentinel.rotation.y = PI/2

func toll(t: float) -> void:
	var swing := smoothstep(2.2,5.4,t)
	cam.position = Vector3(-99,2,-11).lerp(Vector3(-150,10,-24),swing)
	cam.rotation = Vector3(.105+.08*smoothstep(6.,9.,t),swing*1.14,0)
	cam.fov = 58.-12.*smoothstep(6.,10.,t)
	if t>5.35:
		cam.position = Vector3(-211,7,-42).lerp(Vector3(-220,5,-47),smoothstep(5.35,13.,t))
		wave.position = Vector3(-214,-.56,-46)
	if bell:
		bell.transform = bell_rest*Transform3D(Basis(Vector3.BACK,.48*sin(t*3.3)),Vector3.ZERO)
	var pulse := fmod(maxf(0,t-2.7),2.65)
	wave.visible = t>2.7 and t<10.65
	var r := 1.+pulse*43.
	wave.scale = Vector3(r,.9,r)
	city.visible = t>3. and t<13.
	var glow := .28*smoothstep(.35,1.45,pulse)*(1.-smoothstep(1.55,2.62,pulse))
	city.material_override.albedo_color.a = glow*(1.-smoothstep(10.4,12.,t))
	var reveal := smoothstep(7.1,9.,t)-smoothstep(11.1,13.35,t)
	sentinel.position = Vector3(-337,-80.+71.*reveal,-99.)
	sentinel.rotation.y = -PI*.5-.8*(1.-smoothstep(8.8,10.6,t))

var bolts: Array[MeshInstance3D] = []
var blaze := Node3D.new()
var flash := DirectionalLight3D.new()
var giant := Vector3(-11,9,-91)

func storm() -> void:
	var s := Sculpt.new(823)
	s.begin(giant,-8,8.)
	CourtProps.wicker_giant(s,Vector3.ZERO,0.)
	s.end()
	s.commit(self,0,1.8,false)
	for i in 3:
		var arc := Sculpt.new(267+i)
		var end: Vector3 = giant+[Vector3(-35,2,0),Vector3(46,4,-12),Vector3(1,47,0)][i]
		var path := [end]
		for k in range(1,29):
			var a := end+Vector3(arc.rng.randf_range(-2,2)+sin(k*.49)*3,k*2.,0)
			path.append(a)
			if k%5==1:
				var b := a+Vector3(arc.rng.randf_range(-9,9),-5,0)
				arc.tube([a,b,b+Vector3(1,-3,0)],.09,.01,Color.WHITE,4)
		arc.tube(path,.11,.24,Color.WHITE,5)
		var bolt := arc.commit(self,0,1.8,false)
		bolt.material_override = light_mat(Color("accbff"))
		bolts.append(bolt)
	flash.rotation_degrees = Vector3(-58,30,0)
	flash.light_color = Color("9bc6ff")
	for i in 6:
		Scenery.fire_light(blaze,giant+Vector3(0,8+i*7,3),12,17)
	fireflies(Color("ff640d"))

func kindle(t: float) -> void:
	var approach := smoothstep(0,9,t)
	cam.position = Vector3(-9,1.8,-18).lerp(Vector3(-7,3,-21),approach)
	cam.look_at(giant+Vector3(0,22,0))
	cam.fov = 66.
	flash.light_energy = 0.
	for i in 3:
		var d: float = t-[1.4,3.65,6.3][i]
		bolts[i].visible = d>0. and d<.32
		if bolts[i].visible: flash.light_energy = 2.8*exp(-d*9.)
	var burn := smoothstep(6.25,9.,t)
	blaze.visible = burn>0.
	sparks.visible = burn>0.
	if not sparks.visible: return
	for light in blaze.get_children():
		if light is Light3D: light.light_energy = 42.*burn
	for i in 480:
		var u := fmod(i*.618+t*.38,1.)
		var h := 45.-burn*(i%42)+u*13.
		var pos := giant+Vector3(5.*sin(i*12.3)+2.*sin(t+i)*u,h,4.*cos(i*1.9))
		var scale_factor := (1.-u)*burn
		if i%4 == 0:
			pos.y += u*24.
			pos.x += 6.*u
			scale_factor *= .23
		sparks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(3.6,10.,3.6)*maxf(.001,scale_factor)),pos))
