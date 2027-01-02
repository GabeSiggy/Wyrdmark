extends Node3D
## The same unfinished tasks, even after the last boat left.
const U := LayoutMixes.UPPER
const ECHO := preload("res://scripts/scenery/quay_echo.gdshader")
const JOBS := [
	["goban",-6.8,0,201.78,136,0.0],
	["muirne",-5.36,0,201.26,155,1.8],
	["cathal",-9.45,0.72,194.09,160,0.9],
	["goban",4.87,U+0.14,131.65,204,2.2],
	["cathal",-9.3,U,72,53,3.8],
	["muirne",17,U,33.35,38,0.1],
	["cathal",25.2,U,36.61,167,2.0],
	["goban",156,U,-23.3,-4,4.0]]
var workers: Array[Node3D] = []
var vigil: Node3D
var clock := 0.0
var net: Node3D
var patrol: Pack
var wildlife := preload("res://scripts/scenery/quay_wildlife.gd").new()
var sound := preload("res://scripts/scenery/quay_sounds.gd").new()

func _ready() -> void:
	for pack: Pack in get_tree().get_nodes_in_group(&"packs"):
		if pack.global_position.distance_to(Vector3(-7,U,63)) < 1:
			patrol = pack
			pack.patrol_points.assign([Vector3(-7,U,77),Vector3(-7,U,57)])
	for job: Array in JOBS:
		var station := Node3D.new()
		add_child(station)
		station.position = Vector3(job[1],job[2],job[3])
		station.rotation_degrees.y = job[4]
		workers.append(station)
	_net()
	_tools()
	add_child(wildlife)
	add_child(sound)
	if not "--plain-quay" in OS.get_cmdline_user_args():
		vigil = preload("res://scripts/scenery/quay_vigil.gd").new()
		add_child(vigil)

func _worker(station: Node3D, who: String, phase: float) -> void:
	var body := (load(NpcModel.FOLDER + who + ".glb") as PackedScene).instantiate() as Node3D
	station.add_child(body)
	for piece: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in piece.mesh.get_surface_count():
			var id := piece.mesh.surface_get_material(i).resource_name
			var color := Color("284457")
			match id:
				"Eye": color = Color("baffee")
				"Face","Limb": color = Color("79aba9")
				"Metal","Bone","Trim": color = Color("c1a76a")
				"Rope","Wood","Leather": color = Color("765844")
				"Hair","Hairy": color = Color("162436")
				"Main": color = {"goban":Color("315964"),"muirne":Color("356c61"),"cathal":Color("534765")}[who]
			var mat := ShaderMaterial.new()
			mat.shader = ECHO
			mat.set_shader_parameter("cloth",Vector3(color.r,color.g,color.b))
			mat.set_shader_parameter("lightness",2.5 if id=="Eye" else 0.12)
			mat.set_shader_parameter("offset",phase)
			if vigil and id=="Eye":
				station.set_meta("eyes",mat)
			piece.set_surface_override_material(i,mat)
	var player := AnimationPlayer.new()
	body.add_child(player)
	player.add_animation_library(&"work",load(NpcModel.MOVES % who) as AnimationLibrary)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	station.set_meta("motion",player)
	if vigil:
		vigil.bind_worker(station,body)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	clock += delta
	var shift_time := clock
	if vigil:
		vigil.tick(camera,workers,delta)
		shift_time = vigil.work
	for i in JOBS.size():
		var station := workers[i]
		var job: Array = JOBS[i]
		var phase: float = job[5]
		station.visible = station.global_position.distance_to(camera.global_position) < 32
		if not station.visible:
			continue
		if not station.has_meta("motion"):
			_worker(station,job[0],phase)
		if vigil:
			var facing: float = job[4]
			# Before the bell the two net keepers work facing each other.
			if i < 2:
				facing = 99.0 if i==0 else 231.0
			vigil.watch(station,camera,facing)
		var player: AnimationPlayer = station.get_meta("motion")
		var first := player.get_animation(&"work/fidget_1").length
		var second := player.get_animation(&"work/fidget_2").length
		var t := fposmod(shift_time*0.91+phase,first+second+2.5)
		var clip := &"work/fidget_1"
		if t >= first:
			clip = &"work/fidget_2"
			t -= first
			if t >= second:
				t -= second
				clip = &"work/idle"
		if player.current_animation != clip:
			player.play(clip)
		player.seek(t,true)
	net.position.y = 0.025 + 0.072*pow(0.5+0.5*sin(shift_time*1.4),2)
	wildlife.tick(camera.global_position,clock,delta)
	sound.tick(camera.global_position,clock,patrol,wildlife.alarm[0])

func _net() -> void:
	net = Node3D.new()
	add_child(net)
	net.position = Vector3(-5.72,0,202.04)
	net.rotation_degrees.y = 27
	var s := Sculpt.new(84)
	for side in [-1,1]:
		for i in range(-9,10):
			var cord := []
			for j in 13:
				var z := j/12.0
				var x: float = i*0.18+side*(z-0.5)*1.32
				if absf(x) <= 1.12:
					cord.append(Vector3(x,0.68*pow(1-z,2)+0.17*x*x,1.68*z))
			if cord.size() >= 2:
				s.tube(cord,0.014,0.014,Props.ROPE,4)
	for i in 9:
		s.ball(Vector3(0.1,0.08,0.08),Vector3((i-4)*0.25,0.69+0.011*(i-4)*(i-4),0),Props.PALE_WOOD)
	Props.skull(s,Vector3(-0.2,0.24,1.03),24,1.5)
	Props.bones(s,Vector3(0.18,0.17,1.21),8,0.34)
	s.commit(net,0.72)

func _tools() -> void:
	var s := Sculpt.new(939)
	# A line of old receipts and ink pots around the candles.
	for i in 4:
		var corner := Vector3(-8.34,1.631+0.022*i,195.1)
		s.box(Vector3(0.46,0.021,0.32),corner,Color("bf9b62"),Vector3(0,6*i,0))
	for i in 6:
		s.box(Vector3(0.28,0.003,0.008),Vector3(-8.34,1.709,195+i*0.034),Props.DARK_WOOD)
	s.cyl(0.08,0.05,0.14,Vector3(-9.68,1.62,195.2),Props.BRONZE)
	s.tube([Vector3(-9.68,1.68,195.2),Vector3(-9.83,2,195.15)],0.016,0.004,Props.PALE_WOOD)
	# Two posts keep tension on the net when the crew release it.
	for signum: int in [-1,1]:
		var pin := net.position + net.basis*Vector3(signum*1.1,0,0)
		s.cyl(0.068,0.052,1.07,pin,Props.WOOD)
		for j in 4:
			s.cyl(0.085,0.085,0.038,pin+Vector3.UP*(0.82+0.042*j),Props.ROPE)
	# A pinned sluice handle on the downstream plank.
	var foot := Vector3(4.43,U+0.14,132.13)
	s.box(Vector3(0.38,0.32,0.35),foot+Vector3.UP*0.16,Props.DARK_WOOD)
	s.tube([foot,foot+Vector3(0.21,1.03,-0.1)],0.054,0.045,Props.BRONZE)
	s.tube([foot+Vector3(0,1.03,-0.1),foot+Vector3(0.53,1.03,-0.1)],0.05,0.05,Props.WOOD)
	Props.bucket(s,Vector3(4.07,U+0.14,131.31),0.8)
	s.commit(self,0.39)
