extends "res://tests/autotest_eye_route.gd"

func run() -> void:
	await super.run()
	var start_eye := p.first_person
	await wait(91.0)
	check(not running and banner.text.begins_with("ROUTE COMPLETE"), "manual course complete")
	for code in [KEY_X, KEY_ENTER]:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = down
			Input.parse_input_event(e)
			await wait(0.1)
	check(p.first_person != start_eye and running and tick > 0 and tick < 60, "manual perspective switch and restart")
	get_tree().quit(1 if failed else 0)
