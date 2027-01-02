extends Node
## The engaged boss owns the top strip even while the player looks away.

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	await get_tree().create_timer(0.5).timeout
	var scene := get_tree().current_scene
	var p: Player = scene.player
	var hud: Hud = scene.hud
	var boss: BossBase = scene.run.bosses[0]
	var ok := not hud._boss_panel.visible
	p.global_position = boss.arena_center + Vector3(0, 0.3, 10)
	p.camera_yaw = 0
	p.camera_pitch = 0.06
	boss.engage()
	boss.health = boss.max_health * 0.68
	boss.apply_soaked(5.0)
	for id in [&"thorned", &"rended", &"malice_7"]:
		boss.auras.apply(id, 5.0)
	await get_tree().create_timer(0.8).timeout
	ok = ok and hud.boss_marks.boss == boss and Hud.AilmentBars.flags(boss) == 15
	var strip := hud._boss_hp.get_global_rect()
	ok = ok and strip.position.y - hud._boss_name.get_global_rect().end.y >= 22
	ok = ok and hud._boss_info.get_global_rect().position.y - strip.end.y >= 33
	var viewport := get_viewport().get_visible_rect().size
	ok = ok and hud._boss_panel.visible and not boss.shows_health()
	ok = ok and hud._boss_name.text == boss.display_name and is_equal_approx(hud._boss_hp.value, 0.68)
	ok = ok and strip.size.x > viewport.x * 0.7 and strip.position.y < viewport.y * 0.14
	ok = ok and absf(strip.get_center().x - viewport.x / 2.0) < 2
	print("BOSS ",boss.display_name," ",strip," ",hud._boss_hp.value," ",hud._boss_panel.visible)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--out=").path_join("Boss-HUD.png"))
	p.camera_yaw = PI
	await get_tree().create_timer(0.25).timeout
	ok = ok and hud._boss_panel.visible
	boss.reset_boss()
	hud._update_run()
	ok = ok and not hud._boss_panel.visible
	print("PASS boss strip" if ok else "FAIL boss strip")
	get_tree().quit(0 if ok else 1)
