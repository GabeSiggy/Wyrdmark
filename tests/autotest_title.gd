extends Node
## Plays the title screen by itself with a throwaway save folder (specs/title-screen):
##   godot --path . res://scenes/character_select.tscn -- --autotest=title
## Title, flight, skipping it, the heroes changing places, back to the title, and a first launch.

const FOLDER := "user://autotest_title/"
const CAST: Array[StringName] = [&"stormcaller", &"barrow_knight", &"ogham_seer", &"wreck_captain", &"grief_binder", &"barrow_knight"]

var fails: int = 0


func _ready() -> void:
	run.call_deferred()


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails += 1


func until(what: Callable, seconds: float = 20.0) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await get_tree().process_frame
	return false


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func press(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
	await frames(2)


func screen() -> CharacterSelect:
	return get_tree().current_scene as CharacterSelect


func make_cast(count: int) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER + CharacterStore.FOLDER)
	for dir: String in [FOLDER + CharacterStore.FOLDER, FOLDER]:
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + file)
	Game.store = CharacterStore.new(FOLDER)
	for i in count:
		var look := CharacterLook.new()
		look.char_name = "Hero " + "ABCDEF"[i]
		look.start_as(CAST[i])
		var cfg := ConfigFile.new()
		cfg.set_value("progress", "player_class", String(CAST[i]))
		cfg.set_value("character", "look", look.to_save())
		Game.store.write(i + 1, cfg)


func open_title() -> void:
	CharacterSelect.title_wanted = true
	get_tree().change_scene_to_file(Game.CHARACTER_SELECT)
	await frames(3)


func run() -> void:
	make_cast(6)
	await open_title()
	var s := screen()
	var stage := s._stage
	expect(s._title.visible and not s._ui.visible and stage.travel == 0.0, "T1 the game opens on the title, far out on the lake")
	expect(s.picked == 1 and stage.preview != null, "T1 the hero you played last already stands at the gate")
	await until(func() -> bool: return s._title.awake)
	# T11: quiet brings a guest, a touch starts the wait again, and the flight sends the guest away.
	var guests := stage.lake.guests
	guests.quiet = guests._wait - 1.0
	var nudge := InputEventMouseMotion.new()
	nudge.relative = Vector2(4, 0)
	Input.parse_input_event(nudge)
	await frames(3)
	expect(guests.quiet < 1.0 and guests.now == null, "T11 a touch of the mouse starts the wait again")
	guests.quiet = guests._wait
	expect(await until(func() -> bool: return guests.now != null), "T11 after a quiet while a boss passes by behind the mountains")
	await frames(20)
	expect(guests.t > 0.0 and not stage.flying, "T11 it is on its way and nothing else happened")
	await press(KEY_ESCAPE)
	expect(Settings.is_menu_open() and not stage.flying, "T3 Esc opens the settings, not the flight")
	Settings.close_menu()
	await press(KEY_SPACE)
	expect(stage.flying, "T4 any key starts the flight")
	expect(not guests.watching and guests._leaving, "T11 the guest fades when you set off")
	await until(func() -> bool: return stage.travel > 0.6)
	var first: float = stage.lake.stone_marks[-1].get_shader_parameter("lit")
	expect(first > 0.5 and stage.lake.stone_marks[0].get_shader_parameter("lit") < first, "T4 the stones light up as you pass them")
	expect(stage.flying and not s._ui.visible, "T4 the list waits for the end of the flight")
	await press(KEY_SPACE)
	expect(not stage.flying and stage.travel == 1.0 and s._ui.visible, "T4 a second key ends the flight at once")
	expect(get_tree().current_scene == s and not s._leaving, "T4 that key did not press a button too")

	expect(await until(func() -> bool: return guests.now == null), "T11 and is gone at the gate")

	# T5: everybody has one place.
	await until(func() -> bool: return stage._heroes.size() >= 5)
	await frames(30)
	expect(stage._heroes.size() == 5 and 0 not in stage._waiting, "T5 four others wait behind the picked hero")
	for id: int in [3, 6, 2, 6, 1]:
		s.pick(id)
		await frames(2)
		var here := stage._heroes.find_key(stage.preview) as int
		var seen := {here: true}
		for other in stage._waiting:
			seen[other] = true
		expect(here == id and seen.size() == 5 and stage._heroes.size() == 5, "T5 hero %d steps forward, nobody is in two places" % id)
		expect(s._name.text == s._character(id)["look"].char_name, "T5 the name under the hero follows")
	for c: StringName in ClassData.IDS:
		var m := StageMood.of(c)
		expect(m.price != "" and m.mark < VowMarks.all.size(), "T6 %s has its words and its mark" % c)

	# Deleting one that stands in front, then the way back.
	s.delete()
	s.delete()
	await frames(40)
	expect(not stage._heroes.has(1) and 1 not in stage._waiting and s.characters.size() == 5 and stage.preview != null, "T5 a deleted hero is gone from the stage")
	s.back_to_title()
	expect(await until(func() -> bool: return s._title.visible and stage.travel == 0.0), "T4 the way back to the title works")
	await until(func() -> bool: return s._title.awake)
	await press(KEY_ENTER)
	expect(stage.flying, "T4 and it can begin again")
	expect(await until(func() -> bool: return not stage.flying and s._ui.visible), "T4 the flight ends by itself")
	s.play()
	s.play()
	expect(await until(func() -> bool: return Net.current_scene_path() == Game.RUNEWICK), "T7 through the door and into Hawmoor")
	expect(await until(func() -> bool: return get_tree().root.find_children("*", "Curtain", false, false).is_empty() and get_tree().root.get_children().all(func(n: Node) -> bool: return not n is Curtain)), "T7 the light clears again")
	expect(get_tree().root.get_children().all(func(n: Node) -> bool: return not n is TitleMusic), "T9 the theme has faded out")

	# A first launch: the title, then straight to making somebody.
	make_cast(0)
	await open_title()
	expect(screen() != null and screen()._title.visible, "T4 a first launch shows the title too")
	await until(func() -> bool: return screen()._title.awake)
	await press(KEY_SPACE)
	expect(await until(func() -> bool: return Net.current_scene_path() == Cosmetics.CREATION_SCENE), "T4 and then the creation screen")
	print("title autotest: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
