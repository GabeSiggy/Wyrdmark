extends Node
## Follow Ring Street with movement input. No damage injection or forced target.
var p: Player
var pair: Pack
var frame := 0
var opening := -1.0
var finish := -1.0
var start := 0.0
var cast_count := 0
var revised := false

func _ready() -> void:
	set_process(false)
	begin.call_deferred()


func begin() -> void:
	await get_tree().create_timer(0.4).timeout
	p = Net.local_player()
	for group: Pack in get_tree().get_nodes_in_group("packs"):
		if group.pack_name == "The Streets 8":
			pair = group
	revised = "--storm-tempo" in OS.get_cmdline_user_args()
	var city := get_tree().current_scene
	var reduced := revised or "--short-packs" in OS.get_cmdline_user_args()
	if not pair or not p.first_person or p.gear_power() != 0.75 or city.tempo != revised or city.short_packs != reduced:
		push_error("Wrong Ring Street comparison setup")
		get_tree().quit(1)
		return
	var expected := 0.45 if reduced else 1.0
	for pack: Pack in get_tree().get_nodes_in_group("packs"):
		if pack.get_parent() != city:
			continue
		for enemy: Enemy in pack.members():
			if not is_equal_approx(enemy.max_health, enemy.data.max_health * Game.trash_health_scale() * expected):
				push_error("Unexpected pack scaling")
				get_tree().quit(1)
				return
	if not is_equal_approx(city.watchman.max_health, city.watchman.data.max_health * Game.enemy_health_scale()):
		push_error("Bell Warden health changed")
		get_tree().quit(1)
		return
	p.global_position = Vector3(0, -13.8, 44)
	p.respawn_point = p.global_position
	p.camera_yaw = PI * 0.5
	p.camera_pitch = -0.07
	start = Game.time
	p.combat.dealt_damage.connect(func(hit: HitInfo, foe: EnemyBase) -> void:
		print("HIT ", snappedf(Game.time-start,0.01), " ", hit.ability_name, " ", hit.amount, " left ", foe.health))
	print("BEGIN ",pair.global_position," ",p.gear_power()," ",pair.members()[0].health," ",p.combat.gcd_length())
	set_process(true)


func _process(delta: float) -> void:
	frame += 1
	var t := Game.time - start
	var target: EnemyBase
	for foe in pair.members():
		if is_instance_valid(foe) and not foe.is_dead:
			target = foe
			break
	var at := p.global_position
	var point := target.center() if target else Vector3(-34,-12.8,25)
	var to := point - p.camera.global_position
	var walking := at.x > -12 or (opening < 0 and at.x > -20)
	if at.x > -9:
		to = Vector3(-1,-0.06, -0.17)
	if walking:
		Input.action_press("move_forward")
	else:
		Input.action_release("move_forward")
	p.camera_yaw = lerp_angle(p.camera_yaw,atan2(-to.x,-to.z),minf(1,delta*8))
	p.camera_pitch = lerpf(p.camera_pitch,asin(to.normalized().y),minf(1,delta*8))
	var c := p.combat
	if target and at.x < -11 and c.casting == null and c.cooldowns.gcd_remaining <= 0 and p.targeting.aimed_enemy() == target:
		if c.try_use(0 if cast_count % 7 == 0 else 1):
			if opening < 0:
				opening = t
			cast_count += 1
	if not target and finish < 0:
		finish = t
		print("CLEAR ",finish-opening," hp ",p.health," casts ",cast_count," arcs ",(c as StormcallerCombat).meter_chain_hits)
	if frame % 15 == 0:
		print("STEP ",t," ",at," target ",point," hp ",p.health)
	if (finish >= 0 and t > finish+1.3) or t>70 or p.is_dead:
		print("RESULT revised=", revised, " dead=", p.is_dead, " elapsed=", t-opening)
		var passed := opening >= 0 and (finish >= 0 or (not revised and p.is_dead))
		if revised:
			passed = passed and finish - opening <= 18 and (c as StormcallerCombat).meter_chain_hits > 0
		get_tree().quit(0 if passed else 1)
