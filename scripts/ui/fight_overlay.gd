class_name FightOverlay
extends CanvasLayer
## What a song does to your own eyes (salt-court NB30, NB32): the edges of the screen darken as you get
## sleepy, and turn pale while a shriek gets into your head. It never shows a number.

var _look: ShaderMaterial
var _sleepy: float = 0.0
var _pale: float = 0.0


func _ready() -> void:
	layer = 0
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float sleepy = 0.0;
uniform float pale = 0.0;
void fragment() {
	float d = length((UV - 0.5) * vec2(1.25, 1.0));
	float dark = smoothstep(mix(0.95, 0.12, sleepy), mix(1.2, 0.62, sleepy), d) * sleepy;
	float light = smoothstep(mix(0.9, 0.3, pale), 0.95, d) * pale * 0.75;
	COLOR = vec4(mix(vec3(0.0, 0.01, 0.05), vec3(0.9, 0.97, 1.0), light / max(light + dark, 0.001)), max(dark, light));
}"""
	_look = ShaderMaterial.new()
	_look.shader = sh
	r.material = _look
	add_child(r)


func _process(delta: float) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	var sleepy := 0.0
	var pale := 0.0
	if me != null and not me.is_dead:
		sleepy = clampf(me.auras.value(&"sleepy") / 0.4, 0.0, 1.0)
		pale = clampf(me.auras.value(&"shriek"), 0.0, 1.0)
	_sleepy = move_toward(_sleepy, sleepy, delta * 0.8)
	_pale = move_toward(_pale, pale, delta * 1.5)
	visible = _sleepy > 0.01 or _pale > 0.01
	_look.set_shader_parameter("sleepy", _sleepy)
	_look.set_shader_parameter("pale", _pale)
