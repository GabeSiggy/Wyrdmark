extends Node3D
## Party rehearsal. Static actors keep their network IDs across repeated objective windows.
const Menu = preload("menu.gd")
const Actor = preload("actor.gd")
const Grove = preload("../widow/grove.gd")
const Leaves = preload("../autumn.gd")
enum { WAIT, READY, LANE, TASK, OPEN, WON, WIPE }
const WARN := ["Trip lines • step out of the silk","Charge • dodge the antlers","Razor gale • leave both wind lanes","Root fire • escape the circle","Frozen branches • move before the thaw"]
const TASKS := ["Last Stitch • cut both knots","Briars • live wires hurt on contact. Break both or cross through a gap","Break the vane to stop the gale","Seal both vents before they erupt","Cut a branch and shelter inside its circle"]
const OBJECTS := ["Silk knot","Briar","Wind vane","Furnace vent","Frozen branch"]
const EDGE := 20
const BOUNDARY := 1 << 15
var wire_side := {}
var kind := 0
var player := Player.new()
var boss := Actor.new()
var nodes: Array[Actor] = []
var leaves := Leaves.new()
var cues := Node3D.new()
var note := Label.new()
var phase := WAIT
var left := 0.
var mask := 0
var turn := 0
var a := Vector3.ZERO
var b := Vector3.ZERO

var threshold := false
var down_time := 0.

func _ready() -> void:
	kind = maxi(0,Menu.IDS.find(Game.forced_start))
	Scenery.stage(self,Scenery.mood("runewick"))
	if kind == 0:
		Grove.cellar(self,EDGE+9)
		leaves.free()
	else:
		_forest()
	add_child(cues)
	player.name = "Player"
	add_child(player)
	# The playable edge stops heroes, while the camera has another nine metres.
	player.collision_mask |= BOUNDARY
	for side in [-1,1]:
		Scenery.block(self,Vector3(1,12,2*EDGE),Vector3(EDGE*side,5,0)).collision_layer = BOUNDARY
		Scenery.block(self,Vector3(2*EDGE,12,1),Vector3(0,5,EDGE*side)).collision_layer = BOUNDARY
	player.position = Vector3(0,.2,7)
	player.respawn_point = player.position
	boss.kind = kind
	boss.is_boss = true
	boss.display_name = Menu.NAMES[kind]
	boss.body_height = [2.6,3.7,2.9,5.,2.9][kind]
	boss.body_radius = [1.24,1.2,.76,1.5,.76][kind]
	boss.position = Vector3(0,0,-4)
	boss.rotation.y = PI
	boss.max_health = 19000.*(1.+.68*maxi(0,Net.roster.size()-1))
	add_child(boss)
	boss.hanging = true
	boss.died.connect(_won)
	for i in 2:
		var obj := Actor.new()
		obj.knot = true
		obj.kind = kind
		obj.display_name = OBJECTS[kind]
		obj.body_height = 1.6
		obj.body_radius = .67
		obj.max_health = 620.
		obj.position = Vector3(-5+10*i,0,1)
		add_child(obj)
		obj.enable(false)
		obj.broken.connect(_break.bind(i))
		nodes.append(obj)
	Net.setup_level(self,player,[player.position,Vector3(-2,.2,7),Vector3(2,.2,7),Vector3(-4,.2,7),Vector3(4,.2,7)])
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player)
	hud.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	note.position.y = 156
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size",20)
	note.add_theme_constant_override("outline_size",7)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _forest() -> void:
	Grove.edge(self,EDGE+9)
	var s := Sculpt.new(427)
	s.ground(Rect2(-34,-34,68,68),1.,func(_x,_z): return -.025,
		func(x,z): return Color("785131").lerp(Color("433c29"),smoothstep(3.,13.,absf(x)+sin(z))))
	for i in 66:
		var angle := i*2.4
		var p := Vector3(cos(angle),0,sin(angle))*s.rng.randf_range(28.,33.)
		s.tree(Grove.TREES,p,s.rng.randf_range(12,26),Grove.WOOD,[Color("923416"),Color("c56e1a"),Color("b98928")][i%3])
	for i in 48:
		var angle := i*TAU/48
		var outward := Vector3(cos(angle),0,sin(angle))
		var h := s.rng.randf_range(3.,9.)+sin(angle*3.)*2.
		s.ball(Vector3(6,h,6),outward*34.-Vector3.UP,Color("414449"),.33,2)
		s.ball(Vector3(3.,1.7,3.),outward*s.rng.randf_range(26.,29.),s.vary(Color("57472a"),.25),.31,2)
		if i%4 == 0:
			var at := outward*21.
			s.tube([at,at+Vector3.UP*2.3],.41,.21,Color("604933"),7)
			Scenery.lamp(self,at+Vector3.UP*2.4,Color("ffaa53"),1.3,7.,.52)
	Scenery.mist(self,Vector3.UP*.55,Vector3(17,.6,17),40,Color(.3,.42,.43,.38),Vector2(3.,7.))
	var fill := OmniLight3D.new()
	fill.position = Vector3(0,6,2)
	fill.light_color = Color("ffe1bc")
	fill.light_energy = 4.
	fill.omni_range = 22.
	add_child(fill)
	for i in 80:
		var p := Vector3(-19+i%20*2,0,EDGE).rotated(Vector3.UP,PI*.5*floori(i/20.))
		s.ball(Vector3(1.6,.5,1.),p,Color("59534a"),.22,2)
	s.commit(self)
	add_child(leaves)
	leaves.mode = 2

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F6,KEY_F12] and Net.is_authority():
		get_viewport().set_input_as_handled()
		Game.change_level(Game.TRAINING_YARD,0)

