class_name VowCircle
extends Node3D
## The ring of vow marks on the ground around the trial Knight (balance-knight spec BK12). Ten marks
## light up on the left for Grave and ten on the right for Blood, starting nearest the camera.
## Only a picture, and only on your own screen.

const SHADER := preload("res://assets/fx/ground/vow_circle.gdshader")
const RADIUS := 1.25
const MARK_HEIGHT := 0.34
## Darker than the sword's colours, which wash out on sunlit ground.
const GRAVE := Color(0.08, 0.42, 0.17)
const BLOOD := Color(0.5, 0.015, 0.02)
const PER_SIDE := 10
const GAP := 0.12

var combat: BalanceKnightCombat
var _material := ShaderMaterial.new()
var _shown := Vector2.ZERO
var _strength: float = 0.0
var _ground: float = 0.0


func _ready() -> void:
	top_level = true
	_material.shader = SHADER
	# Under the red warnings, like every mark of your own.
	_material.render_priority = 1
	_material.set_shader_parameter(&"grave_color", GRAVE)
	_material.set_shader_parameter(&"blood_color", BLOOD)
	var mi := MeshInstance3D.new()
	mi.mesh = _build()
	mi.material_override = _material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_ground = combat.player.global_position.y


func _process(delta: float) -> void:
	var p := combat.player
	if p.is_on_floor():
		_ground = p.global_position.y
	global_position = Vector3(p.global_position.x, _ground + 0.08, p.global_position.z)
	# Grave stays on the left of your screen, whichever way you look.
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var ahead := -cam.global_basis.z
		rotation.y = atan2(-ahead.x, -ahead.z)
	var steps := combat.shown_steps()
	_shown = _shown.lerp(steps / float(combat.bt.reach), 1.0 - exp(-7.0 * delta))
	var on := not p.is_dead and (p.in_combat() or steps != Vector2.ZERO)
	_strength = move_toward(_strength, 1.0 if on else 0.0, delta * 2.5)
	visible = _strength > 0.0
	_material.set_shader_parameter(&"steps", _shown)
	_material.set_shader_parameter(&"strength", _strength)


## `t` runs from 0 (nearest the camera) to 1 (far side). `out` is metres past the ring.
static func _spot(side: float, t: float, out: float) -> Vector3:
	var a := lerpf(GAP, PI - GAP, t)
	return Vector3(side * sin(a), 0.0, cos(a)) * (RADIUS + out)


static func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var blood := 0.0 if side < 0.0 else 1.0
		for i in 40:
			_line(st, _spot(side, i / 40.0, 0.0), _spot(side, (i + 1) / 40.0, 0.0), 0.022, Color(i / 40.0, blood, 0), false)
		for i in PER_SIDE:
			var t := (i + 0.5) / PER_SIDE
			var foot := _spot(side, t, 0.05)
			var up := foot.normalized()
			var right := up.cross(Vector3.UP)
			for s: Array in VowMarks.all[(i * 5 + int(blood) * 3) % VowMarks.all.size()]:
				_line(st, foot + (right * s[0] + up * maxf(s[1], 0.0)) * MARK_HEIGHT, foot + (right * s[2] + up * maxf(s[3], 0.0)) * MARK_HEIGHT, 0.02, Color(t, blood, 0))
	return st.commit()


## A flat line on the ground. UV.x goes from -1 to 1 across it.
static func _line(st: SurfaceTool, a: Vector3, b: Vector3, half: float, color: Color, caps: bool = true) -> void:
	if a.distance_to(b) < 0.001:
		return
	var along := (b - a).normalized()
	var n := along.cross(Vector3.UP) * half
	if caps:
		a -= along * half * 0.6
		b += along * half * 0.6
	for v: Array in [[a - n, -1.0], [a + n, 1.0], [b + n, 1.0], [a - n, -1.0], [b + n, 1.0], [b - n, -1.0]]:
		st.set_color(color)
		st.set_uv(Vector2(v[1], 0))
		st.add_vertex(v[0])
