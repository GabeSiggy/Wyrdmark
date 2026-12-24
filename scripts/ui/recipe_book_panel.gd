class_name RecipeBookPanel
extends GameWindow
## The recipe book (J): only the rune fusions this account has found (gearing R10, B16, B17).
## Nothing undiscovered is named; a counter shows how much is left to hunt.

var fusion := RuneFusion.new()
var _text: RichTextLabel


func setup() -> void:
	GameWindow.centre(self, Vector2(620, 520))
	var root := VBoxContainer.new()
	add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var t := GameWindow.label("Recipe book: rune fusions", 20, Color(1.0, 0.85, 0.45))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(GameWindow.button("Close (%s)" % Settings.key_for(&"toggle_recipe_book"), close, 90))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(580, 440)
	root.add_child(scroll)
	_text = GameWindow.rich(560)
	scroll.add_child(_text)


func _on_open() -> void:
	_text.text = RecipeBook.page_text(fusion, Game.recipe_book, Game.player_class)




func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event.is_action_pressed(&"toggle_recipe_book"):
		toggle()
		get_viewport().set_input_as_handled()
