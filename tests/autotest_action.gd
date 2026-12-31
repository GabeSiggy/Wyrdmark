extends Node
## AX1–AX5. Real mouse input and reticle, with no bot target injection.
var failed := 0
var hits: Array[float] = []
var p: Player

func _ready() -> void:
	if not OS.get_cmdline_user_args().has('--practice'):
		run.call_deferred()

func check(value: bool, what: String) -> void:
	print(("ok " if value else "FAIL ") + what)
	if not value:
		failed += 1

func hold(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * .5
	event.global_position = event.position
	Input.parse_input_event(event)

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func run() -> void:
	await wait(.8)
	p = get_tree().get_first_node_in_group(&"player") as Player
	check(p.action_camera, "AX2 action steering starts enabled")
	if "--verify-steam" in OS.get_cmdline_user_args():
		check(Engine.has_singleton("Steam") and ClassDB.class_exists(&"SteamMultiplayerPeer"), "Steam extension and multiplayer peer loaded")
	var knight := p.class_id in [&"barrow_knight", &"wreck_captain"]
	p.global_position = Vector3(-22,.1,-7.4 if knight else 0.0)
	p.camera_yaw = 0
	p.camera_pitch = -.15
	await wait(1.2)
	var dummy := p.targeting.aimed_enemy()
	print("class ",p.class_id," enemy ",dummy," pitch ",p.camera_pitch)
	check(dummy != null and dummy.display_name == "Lone Dummy", "AX1 reticle sees isolated dummy")
	p.combat.dealt_damage.connect(func(hit: HitInfo, _e: EnemyBase):
		hits.append(hit.amount)
		print("hit ",hit.ability_name," ",hit.amount))
	hold(true)
	await wait(.22)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://action-"+String(p.class_id)+".jpg",.95)
	await wait(1.39)
	check(p.basic.beats==3 and hits.size()==3 and p.basic.step==0,"AX5 three hits wrap to first")
	check(p.targeting.current_target==null and p.combat.slate.is_empty(),"AX1/4 no lock or carve")
	p.camera_yaw=PI
	p.camera_pitch=.53
	await wait(1.0)
	check(p.basic.beats==3 and p.targeting.aimed_enemy()==null,"AX1 turning away stops hits")
	hold(false)
	p.camera_yaw=0
	p.camera_pitch=-.15
	await wait(.9)
	check(not p.basic.held and p.basic.beats==3,"AX3 release stops")
	hold(true)
	await wait(.17)
	check(p.basic.beats==4 and p.basic.step==1,"AX5 restart on first beat")
	p.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(.91)
	check(not p.basic.held and p.basic.beats==4,"AX3 focus loss cancels")
	hold(false)
	await wait(.1)
	p.camera_yaw=PI
	if p.first_person:
		# The orbit camera's offset used to put the west dummy inside the cone.
		# At eye height it sits two metres to the side of a straight 180 turn.
		var sight := Vector3(-24, 1.2, 4) - p.camera.global_position
		p.camera_yaw = atan2(-sight.x, -sight.z)
		p.camera_pitch = asin(sight.normalized().y)
	await wait(.7)
	var next := p.targeting.aimed_enemy()
	check(next!=null and next!=dummy, "AX1 turning acquires the opposite dummy")
	if p.first_person:
		check(next != null and next.display_name == "Sparring Dummy", "AX1 selected the aimed sparring dummy")
	hold(true)
	await wait(.25)
	check(p.basic.beats==(4 if knight else 5),"AX5 opposite target respects melee reach")
	hold(false)
	await wait(.25)
	p.camera_yaw = 0
	p.camera_pitch = -.15
	await wait(.9)
	if p.class_id == &"stormcaller":
		var count := p.basic.beats
		check(p.combat.try_use(p.combat.slot_of(&"lightning_bolt")), "AX4 ability starts")
		hold(true)
		await wait(.4)
		check(p.combat.casting != null and p.basic.beats == count, "AX4 primary yields to cast")
		var old_hits := hits.size()
		p.camera_pitch = .53
		await wait(2.0)
		check(hits.size() == old_hits, "AX1 aiming away before cast finishes misses")
		hold(false)
		p.camera_pitch = -.15
		await wait(.8)
	hold(true)
	await wait(.2)
	Settings.open_menu()
	check(not p.basic.held, "AX3 menu clears held attack")
	Settings.close_menu()
	hold(false)
	await wait(4.0)
	print("ACTION ",p.class_id," failures ",failed)
	get_tree().quit(1 if failed else 0)
