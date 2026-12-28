extends Node3D
## Disposable camera stage. No editor pieces, save handles or environment overrides.
const Kit = preload("kit.gd")
const DURATION := 9.0
var leaves := preload("autumn.gd").new()
var camera := Camera3D.new()
var caption := Label.new()
var valley := Node3D.new()
var ring := Node3D.new()
var far_ring: Node3D
var sky_time := 0.0
var motion := 0
var turn := -24.0
var mode := 3
var elapsed := 0.0
var playing := true
var mist := Node3D.new()
var size_m := 80.0
var distance_m := 200.0
var glance := Vector2.ZERO
var offset := Vector2.ZERO

func _ready() -> void:
	position = Vector3(2000,46,-73) # Keep both source maps outside the tour camera frustum.
	add_child(camera)
	camera.fov = 62
	camera.far = 1500
	camera.current = true
	_gallery()
	leaves.position = Vector3(0,0,3)
	add_child(leaves)
	add_child(valley)
	_roofs()
	valley.add_child(ring)
	_stones(ring)
	far_ring = ring.duplicate() as Node3D
	valley.add_child(far_ring)
	far_ring.scale = Vector3.ONE*2
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(caption)
	caption.position = Vector2(22,18)
	caption.add_theme_color_override("font_outline_color",Color.BLACK)
	caption.add_theme_constant_override("outline_size",6)
	select(4)
	seek(0)

func select(index: int) -> void:
	mode = index
	turn = 9.0 if mode == 4 else -24.0
	valley.visible = mode != 0
	size_m = 130 if index == 4 else (160 if index == 2 else 80)
	distance_m = 400 if index == 2 else 200
	_adjust()

func _adjust() -> void:
	far_ring.visible = mode >= 3
	far_ring.position = Vector3(0,45,-400).rotated(Vector3.UP,deg_to_rad(-13))
	ring.rotation_degrees = Vector3(0,turn,-19) if mode == 3 else Vector3.ZERO
	if mode:
		ring.position = Vector3(0,1.7+.053*distance_m,-distance_m)
		if mode == 4:
			# Both centers lie on the same ray from the eye at the rail.
			var eye := Vector3.UP*1.72
			var ray := Vector3(0,.094,-1)
			ring.position = eye + ray*distance_m
			far_ring.position = eye + ray*400
			ring.rotation_degrees = Vector3(0,turn,-33)
		elif mode == 3:
			ring.position = ring.position.rotated(Vector3.UP,deg_to_rad(12))
		ring.scale = Vector3.ONE*(size_m/80)
	animate_rings()
	caption.text = "GLASSMERE    /    %s\n0 Gallery    1 Near    2 Far    3 Pair    4 Portal    Space Pause    R Replay    Esc Back" % ("Gallery only" if not mode else "%d m at %d m" % [size_m,distance_m])
	caption.text += "\n← → Distance    ↑ ↓ Size    M Mist    WASD Move    Drag to look    H Hide help"

	caption.text += "\nF4   Leaves   /   " + ["Auto","Frozen","Flow","Off"][leaves.mode]
	if mode == 4:
		caption.text += "    G   Rings   /   " + ["Rise and hover","Spin","Still"][motion]
	if mode >= 3:
		caption.text += "\nQ / E   Turn near ring (%d°)     Far ring fixed at 160 m / 400 m" % turn

# The two centers travel along a common sightline. Only the stone patterns counter-rotate.
static func lift_pair(near_stones: Node3D, far_stones: Node3D, seconds: float, style: int, slope: float, start: float, tilt: float) -> void:
	var t := 0.0 if style == 2 else seconds
	var rise := smoothstep(0.,5.7,t) if style == 0 else 1.
	var hover := .009*sin((t-5.7)*.83)*smoothstep(4.,6.,t) if style == 0 else 0.
	var ray := lerpf(start,slope,rise)+hover
	near_stones.position.y = 1.72-ray*near_stones.position.z
	far_stones.position.y = 1.72-ray*far_stones.position.z
	near_stones.rotation_degrees = Vector3(0,tilt,-33+fmod(t*2.7,360.))
	far_stones.rotation_degrees.z = -fmod(t*1.8,360.)

func animate_rings() -> void:
	if mode == 4:
		var start := -maxf(.49,.22+.56*size_m/distance_m)
		lift_pair(ring,far_ring,sky_time,motion,.094,start,turn)
	else:
		far_ring.rotation.z = 0.

