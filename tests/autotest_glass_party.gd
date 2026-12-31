extends Node
## Two copies on localhost. Host chooses, friend severs each objective and finishes the fight.
const Menu = preload("res://tools/creative/party/menu.gd")
const Arena = preload("res://tools/creative/party/arena.gd")
var before_wire := 0.0
var wiped := false
var index := 0
var state := "yard"
var delay := 0.
var elapsed := 0.

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)

func _process(dt: float) -> void:
	elapsed += dt
	if elapsed>180:
		print("FAIL timeout ",index," ",state," ",Net.roster.size()," ",Net.visit())
		get_tree().quit(2)
		return
	delay -= dt
	if delay>0: return
	var level := get_tree().current_scene
	if not is_instance_valid(level) or Net.roster.size()!=2: return
	if state == "yard" and level.scene_file_path == Game.TRAINING_YARD:
		if index == 6:
			print("PASS five Glassmere party encounters")
			set_process(false)
			get_tree().create_timer(1.5 if Net.is_host() else 1.).timeout.connect(func(): get_tree().quit())
			return
		if Net.is_host():
			if Net._peers_here(Net.visit()).size()!=1: return
			key(KEY_F6)
			key(KEY_1+index)
		state = "enter"
		return
	if index == 5 and level.scene_file_path == "res://scenes/salt_court_trial.tscn":
		if not level.room.trial or not level.player.action_camera:
			get_tree().quit(3)
			return
		if Net.is_host() and Net._peers_here(Net.visit()).size() != 1: return
		if state == "enter":
			print("PASS Great Sluice party entry")
			state = "sluice"
			delay = 2.0 if Net.is_host() else 0.2
		elif state == "sluice":
			if Net.is_host(): key(KEY_F6)
			index += 1
			state = "yard"
		return
	if not level is Arena or level.kind != index: return
	if not level.player.action_camera:
		get_tree().quit(4)
		return
	var fight := level as Arena
	if Net.is_host() and fight.phase in [Arena.READY,Arena.LANE,Arena.OPEN]:
		fight.left = minf(fight.left,1.1)
	if state == "enter" and fight.phase == Arena.LANE and not wiped:
		fight.player.take_damage(fight.player.max_health*10.,&"physical","Wipe test")
		state = "wipe"
	elif state == "wipe" and fight.phase == Arena.WIPE:
		print("WIPE")
		wiped = true
		state = "enter"
	elif state == "enter" and fight.phase == Arena.LANE:
		capture("lane")
		print("LANE ",fight.boss.display_name)
		if index == 2 and Net.is_client():
			fight.player.targeting.set_target(fight.boss)
			print("Stormcaller slot 1 ",fight.player.combat.try_use(0))
		if index == 0 and Net.is_client(): strike(fight.boss,fight.player,fight.boss.max_health*.5)
		state = "task"
	elif state == "task" and fight.phase == Arena.TASK:
		if index == 2:
			print("Stormcaller damage ",fight.boss.max_health-fight.boss.health)
			if fight.boss.health>=fight.boss.max_health:
				print("FAIL missing ability damage")
				get_tree().quit(2)
				return
		if index == 1 and Net.is_host():
			before_wire = fight.player.health
			fight.player.position = Vector3(-4,0,-3)
			if Arena.crosses_wire(Vector3(-4,0,3),Vector3(-4,0,-3),2) or not Arena.crosses_wire(Vector3(-4,0,3),Vector3(-4,0,-3),1):
				print("FAIL broken wire still live or left wire missed")
				get_tree().quit(5)
				return
		capture("task")
		print("TASK ",fight.mask)
		state = "attack"
		delay = .45
	elif state == "attack":
		if index == 1 and Net.is_host():
			if fight.player.health >= before_wire:
				print("FAIL wire crossing did not hurt")
				get_tree().quit(5)
				return
			print("PASS live briar crossing and cut gap")
		if Net.is_client():
			for node in fight.nodes:
				if node.enabled: strike(node,fight.player,1000.)
		state = "break"
	elif state == "break" and fight.mask == 0:
		if index == 4 and fight.phase == Arena.TASK:
			if Net.is_host(): fight.left = minf(fight.left,.6)
			return
		if fight.phase != Arena.OPEN: return
		state = "finish"
		delay = .2
	elif state == "finish":
		if Net.is_client(): strike(fight.boss,fight.player,fight.boss.max_health*2.)
		state = "victory"
	elif state == "victory" and fight.phase == Arena.WON:
		print("WON ",fight.boss.display_name)
		if Net.is_client():
			index += 1
			state = "yard" if index >= 5 else "enter"
		else:
			state = "exit"
			delay = 1.
	elif state == "exit":
		if Net.is_host(): key(KEY_F6)
		index += 1
		state = "yard"

func capture(stage: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--captures"): return
	var file := "res://../party-images/%d-%s.jpg" % [index,stage]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(file,.94)

func strike(enemy: EnemyBase, player: Player, amount: float) -> void:
	enemy.take_hit(HitInfo.make(amount,&"physical",&"cut","Cut",player))
