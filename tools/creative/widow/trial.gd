extends Node3D

const Spider = preload("spider.gd")
const Grove = preload("grove.gd")
const Autumn = preload("../autumn.gd")
const SITES := [Vector3(-15,0,-9), Vector3(0,0,-15), Vector3(15,0,-9)]
const DEN := Vector3(0,-16,-90)
const HEALTH := 32000.
enum Phase { SEARCH, READY, HUNT, LINE, RUSH, STILL, HIGH, STUN, WON, WIPE }
var phase := Phase.SEARCH
var player: Player
var hud: Hud
var boss: Spider
var lid: Node3D
var chosen := 0
var opened := false
var lifted := false
var remaining := 0.
var turns := 0
var origin := Vector3.ZERO
var end := Vector3.ZERO
var hit_once := false
var silk: Node3D
var anchors: Array[Spider] = []
var leaves := Autumn.new()
var hint := Label.new()
var cue := ""
var note := ""
var note_time := 0.
var prize: Node3D
var smoke: Node3D
var smoke_time := 0.
var thread: MeshInstance3D
var inside := false
var surface_limit := 0.
var swing_delay := 0.
var shuttle: AudioStreamPlayer3D
var test := "--check-widow" in OS.get_cmdline_user_args()

func _ready() -> void:
	if not SaveFile.is_test_run() or Net.is_client() or ProjectSettings.get_setting("application/config/name") != "WyrdmarkWorkshop":
		get_tree().quit(3)
		return
	chosen = randi_range(0,2)
	Scenery.stage(self,Scenery.mood("runewick"))
	lid = Grove.grove(self,SITES,chosen)
	shuttle = AudioStreamPlayer3D.new()
	add_child(shuttle)
	shuttle.position = SITES[chosen]+Vector3.UP
	shuttle.max_distance = 10.
	shuttle.stream = knock()
	shuttle.play()
	var cellar := Node3D.new()
	add_child(cellar)
	cellar.position = DEN
	Grove.cellar(cellar)
	cellar.add_child(leaves)
	leaves.mode = 2
	for p in SITES:
		var drift := Autumn.new()
		drift.position = p+Vector3(0,0,7)
		drift.scale = Vector3.ONE*.49
		drift.mode = 2
		add_child(drift)
	silk = Node3D.new()
	add_child(silk)
	smoke = Node3D.new()
	add_child(smoke)
	Scenery.mist(smoke,Vector3.UP,Vector3(2,1,2),26,Color(.21,.14,.1,.62),Vector2(2,5))
	smoke.hide()
	thread = strand(DEN+Vector3(0,0,5),DEN+Vector3(0,8,5),Color("ebbd68"),.038,self)
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector3(0,.2,13)
	player.respawn_point = player.position
	surface_limit = player.rescue_below
	Net.setup_level(self,player,[player.position])
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	player.died.connect(_wipe)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y = 126
	hint.add_theme_color_override("font_color",Color("ffe4ac"))
	hint.add_theme_color_override("font_outline_color",Color.BLACK)
	hint.add_theme_constant_override("outline_size",6)
	hint.add_theme_font_size_override("font_size",20)
	rest()
	message("Glassmere    /    Find the leaf that ignores the wind",7.)
	if test: start_check()

func start_check() -> void:
	var runner := preload("check.gd").new()
	add_child(runner)
	runner.run.call_deferred(self)

func rest() -> void:
	boss = Spider.new()
	boss.is_boss = true
	boss.display_name = "The Widow Under the Loom"
	boss.body_height = 2.6
	boss.body_radius = 1.24
	boss.max_health = HEALTH
	boss.position = DEN+Vector3(0,5.55,-2)
	boss.hanging = true
	add_child(boss)
	boss.remove_from_group("enemies")
	boss.collision_layer = 0
	boss._name_label.hide()
	boss.shell.rotation.z = PI
	boss.shell.position.y = 2.4
	boss.died.connect(_victory)

func message(text: String, seconds := 2.) -> void:
	note = text
	note_time = seconds

func strand(a: Vector3,b: Vector3,tint: Color,width: float,parent: Node3D) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = width
	mesh.bottom_radius = width
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	line.mesh = mesh
	parent.add_child(line)
	line.position = (a+b)*.5
	line.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return line

func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if not event is InputEventKey and not event.is_action_pressed("interact"): return
	if event is InputEventKey and event.keycode == KEY_F12:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().set_meta("workshop_map",1)
		get_tree().change_scene_to_file("res://tools/creative/workshop.tscn")
	elif event.is_action_pressed("interact") and not player.is_dead and not interaction().is_empty():
		get_viewport().set_input_as_handled()
		use()