func _phase(next: int, duration: float, bits := 0) -> void:
	if Net.is_host():
		_show_phase.rpc(Net.visit(),next,duration,bits,a,b)
	else:
		_show_phase(Net.visit(),next,duration,bits,a,b)

@rpc("authority","call_local","reliable")
func _show_phase(visit: String, next: int, duration: float, bits: int, from: Vector3, to: Vector3) -> void:
	if visit != Net.visit(): return
	if next != phase:
		wire_side.clear()
		if kind == 1 and next == TASK and Net.is_authority():
			for p in Party.alive(get_tree()): wire_side[p] = p.position
	phase = next
	left = duration
	mask = bits
	a = from
	b = to
	boss.hanging = phase in [READY,WIPE] or (phase == TASK and kind in [0,3])
	if kind != 0: leaves.mode = 1 if kind == 4 and phase in [LANE,TASK] else 2
	for child in cues.get_children(): child.queue_free()
	for i in 2:
		nodes[i].enable((mask & (1<<i)) != 0)
		if player.targeting.current_target == nodes[i] and not nodes[i].enabled:
			player.targeting.clear_target()
	if phase == LANE:
		if kind == 3: _ring(b,5.,Color.ORANGE_RED)
		else:
			_lane(a,b)
			if kind == 2:
				_lane(b,Vector3(b.x,0,EDGE))
				_lane(Vector3(-EDGE,0,b.z),Vector3(EDGE,0,b.z))
	if phase == TASK:
		for i in 2:
			var p := nodes[i].position
			if kind == 0 and nodes[i].enabled: _line(p,boss.position+Vector3.UP,Color.BISQUE)
			if kind == 1 and nodes[i].enabled: _line(Vector3(0,.6,1),Vector3(EDGE*(2*i-1),.6,1),Color.ORANGE,.18)
			if kind == 4: _ring(p,3.6,Color.ORANGE_RED if nodes[i].enabled else Color.AQUAMARINE)

func _break(i: int) -> void:
	if phase != TASK or not Net.is_authority(): return
	var bits := mask & ~(1<<i)
	if bits == 0 and kind != 4:
		_land()
	else: _phase(TASK,left,bits)

func _land() -> void:
	boss.position.y = 0
	_phase(OPEN,4.)

func _won(_enemy: EnemyBase) -> void:
	if Net.is_authority(): _phase(WON,0.)

