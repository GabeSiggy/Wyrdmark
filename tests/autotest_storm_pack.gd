extends "res://tests/autotest_storm_weapons.gd"

var landings := 0
var heavy := "--storm-heavies" in OS.get_cmdline_user_args()


func begin() -> void:
	await super.begin()
	if pair.members().size() != (12 if heavy else 10):
		printerr("FAIL unexpected encounter size")
		get_tree().quit(1)
		return
	(p.combat as StormcallerCombat).slam_landed.connect(func() -> void: landings += 1)
	p.combat.dealt_damage.connect(func(hit: HitInfo, foe: EnemyBase) -> void:
		print("CONTACT ",snappedf(Game.time-start,0.01)," ",foe.get_instance_id()," ",foe in pair.members()," ",foe.health," ",hit.ability_name))
	for mob in pair.members():
		print("PACK ",mob.data.id," ",mob.global_position," ",mob.health)


func _process(delta: float) -> void:
	frame += 1
	var t := Game.time-start
	var target: EnemyBase
	var best := INF
	var remaining := 0
	for foe in pair.members():
		if is_instance_valid(foe) and not foe.is_dead:
			remaining += 1
			var score := p.camera.global_position.distance_to(foe.center()) + 3.0 * (1.0+p.camera.global_basis.z.dot(p.camera.global_position.direction_to(foe.center())))
			if score < best:
				best = score
				target = foe
	var c := p.combat as StormcallerCombat
	var kit := c.kit
	var at := p.global_position
	var to := (target.center() if target else Vector3(-34,-12.8,25)) - p.camera.global_position
	if at.x > -9 and opening < 0:
		to = Vector3(-1,-0.06,-0.17)
	var walk := target != null and ((at.x > -12 and opening < 0) or (family != "wand" and to.length() > (4.1 if family=="hammer" else 3.1)))
	if target and opening >= 0 and at.x < -4 and to.length() < (5.0 if family=="wand" else (1.95 if family=="hammer" else 1.45)):
		Input.action_press("move_back")
	else:
		Input.action_release("move_back")
	if walk:
		Input.action_press("move_forward")
	else:
		Input.action_release("move_forward")
	p.camera_yaw = lerp_angle(p.camera_yaw,atan2(-to.x,-to.z),minf(1,delta*10))
	p.camera_pitch = lerpf(p.camera_pitch,asin(to.normalized().y),minf(1,delta*10))
	var aim := target != null and p.targeting.aimed_enemy() != null
	if t>0.55 and t<1.0 and c.cooldowns.gcd_remaining <= 0:
		c.try_use(c.slot_of(&"tide_barrier"))
	if aim and at.x < -11 and opening < 0 and c.try_use(c.slot_of(&"drench")):
		opening = t
	if opening >= 0 and target:
		if to.length() < 6.0 and c.cooldowns.gcd_remaining <= 0 and kit.style.contact < 0 and c.cooldowns.remaining(&"tidal_surge")<=0:
			c.try_use(c.slot_of(&"tidal_surge"))
		if (family=="blades" or heavy) and to.length()<5.0:
			for key in [&"rain_ward", &"maelstrom"]:
				if c.cooldowns.remaining(key)<=0 and c.try_use(c.slot_of(key)):
					print("BUFF ",key," ",t)
		if heavy and family == "blades" and t > 6.5 and t < 7.0 and c.cooldowns.remaining(&"riptide") <= 0:
			Input.action_press("move_back")
			c.try_use(c.slot_of(&"riptide"))
		fire(family != "hammer" or to.length() < 4.6)
		if aim and c.cooldowns.gcd_remaining <= 0 and family != "hammer" and kit.style.ready(kit, family):
			var skill := &"lightning_bolt" if family == "wand" else &"static_arc"
			if c.try_use(c.slot_of(skill)):
				spent += 1
		if heavy and family == "blades" and aim and c.cooldowns.gcd_remaining <= 0 and c.slate.runes.size() == 3:
			c.try_use(c.slot_of(&"call_the_thunderhead"))
		if heavy and family == "blades" and aim and c.cooldowns.gcd_remaining <= 0 and c.static_full():
			c.try_use(c.slot_of(&"lightning_bolt"))
		if family == "hammer" and aim and not target.is_soaked() and c.cooldowns.gcd_remaining <= 0 and kit.style.contact < 0:
			c.try_use(c.slot_of(&"drench"))
	elif not target and finish < 0:
		fire(false)
		finish = t
		print("RESULT ",kit.style.best_cleave," healed ",kit.style.mended," precise ",kit.style.precise," feel ",p.has_node("Feel"))
		print("CLEAR ",family," ",finish-opening," hp ",p.health," beats ",p.basic.beats," spent ",spent)
	if frame%15 == 0:
		print("STEP ",t," ",at," dist ",to.length()," aim ",aim," hp ",p.health," left ",remaining)
	if (finish >= 0 and t > finish+1.1) or t>45 or p.is_dead:
		var passed := opening >= 0 and finish >= 0 and p.basic.beats > 0 and (family=="hammer" or spent>0)
		match family:
			"hammer": passed = passed and kit.style.best_cleave >= 2 and landings == p.basic.beats and landings > 0
			"wand": passed = passed and kit.style.precise > 0
			"blades": passed = passed and kit.style.mended > 0
		print("PASS " if passed else "FAIL ",family)
		get_tree().quit(0 if passed else 1)