func interaction() -> String:
	if not inside:
		if player.position.distance_to(SITES[chosen]+Vector3.BACK)<3.4 and player.position.z>SITES[chosen].z-.7:
			return "Descend the stairs" if opened else "Pull the shuttle"
	elif phase in [Phase.READY,Phase.WON]:
		if player.position.distance_to(DEN+Vector3.BACK*10)<2.1: return "Return to the grove"
		if phase == Phase.READY and player.position.distance_to(thread.position-Vector3.UP*4)<2.5: return "Cut the last thread"
		if phase == Phase.WON and is_instance_valid(prize) and player.position.distance_to(prize.position)<3.: return "Take the copper leaf clasp"
	return ""

func use() -> void:
	if not inside:
		if not opened:
			opened = true
			shuttle.stop()
			create_tween().tween_property(lid,"position:x",lid.position.x+2.7,.8)
			message("A stair opens beneath the hearth.")
			return
		inside = true
		player.rescue_below = DEN.y-4.
		player.velocity = Vector3.ZERO
		player.position = DEN+Vector3(0,.15,7.)
		player.camera_yaw = 0.
		note_time = 0.
		player.respawn_point = player.position
		if phase != Phase.WON: phase = Phase.READY
	elif player.position.z > DEN.z+7.7:
		inside = false
		player.rescue_below = surface_limit
		player.velocity = Vector3.ZERO
		player.position = SITES[chosen]+Vector3(0,.1,4)
		player.respawn_point = player.position
	elif phase == Phase.WON:
		prize.reparent(player,false)
		prize.position = Vector3(.22,1.4,.27)
		prize.scale = Vector3.ONE*.31
		prize = null
		message("Copper leaf clasp   /   Worn for this trial",4.)
	else:
		thread.hide()
		boss.shell.rotation.z = 0
		boss.shell.position.y = 0
		boss.position.y = DEN.y
		boss.add_to_group("enemies")
		boss.face_toward(player.position)
		boss.collision_layer = 2
		boss._name_label.show()
		boss.hanging = false
		turns = 0
		lifted = false
		phase = Phase.HUNT
		remaining = 2.2
		note_time = 0.

func _process(dt: float) -> void:
	note_time -= dt
	swing_delay -= dt
	if not test and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not player.mouselook and not player.free_looking:
		basic()
	smoke_time -= dt
	smoke.visible = smoke_time>0.
	var prompt := interaction()
	if not prompt.is_empty(): hint.text = Settings.key_for(&"interact")+"    "+prompt
	elif note_time>0: hint.text = note
	elif phase == Phase.SEARCH or not inside: hint.text = "Glassmere    /    F12   Back to Forge"
	elif phase == Phase.READY: hint.text = "Approach the hanging thread    •    Stairs behind you"
	elif phase == Phase.WON: hint.text = "Cellar cleared    /    Return by the stairs"
	else: hint.text = cue
	if phase in [Phase.SEARCH,Phase.READY,Phase.WON,Phase.WIPE]: return
	remaining -= dt
	if phase == Phase.STILL:
		for line in silk.get_children():
			line.position.y = DEN.y+.24+.14*sin(remaining*8.)
	var offset := player.position-boss.position
	offset.y = 0
	boss.moving = false
	if phase == Phase.HUNT:
		cue = ""
		boss.face_toward(player.position)
		if offset.length()>2.65:
			boss.position += offset.normalized()*minf(2.6*dt,offset.length()-2.6)
			boss.moving = true
		if remaining<=0:
			if not lifted and boss.health <= HEALTH*.55: suspend()
			else: telegraph(turns%2 == 1)
	elif phase == Phase.LINE or phase == Phase.STILL:
		if remaining<=0:
			if phase == Phase.STILL:
				if on_line(player.position,1.65): wound(.26)
				if phase != Phase.WIPE: hunt()
			else:
				clear_silk()
				hit_once = false
				phase = Phase.RUSH
				remaining = .74
				cue = "Trip Lines"
	elif phase == Phase.RUSH:
		boss.moving = true
		var prev := boss.position
		boss.position = origin.lerp(end,clampf(1.-remaining/.74,0,1))
		if not hit_once and Geometry3D.get_closest_point_to_segment(player.position,prev,boss.position).distance_to(player.position)<1.85:
			hit_once = true
			wound(.21)
		if remaining<=0 and phase != Phase.WIPE: hunt()
	elif phase == Phase.HIGH:
		if remaining<=0:
			remaining = 4.
			wound(.095)
	elif phase == Phase.STUN and remaining<=0: hunt()

func basic() -> void:
	var target := player.targeting.current_target
	if swing_delay>0 or not player.can_act() or not is_instance_valid(target) or target.is_dead or not target is Spider or target.hanging: return
	if player.position.distance_to(target.position)>12.: return
	swing_delay = .64
	target.take_hit(HitInfo.make(240.,&"physical",&"cut","Cut",player))

