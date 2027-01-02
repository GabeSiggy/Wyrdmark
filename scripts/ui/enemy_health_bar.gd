class_name EnemyHealthBar
extends MeshInstance3D
## The health bar that floats above an enemy, just under its name (health bars spec HB1 to HB3). It
## reads the enemy's health, so a friend's copy shows what the host says.

## Metres between the middle of the name and the top of the bar. A far bar grows down from there, so it
## never covers the name.
const BELOW_NAME := 0.17
const THICK := 0.13

static var _shader: Shader

var _host: EnemyBase
var _look := ShaderMaterial.new()
var _shown: float = -1.0


func _init(host: EnemyBase, name_height: float) -> void:
	_host = host
	visible = false
	var feel := load("res://data/tuning/feel_tuning.tres") as FeelTuning
	var quad := QuadMesh.new()
	quad.size = Vector2(clampf(host.body_radius * feel.enemy_bar_per_radius, feel.enemy_bar_width.x, feel.enemy_bar_width.y), THICK)
	quad.center_offset.y = -THICK * 0.5
	mesh = quad
	position.y = name_height - BELOW_NAME
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = feel.enemy_bar_range
	# The shader makes far bars bigger than their quad.
	extra_cull_margin = quad.size.x * 2.0
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float health = 1.0;
uniform vec2 size = vec2(1.2, 0.13);
uniform float full_size_until = 12.0;
void vertex() {
	float far = max(1.0, distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD) / full_size_until);
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(vec4(far, 0.0, 0.0, 0.0), vec4(0.0, far, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 edge = min(UV, 1.0 - UV) * size;
	float rim = step(min(edge.x, edge.y), 0.022);
	vec3 inside = UV.x <= health ? vec3(0.78, 0.09, 0.07) * mix(1.15, 0.75, UV.y) : vec3(0.05, 0.03, 0.03);
	ALBEDO = mix(inside, vec3(0.0), rim);
}"""
	_look.shader = _shader
	_look.set_shader_parameter(&"size", quad.size)
	_look.set_shader_parameter(&"full_size_until", feel.enemy_bar_full_size_until)
	material_override = _look


func _ready() -> void:
	if _host.is_heavy():
		add_to_group(&"heavy_anchors")


func _process(_delta: float) -> void:
	if _host.is_heavy():
		# Suppress only the world rendering. Keep visibility and the focus anchor
		# intact for encounters that move the plate, and fall back outside the HUD.
		var layer := 0 if get_tree().has_group(&"heavy_bars") else 1
		if layers != layer:
			layers = layer
			_host._name_label.layers = layer
	visible = _host.shows_health()
	var now := clampf(_host.health / maxf(_host.max_health, 1.0), 0.0, 1.0)
	if visible and now != _shown:
		_shown = now
		_look.set_shader_parameter(&"health", now)


## The share of health it shows now (tests).
func shown() -> float:
	return _shown
