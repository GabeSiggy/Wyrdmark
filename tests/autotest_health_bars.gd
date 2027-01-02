extends Node
## Health bars above enemies and your own in the middle (specs/health-bars).
##   godot --headless --fixed-fps 60 --path . -- --autotest=health_bars [--out=DIR for a picture, needs a window]

var failures: int = 0


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	go.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func bar_of(e: EnemyBase) -> EnemyHealthBar:
	return e.find_children("*", "EnemyHealthBar", false, false)[0] as EnemyHealthBar


func spawn(id: String, at: Vector3) -> Enemy:
	var e := Enemy.from_data(load("res://data/enemies/%s.tres" % id) as EnemyData)
	get_tree().current_scene.add_child(e)
	e.global_position = at
	e.spawn_position = at
	e.auras.apply(&"stunned", 60.0)
	return e


func go() -> void:
	get_window().size = Vector2i(1600, 900)
	# Only the picture needs drawing. This needs --fixed-fps 60, and must go if the game gets GPU particles.
	RenderingServer.render_loop_enabled = false
	await wait(0.5)
	var me := get_tree().get_first_node_in_group(&"player") as Player
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	Game.debug_god_mode = true
	var away := me.facing()
	var side := away.cross(Vector3.UP)
	var here := me.global_position
	var foes: Array[Enemy] = []
	var crew := ["ebbwalker_raider", "drowned_huscarl", "barrow_wight"]
	for i in crew.size():
		foes.append(spawn(crew[i], here + away * (7.0 + i * 3.0) + side * (i * 3.0 - 3.0)))
	var folk := spawn("townsfolk", here + away * 9.0 - side * 6.0)
	await wait(0.3)
	check(not bar_of(foes[0]).visible and not foes[0]._name_label.visible, "HB1 ordinary enemies have no plate")
	me.targeting.current_target = foes[0]
	hud._update_target()
	check(not hud._target_hp.visible, "HB1 aiming at ordinary enemies reveals no secondary health")
	me.targeting.current_target = null
	var e := foes[1]
	var bar := bar_of(e)
	e.auras.apply(&"warded",3.)
	e.auras.apply(&"rooted",3.)
	await wait(.25)
	var effects := e.get_node("OverheadEffects")
	check(effects.visible and effects.get_child_count()==2,"HB effects separate buffs and debuffs")
	check(effects.get_child(0).text.contains("Rooted") and effects.get_child(1).text.contains("Warded"),"HB timed status names")
	if OS.get_cmdline_user_args().has("--status-photo"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://../status-preview.jpg",.94)
	e.auras.remove(&"warded")
	e.auras.remove(&"rooted")
	await wait(.25)
	for row in effects.get_children():

		check(not row.is_visible_in_tree() or (not row.text.contains("Rooted") and not row.text.contains("Warded")),"HB removed effects disappear")
	check(bar.visible and is_equal_approx(bar.shown(), 1.0), "HB1 an enemy has a full bar")
	check(bar.global_position.y > e.global_position.y + e.body_height, "HB1 above its head")
	e.health = e.max_health * 0.4
	await wait(0.1)
	check(is_equal_approx(bar.shown(), 0.4), "HB1 it follows its health")
	check(not bar_of(folk).visible, "HB3 calm townsfolk have none")
	(folk as Townsfolk).turn(10.0)
	await wait(0.1)
	check(not bar_of(folk).visible, "HB3 turned townsfolk are not heavy")
	me.health = me.max_health * 0.8
	await wait(0.1)
	var mine := hud._player_hp.get_global_rect()
	var screen := get_viewport().get_visible_rect().size
	check(absf(mine.get_center().x - screen.x * 0.5) < 8.0, "HB4 your health is in the middle (%.0f of %.0f)" % [mine.get_center().x, screen.x])
	var buttons := (hud._slots[0]["panel"] as Control).get_global_rect()
	for s: Dictionary in hud._slots:
		buttons = buttons.merge((s["panel"] as Control).get_global_rect())
	var block := mine.merge(hud._player_mana.get_global_rect())
	check(block.end.y <= buttons.position.y and buttons.position.y - block.end.y < 12.0, "HB4 right above the buttons")
	check(hud._cast_bar.get_global_rect().end.y <= mine.position.y and (hud._slate_boxes[0].get_global_rect()).end.y <= hud._cast_bar.get_global_rect().position.y, "HB4 cast bar and Tally don't cover it")
	check(hud._hp_fill.bg_color == Hud.HP_COLOR, "HB5 it is green")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			RenderingServer.render_loop_enabled = true
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(a.trim_prefix("--out=").path_join("health-bars.jpg"), 0.92)
			RenderingServer.render_loop_enabled = false
	me.health = me.max_health * 0.2
	await wait(0.05)
	check(hud._hp_fill.bg_color == Hud.HP_LOW_COLOR, "HB5 and red when it is low")
	e.kill()
	await wait(0.1)
	check(not bar.visible, "HB1 a dead enemy has no bar")
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)
