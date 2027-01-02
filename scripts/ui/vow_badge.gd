class_name VowBadge
extends Button
## A class as its vow mark in a ring, for picking one on the creation screen.

var _mood: StageMood
var _warm: float = 0.0


func setup(player_class: StringName) -> VowBadge:
	_mood = StageMood.of(player_class)
	toggle_mode = true
	custom_minimum_size = Vector2(76, 82)
	tooltip_text = Game.class_title(player_class)
	accessibility_name = tooltip_text
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return self


func _process(delta: float) -> void:
	var want := 1.0 if button_pressed else (0.5 if not disabled and (is_hovered() or has_focus()) else 0.0)
	if not is_equal_approx(want, _warm):
		_warm = move_toward(_warm, want, delta * 5.0)
		queue_redraw()


func _draw() -> void:
	HeroCard.draw_mark(self, _mood.mark, size * 0.5, 27.0 + 5.0 * _warm, _mood.accent.lerp(Color.WHITE, 0.2 * _warm), 0.42 + 0.58 * _warm)
