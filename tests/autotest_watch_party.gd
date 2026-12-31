extends "res://tests/autotest_coop.gd"
const CITY := "res://prototypes/street_watch/watch.tscn"

func _ready() -> void:
	go.call_deferred()

func go() -> void:
	await wait(.5)
	Game.debug_god_mode = true
	_role = "host" if Net.is_host() else "guest"
	check(await wait_until(func(): return Net.roster.size()==2, 40.),"connected")
	if Net.is_host():
		await wait(1.)
		var window := StartWindow.show_in(get_tree())
		window.street_watch.button_pressed = true
		window.go(&"shingle")
	if not await wait_until(func(): return Net.current_scene_path()==CITY and Net.local_player()!=null,100.):
		get_tree().quit(2)
		return
	var city := get_tree().current_scene
	var gate = city.tide_lock
	check(await wait_until(func():return Party.members(get_tree()).size()==2,60.),"in city")
	check(not gate.is_open,"locked")
	for i in 3:
		if Net.is_host() == (i!=1):
			await wait(1.)
			var p:=Net.local_player()
			p.global_position=gate.switches[i].global_position+Vector3.UP*.2
			p.velocity=Vector3.ZERO
		check(await wait_until(func():return gate.done_count()>=i+1,18.),"seal "+str(i))
	check(gate.is_open and city.run.entries.has(&"nine"),"shared open gate")
	if Net.is_host():await wait(3.)
	await finish()
