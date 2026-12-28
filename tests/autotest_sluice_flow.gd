extends Node
const Flow = preload("res://scripts/dungeon/salt_court/sluice_flow.gd")
var failures := 0

func _ready() -> void:
	run.call_deferred()

func check_flow(flow: Flow, full: bool) -> void:
	var hit := flow.position + flow.impact.position
	var aligned := absf(hit.y - maxf(0, flow.bank.water.level)) < 0.055
	var clear := flow.bank.side < 0 or hit.z + 0.5 <= -15
	var visual := flow.find_children("*", "CollisionObject3D", true, false).is_empty()
	var pressure_ok := flow.pressure == (1.0 if full else 0.0)
	print(flow.name, " contact ", hit, " pressure ", flow.pressure)
	if not (aligned and clear and visual and pressure_ok):
		failures += 1

func run() -> void:
	var scene := get_tree().current_scene
	var room := scene.room as SenanRoom
	var boss := room.boss as Senan
	var west := room.get_node("WestPour") as Flow
	var east := room.get_node("EastPour") as Flow
	boss.set_physics_process(false)
	scene.player.hide()
	scene.player.set_physics_process(false)
	for hud in scene.find_children("*", "CanvasLayer", true, false):
		hud.hide()
	var film := "--film" in OS.get_cmdline_user_args()
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.make_current()
	camera.fov = 63
	var frames := 240 if film else 150
	for i in frames:
		var t := i / 20.0
		if t < 3.5:
			camera.position = Vector3(8 - t, 5.9, 8 - t)
			camera.look_at(Vector3(-3, 5.5, -15))
		elif t < 6.0:
			camera.position = Vector3(-6.5 - (t - 3.5) * 0.64, 3.1, -7.8)
			camera.look_at(Vector3(-12, 4.6, -15.6))
		elif t < 8.0:
			camera.position = Vector3(-12, 3.6 + (t - 6.0) * 0.65, 4)
			camera.look_at(Vector3(-21, 6.8, -4))
		else:
			camera.position = Vector3(6, 5.1, -9 + (t - 8))
			camera.look_at(Vector3(12.8, 5.8, -16))
		if i == 12:
			check_flow(west, true)
			check_flow(east, false)
		if i == (168 if film else 24):
			boss._set_wet(0, false, 1.6)
			boss._set_wet(1, true, 1.6)
		await get_tree().process_frame
	check_flow(west, false)
	check_flow(east, true)
	print("Flow failures ", failures)
	get_tree().quit(failures)
