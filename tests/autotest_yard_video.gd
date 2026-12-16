extends Node
## A paced showcase of the Stormcaller in the Training Yard, for recording a video:
##   godot --path . --write-movie yard.avi --fixed-fps 30 -- --autotest=yard_video


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func caption(text: String) -> void:
	Game.announce(text, Color(0.75, 0.9, 1.0))


func face(p: Player, at: Vector3) -> void:
	var to := at - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)


## Uses an ability and waits for its cast plus a short pause.
func use(i: int, pause: float = 0.4) -> void:
	var c := player().combat
	while not c.try_use(i):
		await wait(0.1)
		if c.casting == null and c.cooldowns.remaining(c.abilities[i].id) > 3.0:
			return
	while c.casting != null:
		await wait(0.05)
	await wait(pause)


func run() -> void:
	var p := player()
	var hud := get_tree().get_first_node_in_group(&"player").get_parent().find_children("*", "Hud", true, false)[0] as Hud
	hud._help.visible = false
	p.camera_pitch = -0.32
	p.zoom = 10.0
	caption("Wyrdmark prototype: the Stormcaller in the Training Yard")
	await wait(3.0)
	# Walk up to the pack.
	p.global_position = Vector3(0, 0.3, 5)
	face(p, Vector3(0, 0, -8))
	await wait(1.0)
	var dummies := p.targeting.alive_enemies()
	var front: EnemyBase = null
	for d in dummies:
		if d.global_position.distance_to(Vector3(0, 0, -6)) < 0.5:
			front = d
	p.targeting.set_target(front)
	caption("Lightning on a dry target: no chain")
	await use(1, 1.0)
	caption("Tidal Surge (4): a cone that Soaks the whole pack")
	await wait(1.0)
	await use(3, 1.2)
	caption("Lightning Bolt now chains through Soaked dummies")
	await use(1, 0.6)
	await use(1, 0.6)
	caption("Three Sparks on the Rune Slate...")
	await use(2, 0.6)
	await wait(1.0)
	caption("...Call the Thunderhead (5): a Triad of Spark calls a Thunderstorm")
	await use(4, 2.0)
	caption("Drench (1) carves Tide runes. Three Tides = Whirlpool")
	await use(0, 0.3)
	await use(0, 0.3)
	await use(0, 0.3)
	await use(4, 3.0)
	caption("A mix of Tide and Spark = Electrified Water, a shocking puddle")
	await use(0, 0.2)
	await use(1, 0.2)
	await use(2, 0.2)
	await use(4, 4.0)
	caption("Maelstrom (6): every lightning hit chains to ALL Soaked enemies")
	await use(3, 0.5)
	await use(5, 0.5)
	await use(1, 0.5)
	await use(1, 0.5)
	await use(1, 1.5)
	caption("Drenched Dummies stand in the tide pool and are always Soaked")
	p.global_position = Vector3(10, 0.3, 6)
	face(p, Vector3(16, 0, -2))
	await wait(1.0)
	for d in p.targeting.alive_enemies():
		if d.display_name == "Drenched Dummy":
			p.targeting.set_target(d)
			break
	await use(2, 0.4)
	await use(1, 0.4)
	caption("Walk in the water for 2s and you get Soaked too")
	p.global_position = Vector3(16, 0.3, 1)
	await wait(3.5)
	caption("Portals at the back lead into Saltgrave Barrow")
	p.global_position = Vector3(0, 0.3, 14)
	face(p, Vector3(0, 0, 24))
	await wait(4.0)
	get_tree().quit()
