class_name CharacterSelect
extends Node3D
## The first screen of the game. It opens on the title, far out on the lake (title-screen spec), and
## flies to your characters: pick one, make a new one or delete one (character-select CH1 to CH8).
## Left: the list. Right: the picked character, with the others waiting behind.

## The title shows once each time the game starts. Tests skip it unless they ask for it.
static var title_wanted: bool = not SaveFile.is_test_run()

## The light that fills the screen when you step through the door.
const DOORLIGHT := Color(1.0, 0.86, 0.66)

var characters: Array[Dictionary] = []
## The picked character's number, or 0 while the list is empty.
var picked: int = 0

var _stage: CharacterStage
var _title: TitleOverlay
var _ui: Control
var _side: Control
var _plate: Control
var _list: VBoxContainer
var _cards: Dictionary = {}
var _message: Label
var _play: CourtButton
var _new: CourtButton
var _delete: CourtButton
var _name: Label
var _about: Label
var _price: Label
## True after the first press of Delete, until anything else is pressed (CH7).
var _delete_confirming: bool = false
var _leaving: bool = false


func _ready() -> void:
	MousePointer.show(get_viewport())
	# `-- --host` and `-- --join=` start in the world with the character played last.
	if Net.take_party_start() and Game.character_id > 0:
		Game.go_to_hub()
		return
	if not title_wanted and Game.store != null and Game.character_list().is_empty():
		# CH4: nobody to pick, so make the first one.
		Cosmetics.open_creation.call_deferred()
		return
	_stage = CharacterStage.new()
	add_child(_stage)
	_stage.arrived.connect(_on_arrived)
	_stage.companion_clicked.connect(pick)
	_build_ui()
	refresh()
	TitleMusic.begin(get_tree())
	if title_wanted:
		title_wanted = false
		_show_title(true)
	else:
		_on_arrived()


# ------------------------------------------------------------ the title

func _show_title(slowly: bool) -> void:
	_stage.wait_far()
	_ui.visible = false
	_title.show_title(slowly)
	_stage.lake.guests.watch(true)


func _begin_flight() -> void:
	TitleMusic.cue(get_tree(), "title_flight")
	_stage.lake.guests.watch(false)
	_stage.fly_in()


## The camera stands in front of the heroes.
func _on_arrived() -> void:
	if _stage.travel < 1.0:
		_show_title(false)
		return
	if characters.is_empty():
		# CH4: from the title straight on to making the first character.
		if Game.store != null:
			Curtain.cover(get_tree(), CourtStyle.NIGHT, 0.35, Cosmetics.open_creation, 0.6)
		return
	_ui.visible = true
	_side.modulate.a = 0.0
	_plate.modulate.a = 0.0
	CourtStyle.appear(_side, true, 0.6)
	CourtStyle.appear(_plate, true, 0.6, 0.15)
	_stage.step_forward()
	_play.grab_focus.call_deferred()


## Back out over the lake.
func back_to_title() -> void:
	if _leaving or _stage.flying:
		return
	_stop_delete()
	_ui.visible = false
	_stage.fly_out()


# ------------------------------------------------------------ the screen

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = TitleOverlay.new()
	_title.visible = false
	_title.begun.connect(_begin_flight)
	layer.add_child(_title)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	# The plate first: its shade runs the full width and would dim the buttons on the left.
	_build_plate()
	_build_side()


func _build_side() -> void:
	_side = Control.new()
	_side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_side.offset_right = 700
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_side)
	var dark := CourtStyle.shade(Vector2(0, 0), Vector2(1, 0))
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_side.add_child(dark)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 44
	box.offset_top = 40
	box.offset_right = -130
	box.offset_bottom = -30
	box.add_theme_constant_override(&"separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(box)
	box.add_child(CourtStyle.heading("Choose your character", 47))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_list)
	_message = CourtStyle.plain("", 17, CourtStyle.DIM)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size.y = 62
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	box.add_child(_message)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	box.add_child(row)
	_new = CourtButton.make("New character", 28, _make_new)
	row.add_child(_new)
	_delete = CourtButton.make("Delete", 28, delete)
	_delete.accent = CourtStyle.RED
	row.add_child(_delete)
	var last := HBoxContainer.new()
	last.add_theme_constant_override(&"separation", 6)
	box.add_child(last)
	last.add_child(CourtButton.make("Title", 23, back_to_title))
	last.add_child(CourtButton.make("Settings", 23, Settings.open_menu))
	last.add_child(CourtButton.make("Quit game", 23, Net.quit_game))


## Name, class and the way in, under the hero's feet.
func _build_plate() -> void:
	_plate = Control.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.anchor_left = 0.40
	_plate.anchor_right = 0.87
	_plate.anchor_top = 0.66
	_plate.anchor_bottom = 1.0
	_ui.add_child(_plate)
	var dark := CourtStyle.shade(Vector2(0, 1), Vector2(0, 0), 0.9)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.offset_left = -2000
	dark.offset_right = 2000
	_plate.add_child(dark)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_bottom = -26
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(box)
	_name = CourtStyle.heading("", 86)
	_about = CourtStyle.plain("", 20, CourtStyle.PALE)
	_price = CourtStyle.heading("", 30, CourtStyle.DIM)
	for l: Label in [_name, _about, _price]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	box.add_child(gap)
	_play = CourtButton.make("Enter Hawmoor", 36, play, true)
	_play.custom_minimum_size.x = 470
	_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_play)