func control(key: Key) -> void:
	if key in [KEY_0, KEY_1, KEY_2, KEY_3, KEY_4]:
		select(key-KEY_0)
	elif mode >= 3 and key in [KEY_Q,KEY_E]:
		turn = clampf(turn + (5 if key == KEY_E else -5),-74,66)
		_adjust()
	elif key == KEY_G and mode == 4:
		motion = (motion+1)%3
		sky_time = 0.
		_adjust()
	elif key == KEY_F4:
		leaves.toggle()
		_adjust()
	elif key == KEY_H:
		caption.visible = not caption.visible
	elif key == KEY_M:
		mist.visible = not mist.visible
	elif mode and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		distance_m = clampf(distance_m + 20*(int(key==KEY_RIGHT)-int(key==KEY_LEFT)),160,600)
		size_m = clampf(size_m + 10*(int(key==KEY_UP)-int(key==KEY_DOWN)),40,200)
		_adjust()
	elif key == KEY_SPACE:
		playing = not playing
	elif key == KEY_R:
		sky_time = 0.
		animate_rings()
		offset = Vector2.ZERO
		glance = Vector2.ZERO
		elapsed = 0
		playing = true
		seek(0)

func look(delta: Vector2) -> void:
	playing = false
	glance = (glance-delta*.13).clamp(Vector2(-38,-45),Vector2(38,32))
	seek(elapsed)

func _process(dt: float) -> void:
	sky_time += dt
	animate_rings()
	var input := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if input != Vector2.ZERO:
		playing = false
		offset += input.normalized()*dt*6.0
	if playing and (mode != 4 or motion != 0 or sky_time > 4.6):
		elapsed = minf(elapsed+dt,DURATION)
		if elapsed >= DURATION:
			elapsed = 0
			offset = Vector2.ZERO
			glance = Vector2.ZERO
	seek(elapsed)

func seek(t: float) -> void:
	var approach := smoothstep(0,2.7,t)
	var side := smoothstep(2.7,5.3,t)
	var down := smoothstep(5.2,6.5,t)-smoothstep(6.7,8.1,t)
	var back := smoothstep(6.6,9.0,t)
	var base := Vector2(10*(side-back),11-11.5*approach)
	var pos := (base+offset).clamp(Vector2(-6,-.97),Vector2(14,12))
	offset = pos-base
	camera.position = Vector3(pos.x,1.72,pos.y)
	camera.rotation_degrees = Vector3(glance.y+1-down*20,glance.x-back*15,0)

func _piece(key: String, pos: Vector3, size := 1.0) -> void:
	var part := Kit.build(key,self)
	part.position = pos
	part.scale = Vector3.ONE*size

func _gallery() -> void:
	for i in 7:
		for j in 4:
			_piece("Floor / Stone",Vector3(i*4-8,-.24,j*4))
		_piece("Low wall / Stone",Vector3(i*4-8,-.31,-1.84))
	_piece("Thorn arch",Vector3(0,0,6),.69)
	for side in [-1,1]:
		for i in 4:
			_piece("Leaf drift",Vector3(side*(2.35+.22*i),.012,5.5+i*.95),.63+.09*i)
		_piece("Votive bowl",Vector3(side*2.7,.03,7.1),.78)
	for x in [-8,16]:
		_piece("Column / Stone",Vector3(x,0,-1.6))
	for x in [-5,4,14]:
		_piece("Votive bowl",Vector3(x,.84,-1.84),.65)
	var s := Sculpt.new(652)
	s.stuff = Sculpt.Stuff.BRONZE
	for i in 32:
		s.box(Vector3(.08,.012,.38),Vector3(-7+i*.72,.007,-.94),Color("bf904f"))
	s.commit(self,0,1.8,false)

