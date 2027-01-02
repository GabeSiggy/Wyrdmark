class_name HeroCard
extends Button
## One line of the character list: the vow mark of the class, the name, and class and gear score.
## The picked one burns in the colour of its class.

var _mood: StageMood
var _name: String
var _about: String
var _warm: float = 0.0


func setup(character: Dictionary) -> HeroCard:
	_mood = StageMood.of(character["class"])
	_name = character["look"].char_name
	_about = "%s  •  gear score %.1f" % [Game.class_title(character["class"]), character["gear_score"]]
	toggle_mode = true
	custom_minimum_size = Vector2(440, 88)
	tooltip_text = ""
	accessibility_name = "%s, %s" % [_name, _about]
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return self


func _process(delta: float) -> void:
	var want := 1.0 if button_pressed else (0.45 if is_hovered() or has_focus() else 0.0)
	if not is_equal_approx(want, _warm):
		_warm = move_toward(_warm, want, delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var c := _mood.accent
	var h := size.y
	# Light that runs in from the left and dies out.
	var wash := Color(c.darkened(0.45), 0.10 + 0.42 * _warm)
	draw_polygon(PackedVector2Array([Vector2(0, 3), Vector2(size.x, 3), Vector2(size.x, h - 3), Vector2(0, h - 3)]), [wash, Color(wash, 0), Color(wash, 0), wash])
	draw_rect(Rect2(0, 3, 2.0 + 2.0 * _warm, h - 6), Color(c, 0.35 + 0.65 * _warm))
	CourtButton.thorn_line(self, Vector2(0, h - 3), Vector2(size.x * (0.5 + 0.45 * _warm), h - 3), Color(c, 0.18 + 0.6 * _warm), 1.5)
	draw_mark(self, _mood.mark, Vector2(46, h * 0.5), 28.0, c.lerp(Color.WHITE, 0.25 * _warm), 0.55 + 0.45 * _warm)
	var tone := CourtStyle.PALE.lerp(Color(1, 0.95, 0.82), _warm)
	_words(CourtStyle.letters(), Vector2(94, h * 0.5 + 4), _name, 35, tone)
	_words(ThemeDB.fallback_font, Vector2(95, h * 0.5 + 28), _about, 16, CourtStyle.DIM.lerp(c.lightened(0.4), _warm * 0.7))


func _words(font: Font, at: Vector2, text: String, px: int, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x, px, 6, Color(0, 0, 0, 0.6))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x, px, color)


## A vow mark inside a ring that doesn't close, `r` pixels round `at`.
static func draw_mark(on: CanvasItem, mark: int, at: Vector2, r: float, color: Color, strength: float = 1.0) -> void:
	on.draw_circle(at, r, Color(CourtStyle.NIGHT, 0.55 * strength))
	for k in 3:
		on.draw_arc(at, r, -PI * 0.5 + 0.35, PI * 1.5 - 0.35, 40, Color(color, 0.06 * strength), 9.0 - k * 2.5, true)
	on.draw_arc(at, r, -PI * 0.5 + 0.35, PI * 1.5 - 0.35, 40, Color(color, strength), maxf(1.2, r * 0.05), true)
	for stroke: Array in VowMarks.all[mark % VowMarks.all.size()]:
		var tall := r * 1.36
		var a := at + Vector2(stroke[0], 0.47 - stroke[1]) * tall
		var b := at + Vector2(stroke[2], 0.47 - stroke[3]) * tall
		on.draw_line(a, b, Color(color, strength * 0.25), r * 0.22, true)
		on.draw_line(a, b, Color(color.lerp(Color.WHITE, 0.35), strength), maxf(1.5, r * 0.085), true)
