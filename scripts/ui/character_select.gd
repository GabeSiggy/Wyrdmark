extends Node3D
## The first screen of the game: pick a character, make a new one or delete one
## (specs/character-select CH1 to CH8). Left: the list. Right: the picked character in 3D.

const GOLD := Color(1, 0.88, 0.55)
const RED := Color(1, 0.5, 0.45)

var characters: Array[Dictionary] = []
## The picked character's number, or 0 while the list is empty.
var picked: int = 0

var _stage: CharacterStage
var _list: VBoxContainer
var _cards: Dictionary = {}
var _message: Label
var _play: Button
var _new: Button
var _delete: Button
## True after the first press of Delete, until anything else is pressed (CH7).
var _delete_confirming: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# `-- --host` and `-- --join=` start in the world with the character played last.
	if Net.take_party_start() and Game.character_id > 0:
		Game.go_to_hub()
		return
	_stage = CharacterStage.new()
	add_child(_stage)
	_build_ui()
	refresh()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(420, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.1, 0.85)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Choose your character"
	title.add_theme_font_size_override(&"font_size", 24)
	title.add_theme_color_override(&"font_color", GOLD)
	box.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 480
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_list)
	_play = _button(box, "Play", play)
	_play.custom_minimum_size.y = 48
	_play.add_theme_font_size_override(&"font_size", 22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	box.add_child(row)
	_new = _button(row, "New character", Cosmetics.open_creation)
	_delete = _button(row, "Delete", delete)
	_button(row, "Quit game", func() -> void: get_tree().quit())
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size.y = 44
	_message.add_theme_font_size_override(&"font_size", 14)
	box.add_child(_message)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## Reads the saved characters again and picks the one played last (CH1).
func refresh() -> void:
	characters = Game.character_list()
	if characters.is_empty() and Game.store != null:
		# CH4: nobody to pick, so make the first one.
		Cosmetics.open_creation.call_deferred()
		return
	for card: Button in _cards.values():
		card.queue_free()
	_cards.clear()
	for c in characters:
		var id: int = c["id"]
		var card := _button(_list, "%s\n%s,  gear score %.1f" % [c["look"].char_name, Game.class_title(c["class"]), c["gear_score"]], pick.bind(id))
		card.toggle_mode = true
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_font_size_override(&"font_size", 18)
		card.gui_input.connect(_on_card_input.bind(id))
		_cards[id] = card
	var full := characters.size() >= Cosmetics.options.max_characters
	_new.disabled = full
	_new.tooltip_text = "You can have up to %d characters." % Cosmetics.options.max_characters if full else ""
	if characters.is_empty():
		return
	pick(Game.store.last_played())
	_play.grab_focus()


func pick(id: int) -> void:
	var c := _character(id)
	if c.is_empty():
		# Its file couldn't be read, so it isn't in the list.
		c = characters[0]
	picked = c["id"]
	for other: int in _cards:
		_cards[other].set_pressed_no_signal(other == picked)
	_stop_delete()
	_show_hint()
	_stage.show_character(c["class"], c["look"])


func play() -> void:
	if picked > 0:
		Game.play_character(picked)


## CH7: the first press only asks.
func delete() -> void:
	if picked <= 0:
		return
	if not _delete_confirming:
		_delete_confirming = true
		_delete.text = "Click again to delete"
		_message.text = "Delete %s? Their gear, gold and progress go too. Unlocked looks and bargain discoveries stay." % _character(picked)["look"].char_name
		_message.add_theme_color_override(&"font_color", RED)
		return
	_stop_delete()
	Game.delete_character(picked)
	refresh()


func _stop_delete() -> void:
	_delete_confirming = false
	_delete.text = "Delete"


func _show_hint() -> void:
	_message.text = _new.tooltip_text if _new.disabled else "Double-click a character to play. Drag or hold Q / E to turn them."
	_message.add_theme_color_override(&"font_color", Color(0.65, 0.7, 0.75))


func _character(id: int) -> Dictionary:
	for c in characters:
		if c["id"] == id:
			return c
	return {}


func _on_card_input(event: InputEvent, id: int) -> void:
	if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
		pick(id)
		play()
