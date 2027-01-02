extends Node
## Plays through the character screens with a throwaway save folder (specs/character-select):
## an old single-character save, two characters side by side, the menu button, deleting, and
## the class stones in Runewick. Your real saves are never touched. Run with:
##   godot --path . -- --autotest=characters
## With a window it also saves screenshots to user://screenshots/characters_*.png.

const FOLDER := "user://autotest_characters/"

var fails: int = 0


func _ready() -> void:
	run.call_deferred()


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails += 1


## Also waits some frames, because on a slow machine loading a scene can eat the whole time.
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	for i in 10:
		await get_tree().process_frame


func shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://screenshots/characters_%s.png" % shot_name)


## Entering the world takes a walk through the gate (title-screen spec T7), so wait for the place itself.
func arrive(path: String) -> void:
	for i in 1200:
		if in_scene(path) and scene() != null:
			break
		await get_tree().process_frame
	await wait(0.5)


func scene() -> Node:
	return get_tree().current_scene


func in_scene(path: String) -> bool:
	return Net.current_scene_path() == path


func clear_folder() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER + CharacterStore.FOLDER)
	for dir: String in [FOLDER + CharacterStore.FOLDER, FOLDER]:
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + file)


func write_old_save() -> void:
	var progress := ConfigFile.new()
	progress.set_value("progress", "gold", 777)
	progress.set_value("progress", "player_class", "stormcaller")
	progress.set_value("progress", "bag", [{"kind": "material", "name": "Rune Dust", "count": 9}])
	progress.save(FOLDER + CharacterStore.OLD_PROGRESS)
	var look := CharacterLook.new()
	look.char_name = "Gabe"
	var looks := ConfigFile.new()
	looks.set_value("character", "look", look.to_save())
	looks.save(FOLDER + CharacterStore.OLD_LOOK)


func open_select() -> void:
	get_tree().change_scene_to_file(Game.CHARACTER_SELECT)
	await wait(0.5)


func run() -> void:
	clear_folder()
	Game.store = CharacterStore.new(FOLDER)
	await open_select()
	expect(in_scene(Cosmetics.CREATION_SCENE), "CH4 with no characters the creation screen opens")
	expect(scene().find_child("HawthornGate", true, false) != null, "CH10 the character stands at the hawthorn gate")
	expect(scene().find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Back"), "CH4 the first character has no Back button")

	write_old_save()
	Game.store = CharacterStore.new(FOLDER)
	await open_select()
	expect(in_scene(Game.CHARACTER_SELECT) and scene().characters.size() == 1, "CH5 the old save is the only character")
	expect(scene().characters[0]["look"].char_name == "Gabe" and scene().characters[0]["class"] == &"stormcaller", "CH5 it kept its name and class")
	scene().play()
	await arrive(Game.RUNEWICK)
	expect(in_scene(Game.RUNEWICK) and Game.gold == 777 and Game.bag.count_of("Rune Dust") == 9, "CH2 CH5 it plays with its old gold and bag")

	Settings.open_menu()
	expect(Settings.menu._character_button.visible, "CH6 the menu has Change character")
	Settings.menu._character_button.pressed.emit()
	await wait(0.5)
	expect(in_scene(Game.CHARACTER_SELECT) and not get_tree().paused, "CH6 one click in town opens the select screen")

	scene()._new.pressed.emit()
	await arrive(Cosmetics.CREATION_SCENE)
	expect(in_scene(Cosmetics.CREATION_SCENE) and scene().look.char_name == "" and scene()._begin.disabled, "CH3 New character starts with an empty name")
	expect(scene().find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Back"), "CH3 there is a Back button")
	scene().set_char_name("Sigrun")
	var created := &"wreck_captain" if "--captain-start" in OS.get_cmdline_user_args() else &"barrow_knight"
	if "--binder-start" in OS.get_cmdline_user_args():
		created = &"grief_binder"
	scene().set_class(created)
	await shot("create")
	scene().begin()
	await arrive(Game.RUNEWICK)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	expect(in_scene(Game.RUNEWICK) and p.class_id == created and Cosmetics.look.char_name == "Sigrun", "CH3 the new character arrives in Runewick")
	expect(Game.gold == 0 and Game.bag.used() == 0, "CH2 nothing came over from the first character")

	# CH9: the class stones.
	expect(_stones().size() == ClassData.IDS.size(), "CH9 Runewick has a stone for every class")
	p.global_position = Vector3(7, 0.2, -7)
	p.camera_yaw = 0.0
	await wait(0.5)
	await shot("class_stones")
	for stone in _stones():
		if stone.class_id == &"ogham_seer":
			stone.interact(p)
	await wait(1.0)
	p = get_tree().get_first_node_in_group(&"player") as Player
	expect(in_scene(Game.RUNEWICK) and p.class_id == &"ogham_seer", "CH9 a stone switches class and stays in Runewick")
	Game.gold = 55

	Game.go_to_dungeon(1)
	await wait(1.5)
	Settings.open_menu()
	Settings.menu._character_button.pressed.emit()
	expect(in_scene(Game.SALTGRAVE) and "lost" in Settings.menu._message.text, "CH6 in a dungeon the first click only warns")
	await shot("menu")
	Settings.menu._character_button.pressed.emit()
	await wait(0.5)
	expect(in_scene(Game.CHARACTER_SELECT) and Game.mark == 0, "CH6 the second click goes")
	expect(scene().characters.size() == 2 and scene().picked == 2, "CH1 both are listed and the last played is picked")
	expect(scene().characters[1]["class"] == &"ogham_seer", "CH9 the class change was saved")
	await shot("select")

	scene().pick(1)
	scene().play()
	await arrive(Game.RUNEWICK)
	expect(Game.gold == 777 and Game.player_class == &"stormcaller" and Cosmetics.look.char_name == "Gabe", "CH2 switching back brings the first character back whole")
	Game.go_to_character_select()
	await wait(0.5)
	scene().pick(2)
	scene().play()
	await arrive(Game.RUNEWICK)
	expect(Game.gold == 55 and Game.player_class == &"ogham_seer", "CH2 and the second one too")

	# CH7: delete the loaded character. A later save must not bring it back.
	Game.go_to_character_select()
	await wait(0.5)
	scene().delete()
	await shot("delete")
	expect(scene().characters.size() == 2 and "Sigrun" in scene()._message.text, "CH7 the first Delete only asks, by name")
	scene().pick(1)
	expect(not scene()._delete_confirming, "CH7 picking someone else cancels it")
	scene().pick(2)
	scene().delete()
	scene().delete()
	Game.save_progress()
	expect(Game.store.ids() == [1] and scene().picked == 1, "CH7 the second Delete removes them for good")

	# CH8: a full list.
	for i in Cosmetics.options.max_characters - 1:
		Game.store.write(Game.store.next_id(), Game.store.read(1))
	scene().refresh()
	expect(scene()._new.disabled and scene()._message.text != "", "CH8 a full list greys out New character and says why")
	await shot("full")
	clear_folder()
	print("characters autotest: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _stones() -> Array:
	return scene().get_children().filter(func(n: Node) -> bool: return n is ClassStone)