func _roofs() -> void:
	var s := Sculpt.new(438)
	var rng := RandomNumberGenerator.new()
	rng.seed = 109
	for row in 3:
		for i in 11:
			var x := (i-5)*9.6+rng.randf_range(-2,2)
			var p := Vector3(x,-8-rng.randf_range(0,4)-row*2,-26-row*14+rng.randf_range(-3,3))
			s.begin(p,rng.randf_range(-26,26))
			s.stuff = Sculpt.Stuff.STONE
			s.box(Vector3(6,31,7),Vector3(0,-15.5,0),s.vary(Color("62534b"),.18))
			s.stuff = Sculpt.Stuff.WOOD
			for y in [-2.4,-5.4]:
				s.box(Vector3(6.28,.24,7.28),Vector3(0,y,0),Color("433530"))
			for side in [-1,1]:
				s.box(Vector3(.64,1,.18),Vector3(side*1.8,-1.06,3.5),Color("211d1b"))
				s.box(Vector3(.17,4,.17),Vector3(side*2.73,-2,3.51),Color("3a3029"))
			if (row+i)%3==0:
				s.box(Vector3(3.4,.2,1.45),Vector3(0,-2.18,4),Color("614637"))
				s.box(Vector3(3.4,.16,1.42),Vector3(0,.16,4),Color("473536"),Vector3(12,0,0))
				for side in [-1,1]:
					s.box(Vector3(.12,2.3,.12),Vector3(side*1.5,-1,4.48),Color("443631"))
			s.stuff = Sculpt.Stuff.SHINGLES
			for sign_x in [-1,1]:
				s.box(Vector3(4.6,.32,8),Vector3(sign_x*1.78,1.16,0),s.vary([Color("383a40"),Color("714637"),Color("4d4336")][(i+row)%3],.16),Vector3(0,0,-sign_x*34))
			s.stuff = Sculpt.Stuff.WOOD
			s.box(Vector3(1.05,2.1,.15),Vector3(0,-1.04,3.54),Color("34271e"))
			s.box(Vector3(.7,3.7,.8),Vector3(2,1.25,-1),Color("654438"))
			s.end()
	s.commit(valley,0,1.8,false)
	var grove := Sculpt.new(190)
	var trees := preload("res://assets/hawmoor_trees/wood.res")
	for i in 39:
		var x := -49+i*2.6
		var z := rng.randf_range(-34,-20)
		var leaf: Color = [Color("c06e29"), Color("9a3920"), Color("d69239"), Color("78502b")][i%4]
		grove.tree(trees,Vector3(x,-20,z),rng.randf_range(9,16),Color("493630"),leaf,.85)
	grove.commit(valley,0,1.8,false)
	valley.add_child(mist)
	Scenery.mist(mist,Vector3(0,-14,-40),Vector3(54,1.8,18),46,Color(.82,.76,.64,.36),Vector2(10,20))
	_ridges()

static func _stones(parent: Node3D) -> void:
	var s := Sculpt.new(901)
	s.stuff = Sculpt.Stuff.ROCK
	for i in 33:
		if i in [2,3,11,12,13,24]: continue
		var a := TAU*i/33
		var radius := 36.0+sin(i*2.7)*.73
		var p := Vector3(cos(a)*radius,sin(a)*radius,cos(a)*8)
		s.box(Vector3(9+cos(i*3.2)*3,6.85,6),p,s.vary(Color("333039"),.17),Vector3(0,0,rad_to_deg(a)))
		s.stuff = Sculpt.Stuff.BRONZE
		s.box(Vector3(.6,5.7,6.3),p+Vector3(cos(a),sin(a),0)*2,Color("ae8154"),Vector3(0,0,rad_to_deg(a)))
		var axis := Vector3(cos(a),sin(a),0)
		s.tube([p-axis*4+Vector3.BACK*3.3,p+axis*3+Vector3.BACK*3.3],.24,.24,Color("926032"),6)
		s.stuff = Sculpt.Stuff.ROCK
		if i%4 == 0:
			var point := p+axis*3
			s.tube([point,point+axis*(5+i%7)],1.6,.12,Color("3e3b40"),7)
	s.commit(parent,0,1.8,false)

func _ridges() -> void:
	var s := Sculpt.new(74)
	s.stuff = Sculpt.Stuff.ROCK
	var noise := FastNoiseLite.new()
	noise.frequency = .014
	for row in 3:
		var distance := [85.,129.,350.][row] as float
		var last := Vector3.ZERO
		for j in 361:
			var a := deg_to_rad(j*.55-99)
			var rough := noise.get_noise_2d(j*3,row*143)
			var slope := absf(sin(a))
			var elevation := [-.21,-.095,-.058][row] as float
			var p := Vector3(sin(a),elevation+slope*.27+rough*.091,-cos(a))*distance
			if j:
				var tint: Color = [Color("433632"),Color("574a4b"),Color("665c61")][row]
				var foot := Vector3(0,-160,0)
				s.quad(last+foot,p+foot,p,last,tint)
			last = p
	var hills := s.commit(valley,0,1.8,false)
	var haze := StandardMaterial3D.new()
	haze.vertex_color_use_as_albedo = true
	haze.vertex_color_is_srgb = true
	haze.roughness = 1
	hills.material_override = haze