func _process(dt: float) -> void:
	left = maxf(0.,left-dt)
	var message: String = ["Waiting for the party","Get ready",WARN[kind],TASKS[kind],"Strike now","Victory","Party down • retrying"][phase]
	note.text = "%s   •   %d%%   |   %s   %s\nF6  Host returns party to yard" % [boss.display_name,ceili(100.*boss.health/boss.max_health),message,"%.1f" % left if left>0 else ""]
	if phase == WON: return
	if player.is_dead and phase in [LANE,TASK,OPEN] and not Party.alive(get_tree()).is_empty():
		down_time += dt
		note.text += "   •   Revive in %ds" % ceili(maxf(0.,10.-down_time))
		if down_time>=10.: player.revive(.5)
	else: down_time = 0.
	if not Net.is_authority(): return
	if phase == WAIT:
		if Net.is_host() and Net._peers_here(Net.visit()).size()<Net.roster.size()-1: return
		for p in Party.members(get_tree()):
			if p is RemotePlayer and not p._has_state: return
		_phase(READY,3.)
		return
	if phase == WIPE:
		if left<=0: Game.change_level(Menu.ARENA,0,Menu.IDS[kind])
		return
	var alive := Party.alive(get_tree())
	if alive.is_empty():
		_phase(WIPE,3.)
		return
	if kind == 0 and not threshold and boss.health<=boss.max_health*.55:
		threshold = true
		boss.position = Vector3(0,4,-2)
		_phase(TASK,12.,3)
		return
	if kind == 1 and phase == TASK:
		for p in alive:
			var previous: Vector3 = wire_side.get(p,p.position)
			wire_side[p] = p.position
			if crosses_wire(previous,p.position,mask):
				p.take_damage(p.max_health*.18,&"physical","Briar tripwire")
	if left>0: return
	match phase:
		READY,OPEN:
			var aim := alive[turn%alive.size()].position
			aim.y = 0
			boss.face_toward(aim)
			a = boss.position
			b = aim
			if kind != 3:
				var dir := a.direction_to(aim)
				if dir.is_zero_approx(): dir = Vector3.BACK
				b = a+dir*32.
				if kind == 2:
					a = Vector3(aim.x,0,-EDGE)
					b = aim
			turn += 1
			_phase(LANE,2.6 if kind == 4 else 1.95)
		LANE:
			for p in alive:
				var point := Vector3(p.position.x,0,p.position.z)
				var hit := Geometry3D.get_closest_point_to_segment(point,a,b).distance_to(point)<=1.65
				if kind == 2: hit = absf(point.x-b.x)<=1.65 or absf(point.z-b.z)<=1.65
				if kind == 3: hit = point.distance_to(b)<=5.
				if hit: _hurt(p,.26)
			if kind in [0,1]:
				var dest := a.move_toward(b,13.)
				boss.position = dest.clamp(Vector3(-9,0,-9),Vector3(9,0,9))
				boss.face_toward(a)
			if kind != 0 and turn%2 == 0:
				_phase(TASK,9.,1 if kind == 2 else 3)
			else: _phase(OPEN,2.)
		TASK:
			for p in alive:
				var hit := true
				if kind == 1: hit = p.position.z>1 or (mask & (1 if p.position.x<0 else 2)) != 0
				if kind == 4:
					for node in nodes:
						if not node.enabled and node.position.distance_to(p.position)<=3.6: hit = false
				if hit: _hurt(p,.17 if kind == 3 and mask != 3 else .38)
			_land()

# Use the swept crossing point so dashes and co-op snapshots cannot tunnel through.
static func crosses_wire(prev: Vector3, now: Vector3, bits: int) -> bool:
	if (prev.z < 1.) == (now.z < 1.): return false
	var x := lerpf(prev.x,now.x,(1.-prev.z)/(now.z-prev.z))
	return (bits & (1 if x<0. else 2)) != 0

func _hurt(p: Player, fraction: float) -> void:
	p.take_damage(p.max_health*fraction,&"physical",boss.display_name)

func _lane(start: Vector3, end: Vector3) -> void:
	var offset := start.direction_to(end).cross(Vector3.UP)*1.65
	for sign_value in [-1,1]:
		_line(start+offset*sign_value,end+offset*sign_value,Color.ORANGE_RED)
	_line(start,end,Color.GOLD,.035)

func _ring(center: Vector3, radius: float, color: Color) -> void:
	for i in 36:
		_line(center+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/36)*radius,center+Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/36)*radius,color)

func _line(start: Vector3, end: Vector3, tint: Color, width := .075) -> void:
	if start.is_equal_approx(end): return
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 0
	mesh.top_radius = width
	mesh.bottom_radius = width
	mesh.height = start.distance_to(end)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mesh.material = mat
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.position = (start+end)*.5+Vector3.UP*.12
	line.quaternion = Quaternion(Vector3.UP,start.direction_to(end))
	cues.add_child(line)
