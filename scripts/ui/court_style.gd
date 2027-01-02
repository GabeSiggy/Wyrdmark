class_name CourtStyle
extends RefCounted
## The look of the title, select and creation screens (title-screen spec T8): the game's own letters
## (tools/make_court_letters.py), old gold on night, lines that end in thorns. No boxes.

const LETTERS := preload("res://assets/ui/fonts/hollow_court.ttf")
const GOLD := Color(0.93, 0.78, 0.50)
const PALE := Color(0.90, 0.90, 0.88)
const DIM := Color(0.66, 0.70, 0.76)
const RED := Color(1.0, 0.50, 0.44)
const NIGHT := Color(0.012, 0.02, 0.035)


## Headings and names. Letters our font doesn't have (é, ł, д) come from Godot's own.
static func heading(text: String, size: int, color: Color = GOLD) -> Label:
	var l := plain(text, size, color)
	l.add_theme_font_override(&"font", letters())
	return l


static var _letters: FontVariation

static func letters() -> Font:
	if _letters == null:
		_letters = FontVariation.new()
		_letters.base_font = LETTERS
		_letters.fallbacks = [ThemeDB.fallback_font]
	return _letters


static func plain(text: String, size: int, color: Color = PALE) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 1)
	l.add_theme_constant_override(&"shadow_outline_size", 6)
	return l


## A soft dark side behind a column of controls: solid at the screen's edge, gone at the other.
static func shade(from: Vector2, to: Vector2, strength: float = 0.82) -> TextureRect:
	var g := Gradient.new()
	g.offsets = [0.0, 0.55, 1.0]
	g.colors = [Color(NIGHT, strength), Color(NIGHT, strength * 0.62), Color(NIGHT, 0.0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = from
	t.fill_to = to
	t.width = 64
	t.height = 64
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Fades a control in (or out) and lets it slide from `slide` pixels away.
static func appear(c: Control, on: bool, seconds: float = 0.5, delay: float = 0.0) -> void:
	var old: Variant = c.get_meta(&"fade") if c.has_meta(&"fade") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	if on:
		c.visible = true
	var tw := c.create_tween()
	c.set_meta(&"fade", tw)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_property(c, "modulate:a", 1.0 if on else 0.0, seconds).set_trans(Tween.TRANS_SINE)
	if not on:
		tw.tween_callback(c.hide)
