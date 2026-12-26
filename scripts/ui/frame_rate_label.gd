class_name FrameRateLabel
extends CanvasLayer
## Frames per second in the bottom right corner, with the slowest moment of the last seconds, the
## picture size, the graphics card and how hard it works, so a player can report how the game runs (S29).

const REFRESH_SECONDS := 0.5
const WINDOW_SECONDS := 5.0

var _label: Label
var _wait: float = 0.0
## [seconds this frame took, when it ended], oldest first.
var _frames: Array[Vector2] = []
var _clock: float = 0.0


func _ready() -> void:
	layer = 120
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override(&"font_size", 16)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)


func _exit_tree() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


func _process(_delta: float) -> void:
	# Real time, so slow motion in the game doesn't change the number.
	var now := Time.get_ticks_usec() / 1000000.0
	if _clock > 0.0:
		_frames.append(Vector2(now - _clock, now))
	_clock = now
	while not _frames.is_empty() and now - _frames[0].y > WINDOW_SECONDS:
		_frames.pop_front()
	if now < _wait or _frames.is_empty():
		return
	_wait = now + REFRESH_SECONDS
	var size := get_viewport().get_visible_rect().size
	if get_window() != null:
		size = Vector2(get_window().size)
	_label.text = "%s\n%s\n%d x %d, %s, %s" % [summary(_frames), work(), int(size.x), int(size.y), Graphics.current().title, RenderingServer.get_video_adapter_name()]


## What one frame costs the graphics card and the processor, so we know which one to help.
func work() -> String:
	var view := get_viewport().get_viewport_rid()
	var card := RenderingServer.viewport_get_measured_render_time_gpu(view)
	var processor := RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	return "graphics card %.1f ms, processor %.1f ms" % [card, processor]


## "72 FPS, slowest 58": the average of these frames, and the longest one.
static func summary(frames: Array[Vector2]) -> String:
	var total := 0.0
	var longest := 0.0
	for f in frames:
		total += f.x
		longest = maxf(longest, f.x)
	if total <= 0.0:
		return ""
	return "%d FPS, slowest %d" % [roundi(frames.size() / total), roundi(1.0 / longest)]
