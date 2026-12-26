class_name ZoneMark
extends Node3D
## Draws an ability's zone on the ground: thin edge, clear middle, small signs that point inward
## (combat look spec CL1, CL3, CL6). Enemy warnings are Telegraph, which looks different on purpose.
## Only a picture: who is hit is decided by the ability.

enum Mode { LIVE, AIM, CRACKED }

const SHADER := preload("res://assets/fx/ground/zone_mark.gdshader")
const ART := "res://assets/fx/ground/%s.png"
const CRACK_COLOR := Color(0.42, 0.36, 0.29)

var zone: AbilityZone
var kind: StringName = &"weapon"
var color: Color = Color.WHITE
var mode: Mode = Mode.LIVE
## Looks for a painted picture of this ability (CL6).
var ability_id: StringName = &""
var strength: float = 1.0
## Fades out by itself after this many seconds. Below zero it stays until removed.
var time_left: float = -1.0
## How long that last fade takes.
var fade_seconds: float = 0.3

var _material := ShaderMaterial.new()


static func tuning() -> CombatLookTuning:
	return load("res://data/tuning/combat_look.tres") as CombatLookTuning


static func make(z: AbilityZone, magic: StringName, tint: Color, m: Mode, id: StringName = &"") -> ZoneMark:
	var mark := ZoneMark.new()
	mark.zone = z
	mark.kind = magic
	mark.color = tint
	mark.mode = m
	mark.ability_id = id
	mark.strength = tuning().aim_strength if m == Mode.AIM else tuning().live_strength
	return mark


## A mark that shows for a moment where an ability just went off. Friends see it too.
static func stamp(parent: Node, z: AbilityZone, magic: StringName, tint: Color, id: StringName, at: Vector3, forward: Vector3, seconds: float, m: Mode = Mode.LIVE) -> void:
	Net.mirror_fx(&"zone", ["", int(z.shape), z.reach, z.angle_degrees, z.width, magic, tint, id, at, forward, seconds, int(m)])
	_place(parent, z, magic, tint, id, at, forward, seconds, m)


static func _place(parent: Node, z: AbilityZone, magic: StringName, tint: Color, id: StringName, at: Vector3, forward: Vector3, seconds: float, m: Mode) -> ZoneMark:
	if parent == null or not parent.is_inside_tree():
		return null
	var mark := make(z, magic, tint, m, id)
	mark.time_left = seconds
	mark.fade_seconds = minf(seconds, 0.45)
	parent.add_child(mark)
	mark.global_position = at
	mark.face(forward)
	return mark


## Tells friends about a zone that stays where it is. `seconds` 0 takes it away again.
static func tell_friends(owner_node: Node, z: AbilityZone, magic: StringName, tint: Color, id: StringName, at: Vector3, seconds: float) -> void:
	Net.mirror_fx(&"zone", ["Zone_%d" % owner_node.get_instance_id(), int(z.shape), z.reach, z.angle_degrees, z.width, magic, tint, id, at, Vector3.FORWARD, seconds, int(Mode.LIVE)])


## A friend's zone, on this machine. `a` is what stamp() or tell_friends() sent.
static func from_friend(scene: Node, peer: int, a: Array) -> void:
	var node_name := "%s_%d" % [a[0], peer] if a[0] != "" else ""
	if node_name != "":
		var old := scene.get_node_or_null(node_name)
		if old != null:
			old.name = "Old"
			old.queue_free()
	if float(a[10]) <= 0.0:
		return
	var z := AbilityZone.new()
	z.shape = a[1]
	z.reach = a[2]
	z.angle_degrees = a[3]
	z.width = a[4]
	var mark := _place(scene, z, a[5], a[6], a[7], a[8], a[9], a[10], a[11])
	if mark == null:
		return
	if node_name != "":
		mark.name = node_name
	if mark.mode != Mode.CRACKED:
		mark.set_strength(tuning().friend_strength)


func _ready() -> void:
	var t := tuning()
	var half := zone.reach
	if zone.shape == AbilityZone.Shape.LINE or zone.shape == AbilityZone.Shape.WALL:
		half = maxf(half, zone.width * 0.5)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (half * 2.0 + 0.4)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Under the red warnings (they use 2 and up) and over the water.
	_material.render_priority = 1
	_material.shader = SHADER
	_material.set_shader_parameter(&"shape", int(zone.shape))
	_material.set_shader_parameter(&"mode", {Mode.LIVE: 0, Mode.AIM: 1, Mode.CRACKED: 2}[mode])
	_material.set_shader_parameter(&"reach", zone.reach)
	_material.set_shader_parameter(&"half_angle", deg_to_rad(zone.angle_degrees) * 0.5)
	_material.set_shader_parameter(&"half_width", zone.width * 0.5)
	_material.set_shader_parameter(&"edge_width", t.edge_width)
	_material.set_shader_parameter(&"sign_size", t.sign_size)
	_material.set_shader_parameter(&"sign_spacing", t.sign_spacing)
	_material.set_shader_parameter(&"tint", color)
	_material.set_shader_parameter(&"seed", randf() * 50.0)
	_material.set_shader_parameter(&"sign_tex", load("res://assets/fx/ground/sign_%s.png" % kind))
	var painted := ART % ability_id
	if ability_id != &"" and zone.shape == AbilityZone.Shape.CIRCLE and ResourceLoader.exists(painted):
		_material.set_shader_parameter(&"art_tex", load(painted))
		_material.set_shader_parameter(&"has_art", true)
	_apply_strength(strength)
	mi.material_override = _material
	mi.position.y = 0.09
	add_child(mi)


func face(forward: Vector3) -> void:
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() > 0.01:
		global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)


func set_strength(s: float) -> void:
	strength = s
	_apply_strength(s)


func _apply_strength(s: float) -> void:
	_material.set_shader_parameter(&"strength", s)


## A line gets shorter while you aim it at a wall.
func set_reach(metres: float) -> void:
	_material.set_shader_parameter(&"reach", metres)


func _process(delta: float) -> void:
	if time_left < 0.0:
		return
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
	elif time_left < fade_seconds:
		_apply_strength(strength * time_left / fade_seconds)