# Three dry wooden shuttle taps, synthesized locally without an audio asset.
func knock() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = 22050
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(22050*2*5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 733
	for j in 3:
		for i in 3500:
			var t := i/22050.
			var sample := sin(TAU*347.*t)+.45*sin(TAU*923.*t)+rng.randf_range(-1.,1.)*exp(-210*t)
			samples.encode_s16((i+j*6300)*2,int(12600*sample*exp(-36*t)))
	sound.data = samples
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = samples.size()/2
	return sound

func wound(fraction: float) -> void:
	player.take_damage(player.max_health*fraction,&"physical","The Widow")

func on_line(p: Vector3,width: float) -> bool:
	var flat := Vector3(p.x,DEN.y,p.z)
	return flat.distance_to(Geometry3D.get_closest_point_to_segment(flat,origin,end))<width

func telegraph(still: bool) -> void:
	turns += 1
	phase = Phase.STILL if still else Phase.LINE
	remaining = 3.2 if still else 2.65
	origin = boss.position
	var dir := player.position-origin
	dir.y = 0
	if dir.length()<.1: dir = Vector3.FORWARD
	end = DEN+(player.position-DEN+dir.normalized()*7.).clamp(Vector3(-11,0,-11),Vector3(11,0,11))
	if end.distance_to(origin)<.3: end = DEN
	boss.face_toward(end)
	leaves.mode = 1 if still else 2
	cue = "Borrowed Seconds    /    Leave the gold lane" if still else "Trip Lines    /    Cut the knot or dodge sideways"
	var side := (end-origin).normalized().cross(Vector3.UP)
	for j in [-1,0,1]:
		var v: Vector3 = Vector3.UP*.14+side*j*1.6
		strand(origin+v,end+v,Color("ffac35"),.048,silk)
	if not still: anchor(origin.lerp(end,.55),true)

func anchor(at: Vector3,small: bool) -> void:
	var knot := Spider.new()
	knot.knot = true
	knot.display_name = "Trip knot" if small else "Silk anchor"
	knot.max_health = 1. if small else 850.
	knot.body_radius = .65
	knot.body_height = 1.6
	knot.position = at
	anchors.append(knot)
	add_child(knot)
	knot.damaged.connect(func(e: EnemyBase,h: HitInfo):
		if h.school == &"fire":
			smoke.position = e.position
			smoke_time = 2.8
			e.health = 0.)
	knot.died.connect(cut)

func cut(knot: EnemyBase) -> void:
	if not anchors.has(knot): return
	anchors.erase(knot)
	knot.queue_free()
	if not anchors.is_empty(): return
	clear_silk()
	boss.position.y = DEN.y
	boss.hanging = false
	boss.collision_layer = 2
	if not boss.is_in_group("enemies"): boss.add_to_group("enemies")
	phase = Phase.STUN
	remaining = 3.
	cue = "Silk severed    /    Strike now"

func suspend() -> void:
	lifted = true
	phase = Phase.HIGH
	boss.hanging = true
	boss.collision_layer = 0
	boss.remove_from_group("enemies")
	player.targeting.clear_target()
	boss.position = DEN+Vector3(0,4.3,-3.)
	remaining = 5.
	cue = "Last Stitch    /    Break both silk anchors"
	for side in [-1,1]:
		var at := DEN+Vector3(side*7,0,2)
		anchor(at,false)
		strand(at+Vector3.UP,boss.position+Vector3.UP,Color("ead8ab"),.07,silk)

func clear_silk() -> void:
	leaves.mode = 2
	for line in silk.get_children(): line.queue_free()
	for knot in anchors: knot.queue_free()
	anchors.clear()

func hunt() -> void:
	clear_silk()
	phase = Phase.HUNT
	remaining = 2.4

func _wipe() -> void:
	phase = Phase.WIPE
	cue = "The thread rewinds..."
	clear_silk()
	boss.queue_free()
	await get_tree().create_timer(2.).timeout
	player.respawn()
	player.combat.reset_for_respawn()
	rest()
	thread.show()
	phase = Phase.READY

func _victory(_enemy: EnemyBase) -> void:
	clear_silk()
	phase = Phase.WON
	prize = Node3D.new()
	add_child(prize)
	prize.position = DEN+Vector3(0,1.,2.)
	var s := Sculpt.new(61)
	s.stuff = Sculpt.Stuff.BRONZE
	s.ball(Vector3(.16,.32,.06),Vector3.ZERO,Color("dc751b"),.16,2)
	s.commit(prize)
	Scenery.halo(prize,Vector3.ZERO,Color("ffa345"),1.25,1.)
	message("The Widow falls    /    A copper leaf hangs in the air",4.)
