extends Node
## Plays the Training Yard by itself: soaks the pack, chains lightning, spends the Slate,
## and saves screenshots to user://screenshots. Run with:
##   godot --path . -- --autotest=yard

var shots_dir := "user://screenshots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.debug_god_mode = true
	run.call_deferred()


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [shots_dir, name])
	print("screenshot ", name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func run() -> void:
	await wait(1.0)
	var p := player()
	var c := p.combat
	p.camera_pitch = -0.25
	await shot("yard_start")
	# Walk up to the pack, Tidal Surge it, then Lightning Bolt to chain.
	p.global_position = Vector3(0, 0.2, 2)
	await wait(0.3)
	c.try_use(c.slot_of(&"tidal_surge"))
	await wait(1.6)
	p.targeting.tab_target()
	c.try_use(1)
	await wait(1.0)
	await shot("yard_casting")
	await wait(1.2)
	await shot("yard_chain")
	c.try_use(c.slot_of(&"static_arc"))
	await wait(1.6)
	c.try_use(1)
	await wait(2.2)
	print("slate ", c.slate.runes, " pattern ", c.slate.pattern())
	c.try_use(c.slot_of(&"call_the_thunderhead"))
	await wait(0.15)
	await shot("yard_spender")
	print("meter total ", c.meter_total, " best chain ", c.meter_best_chain)
	await wait(1.0)
	get_tree().quit()