## Reads the saved characters again and picks the one played last (CH1).
func refresh() -> void:
	characters = Game.character_list()
	for card: HeroCard in _cards.values():
		card.queue_free()
	_cards.clear()
	for c in characters:
		var id: int = c["id"]
		var card := HeroCard.new().setup(c)
		card.pressed.connect(pick.bind(id))
		card.gui_input.connect(_on_card_input.bind(id))
		_list.add_child(card)
		_cards[id] = card
	var full := characters.size() >= Cosmetics.options.max_characters
	_new.disabled = full
	_new.tooltip_text = "You can have up to %d characters." % Cosmetics.options.max_characters if full else ""
	if characters.is_empty():
		picked = 0
		return
	pick(Game.store.last_played())
	_stage.gather(characters, picked)


func pick(id: int) -> void:
	if _leaving:
		return
	var c := _character(id)
	if c.is_empty():
		# Its file couldn't be read, so it isn't in the list.
		c = characters[0]
	var another: bool = picked != 0 and picked != c["id"]
	picked = c["id"]
	for other: int in _cards:
		_cards[other].set_pressed_no_signal(other == picked)
	_stop_delete()
	_show_hint()
	var mood := StageMood.of(c["class"])
	_play.accent = mood.accent
	_name.text = c["look"].char_name
	_about.text = "%s  •  %s  •  gear score %.1f" % [Game.class_title(c["class"]), ClassData.ROLE_TITLES[ClassData.of(c["class"]).role], c["gear_score"]]
	_price.text = mood.price
	_price.add_theme_color_override(&"font_color", mood.accent.lerp(CourtStyle.PALE, 0.35))
	_stage.pick(c)
	if another:
		TitleMusic.cue(get_tree(), "title_choose", -14.0)


## CH2.
func play() -> void:
	if picked <= 0 or _leaving or _stage.flying:
		return
	_leaving = true
	_stop_delete()
	CourtStyle.appear(_side, false, 0.35)
	CourtStyle.appear(_plate, false, 0.35)
	CharacterSelect.walk_in(_stage, Game.play_character.bind(picked))


## T7: the hero answers, the tree wakes, and the camera goes through the gate into the light. `then`
## loads the world while the light covers the screen. The creation screen uses it too.
static func walk_in(stage: CharacterStage, then: Callable) -> void:
	var tree := stage.get_tree()
	TitleMusic.end()
	TitleMusic.cue(tree, "title_enter")
	stage.enter_world()
	await tree.create_timer(CharacterStage.ENTER_SECONDS * 0.55).timeout
	Curtain.cover(tree, DOORLIGHT, CharacterStage.ENTER_SECONDS * 0.45, then, 1.4)


func _make_new() -> void:
	if not _leaving:
		_leaving = true
		Curtain.cover(get_tree(), CourtStyle.NIGHT, 0.3, Cosmetics.open_creation, 0.5)


## CH7: the first press only asks.
func delete() -> void:
	if picked <= 0 or _leaving:
		return
	if not _delete_confirming:
		_delete_confirming = true
		_delete.text = "Click again to delete"
		_message.text = "Delete %s? Their gear, gold and progress go too. Unlocked looks and bargain discoveries stay." % _character(picked)["look"].char_name
		_message.add_theme_color_override(&"font_color", CourtStyle.RED)
		return
	_stop_delete()
	Game.delete_character(picked)
	_stage.remove(picked)
	refresh()
	if characters.is_empty():
		_make_new()


func _stop_delete() -> void:
	_delete_confirming = false
	_delete.text = "Delete"


func _show_hint() -> void:
	_message.text = _new.tooltip_text if _new.disabled else "Click anyone to call them forward. Drag or hold Q / E to turn them."
	_message.add_theme_color_override(&"font_color", CourtStyle.DIM)


func _character(id: int) -> Dictionary:
	for c in characters:
		if c["id"] == id:
			return c
	return {}


func _on_card_input(event: InputEvent, id: int) -> void:
	if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
		pick(id)
		play()


func _unhandled_input(event: InputEvent) -> void:
	if _stage == null or _leaving:
		return
	if _stage.flying and _stage.travel > 0.02:
		# Any key cuts the flight short.
		if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
			get_viewport().set_input_as_handled()
			_stage.skip_flight()
	elif event.is_action_pressed(&"ui_cancel") and event is InputEventKey and (_ui.visible or _title.awake) and not Settings.is_menu_open():
		get_viewport().set_input_as_handled()
		Settings.open_menu()
	elif _ui.visible and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		back_to_title()
