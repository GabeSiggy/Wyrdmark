class_name OverloadBall
extends Node3D
## The ball of lightning a Stormcaller turns into while an Overload is ready (models spec V32).
## Strands crawl over the ball, thick bolts run from the body to its edge, and others snap away at
## enemies, the ground and thin air. Look only: it hits nothing. Sizes here are look-only too.

const RADIUS := 1.25
## How far a bolt can reach out for an enemy, in metres.
const REACH := 6.0
## Bolts alive at any moment, before the ones that snap away.
const STRANDS := 34
const CORE := Color(0.88, 0.97, 1.0)
const GLOW := Color(0.16, 0.45, 1.0)
const SHELL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float strength = 0.0;
void vertex() {
	// The ball bulges and writhes: it is barely held together.
	float t = TIME * 6.0;
	VERTEX += NORMAL * 0.075 * (sin(VERTEX.x * 7.0 + t) + sin(VERTEX.y * 9.0 - t * 1.3) + sin(VERTEX.z * 8.0 + t * 0.8));
}
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.4);
	float wave = 0.75 + 0.25 * sin(UV.y * 24.0 + UV.x * 38.0 + TIME * 9.0) * sin(UV.x * 57.0 - TIME * 7.0);
	ALBEDO = mix(vec3(0.10, 0.32, 1.0), vec3(0.65, 0.9, 1.0), rim * rim);
	ALPHA = strength * (0.07 + 0.30 * rim * wave);
}
"""


## One bolt: a line of points that lives for a moment.
class Bolt:
	var points: PackedVector3Array = []
	var width: float = 0.02
	var age: float = 0.0
	var life: float = 0.1


## 0 = gone, 1 = the full ball.
var amount: float = 0.0
## Points on the body the thick bolts start from, set by the model every frame (in this node's space).
var roots: PackedVector3Array = []
var _bolts: Array[Bolt] = []
var _mesh := ImmediateMesh.new()
var _strands := MeshInstance3D.new()
var _shell := MeshInstance3D.new()
var _shell_mat := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _until_snap: float = 0.0
## 1 right after the ball lets go, then back to 0.
var _release: float = 0.0


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	_strands.mesh = _mesh
	_strands.material_override = m
	_strands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bolts leave the ball, so don't let the engine hide them when its middle is off screen.
	_strands.custom_aabb = AABB(Vector3.ONE * -REACH, Vector3.ONE * REACH * 2.0)
	add_child(_strands)
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 28
	sphere.rings = 14
	_shell.mesh = sphere
	var shader := Shader.new()
	shader.code = SHELL
	_shell_mat.shader = shader
	_shell.material_override = _shell_mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shell)
	_light.light_color = Color(0.45, 0.7, 1.0)
	_light.omni_range = 7.0
	add_child(_light)
	visible = false


## The Overload was spent: everything snaps outward at once.
func let_go() -> void:
	_release = 1.0
	for i in 16:
		_snap(randf_range(2.6, 4.2), randf_range(0.12, 0.3), 0.055)


func _process(delta: float) -> void:
	_release = move_toward(_release, 0.0, delta * 3.5)
	visible = amount > 0.01 or _release > 0.0 or not _bolts.is_empty()
	if not visible:
		return
	# Steady glow and light, only the strands jump about: a whole screen that blinks is hard on the eyes.
	var swell := smoothstep(0.0, 1.0, amount)
	_shell.scale = Vector3.ONE * maxf(0.05, swell + (1.0 - _release) * 0.9 * float(_release > 0.0))
	_shell_mat.set_shader_parameter(&"strength", maxf(swell, _release))
	_light.light_energy = 2.2 * maxf(swell, _release)
	for b in _bolts:
		b.age += delta
	_bolts = _bolts.filter(func(b: Bolt) -> bool: return b.age < b.life)
	if amount > 0.3:
		while _bolts.size() < STRANDS:
			if randf() < 0.35 and not roots.is_empty():
				_root_bolt()
			else:
				_crawl()
		_until_snap -= delta
		if _until_snap <= 0.0:
			_until_snap = randf_range(0.02, 0.09)
			_snap(randf_range(1.9, 3.8), randf_range(0.07, 0.17), randf_range(0.02, 0.042))
	_draw_bolts()


func _direction() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()


## A strand that crawls over the ball.
func _crawl() -> void:
	var b := Bolt.new()
	var axis := _direction()
	var at := axis.cross(_direction()).normalized()
	var arc := randf_range(0.9, 2.4)
	for i in 11:
		var out := at.rotated(axis, arc * i / 10.0)
		b.points.append((out + _direction() * 0.13).normalized() * RADIUS * amount * randf_range(0.86, 1.14))
	b.width = randf_range(0.009, 0.020)
	b.life = randf_range(0.06, 0.2)
	_bolts.append(b)


## A thick bolt from where a hand or leg was to the edge of the ball.
func _root_bolt() -> void:
	var from := roots[randi() % roots.size()]
	var out := (from.normalized() + _direction() * 0.55).normalized()
	_bolts.append(_jagged(from, out * RADIUS * amount, 7, 0.11, randf_range(0.020, 0.034), randf_range(0.07, 0.16)))


## A bolt that lashes out at the world, with a branch.
func _snap(reach: float, life: float, width: float) -> void:
	var out := _direction()
	var to := out * reach
	var prey := _prey()
	if prey != Vector3.INF and randf() < 0.6:
		to = prey
		out = to.normalized()
	elif to.y < _floor():
		# It strikes the ground and stops there.
		to *= _floor() / to.y
	var main := _jagged(out * RADIUS * 0.8, to, 11, 0.17, width, life)
	_bolts.append(main)
	var fork := main.points[randi_range(3, 6)]
	_bolts.append(_jagged(fork, fork + (out + _direction() * 0.9).normalized() * 0.7, 5, 0.09, width * 0.6, life * 0.8))


## The ground, seen from the middle of the ball.
func _floor() -> float:
	return -maxf(0.4, position.y)


## Somewhere on a random enemy in reach, or INF.
func _prey() -> Vector3:
	var near: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and e.is_visible_in_tree() and e.center().distance_to(global_position) < REACH:
			near.append(to_local(e.center() + _direction() * 0.4))
	return Vector3.INF if near.is_empty() else near[randi() % near.size()]


func _jagged(from: Vector3, to: Vector3, steps: int, wild: float, width: float, life: float) -> Bolt:
	var b := Bolt.new()
	b.width = width
	b.life = life
	for i in steps + 1:
		var k := float(i) / steps
		b.points.append(from.lerp(to, k) + _direction() * wild * sin(PI * k) * randf_range(0.4, 1.4))
	return b


## Every bolt is a flat ribbon that faces the camera: a wide blue one, and a thin white one on top.
func _draw_bolts() -> void:
	_mesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null or _bolts.is_empty():
		return
	var eye := to_local(cam.global_position)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in _bolts:
		var fade := 1.0 - b.age / b.life
		_ribbon(b, eye, b.width * 3.4, Color(GLOW, 0.36 * fade))
		_ribbon(b, eye, b.width, Color(CORE, 0.4 + 0.6 * fade))
	_mesh.surface_end()


func _ribbon(b: Bolt, eye: Vector3, width: float, color: Color) -> void:
	var last := b.points.size() - 1
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in last + 1:
		var p := b.points[i]
		var along := b.points[mini(i + 1, last)] - b.points[maxi(i - 1, 0)]
		var side := along.cross(eye - p).normalized() * width * sin(PI * (0.12 + 0.86 * i / last))
		left.append(p - side)
		right.append(p + side)
	_mesh.surface_set_color(color)
	for i in last:
		for v: Vector3 in [left[i], right[i], right[i + 1], left[i], right[i + 1], left[i + 1]]:
			_mesh.surface_add_vertex(v)
