class_name ZoneLook
extends Node3D
## What a spender that follows someone looks like (spenders spec SP41): the storm around a
## Stormcaller, the cloud over an enemy, the bones around a Knight, the grove around a Seer.
## Only a picture. GroundZone does the work; friends' screens get a ZoneLook on its own.

const CLOUD_COLOR := Color(0.24, 0.27, 0.42)
## Every second puff glows, so a storm still shows in a dark barrow.
const GLOW_COLOR := Color(0.6, 0.68, 0.98)
const LEAF_COLOR := Color(0.1, 0.3, 0.1)

var look: StringName
var radius: float = 6.0
var color: Color = Color.WHITE
## Set on friends' screens only: who to stay with and for how long. GroundZone moves its own.
var follow: Node3D = null
var time_left: float = -1.0

var _spinner := Node3D.new()
var _spin_speed: float = 0.0
var _crackle: float = 0.0
var _storm_light: OmniLight3D = null


static func build(look_id: StringName, radius_m: float, tint: Color) -> ZoneLook:
	var z := ZoneLook.new()
	z.look = look_id
	z.radius = radius_m
	z.color = tint
	return z


func _ready() -> void:
	add_child(_spinner)
	match look:
		&"mantle":
			_spin_speed = 2.6
			for i in 16:
				var angle := TAU * i / 16.0
				var far := 1.25 + 0.35 * (i % 3)
				_puff(Vector3(cos(angle) * far, 0.35 + 0.45 * (i % 4), sin(angle) * far), 1.1 + 0.2 * (i % 3), 0.62, i % 2 == 0)
			_falling(Fx.WATER_COLOR, 1.9, 2.2, 24)
			_lit(1.6)
			_edge(&"lightning")
		&"rain":
			_falling(Fx.WATER_COLOR, radius * 0.68, 6.0, 90)
		&"cloud":
			_spin_speed = 0.5
			for i in 22:
				var angle := i * 2.4
				var far := 0.42 * sqrt(float(i))
				_puff(Vector3(cos(angle) * far, 5.0 + 0.5 * cos(far) + 0.15 * (i % 3), sin(angle) * far), 2.6 - 0.45 * far, 0.8, i % 2 == 0)
			_falling(Fx.WATER_COLOR, 2.0, 4.6, 40)
			_lit(4.2)
			_edge(&"water")
		&"whirl":
			_spin_speed = 11.0
			for i in 6:
				var angle := TAU * i / 6.0
				var out := Vector3(cos(angle), 0, sin(angle))
				var far := radius * (0.45 if i % 2 == 0 else 0.8)
				_bone(out * far + Vector3(0, 0.8 + 0.3 * (i % 3), 0), angle)
			var dust := Fx.particles(Fx.STONE_COLOR, 30, 0.6, true, 0.16)
			dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			dust.emission_ring_axis = Vector3.UP
			dust.emission_ring_radius = radius * 0.85
			dust.emission_ring_inner_radius = radius * 0.4
			dust.emission_ring_height = 0.4
			dust.gravity = Vector3(0, 3, 0)
			dust.position.y = 0.3
			add_child(dust)
			_edge(&"grave")
		&"grove":
			for i in 12:
				var angle := TAU * i / 12.0
				_sapling(Vector3(cos(angle), 0, sin(angle)) * radius * 0.88, 0.65 + 0.2 * (i % 3), i * 0.03)
			var leaves := Fx.particles(LEAF_COLOR.lightened(0.3), 36, 1.6, true, 0.17)
			leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			leaves.emission_ring_axis = Vector3.UP
			leaves.emission_ring_radius = radius * 0.9
			leaves.emission_ring_inner_radius = 1.0
			leaves.emission_ring_height = 0.2
			leaves.gravity = Vector3(0, 1.6, 0)
			leaves.orbit_velocity_min = 0.05
			leaves.position.y = 0.2
			add_child(leaves)
			_edge(&"nature")


func _process(delta: float) -> void:
	_spinner.rotate_y(_spin_speed * delta)
	if look == &"mantle" or look == &"cloud":
		_crackle -= delta
		if _crackle <= 0.0:
			_crackle = randf_range(0.18, 0.5)
			_spark()
		_storm_light.light_energy = move_toward(_storm_light.light_energy, 0.9, delta * 12.0)
	if time_left < 0.0:
		return
	time_left -= delta
	if time_left <= 0.0 or not is_instance_valid(follow) or follow.get(&"is_dead") == true:
		queue_free()
		return
	global_position = follow.global_position


## A tiny arc between two points of the storm. Not mirrored: every screen makes its own.
func _spark() -> void:
	var height := 1.1 if look == &"mantle" else 4.9
	var from := randf() * TAU
	var to := from + randf_range(0.6, 1.8)
	var wide := 1.6 if look == &"mantle" else 2.0
	var a := Vector3(cos(from) * wide, height + randf_range(-0.4, 0.4), sin(from) * wide)
	var b := Vector3(cos(to) * wide, height + randf_range(-0.4, 0.4), sin(to) * wide)
	var line := Node3D.new()
	add_child(line)
	var mat := Fx._material(Fx.LIGHTNING_COLOR)
	var middle := (a + b) * 0.5 + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
	Fx._segment(line, global_position + a, global_position + middle, 0.05, mat)
	Fx._segment(line, global_position + middle, global_position + b, 0.05, mat)
	Fx._fade_and_free(line, mat, 0.15)
	_storm_light.light_energy = 2.6


## One small light without shadows. It jumps with every arc.
func _lit(height: float) -> void:
	_storm_light = OmniLight3D.new()
	_storm_light.light_color = GLOW_COLOR
	_storm_light.light_energy = 0.9
	_storm_light.omni_range = 6.0
	_storm_light.position.y = height
	add_child(_storm_light)


func _puff(at: Vector3, size: float, alpha: float, glows: bool) -> void:
	if glows:
		Fx.puff(_spinner, at, size * 0.8, Color(GLOW_COLOR, alpha))
		return
	Fx.puff(_spinner, at, size, Color(CLOUD_COLOR.lightened(randf_range(0.0, 0.16)), alpha))


## Rain under a storm.
func _falling(tint: Color, wide: float, from_height: float, amount: int) -> void:
	var rain := Fx.particles(tint, amount, from_height / 9.0, false, 0.16)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(wide, 0.1, wide)
	rain.direction = Vector3.DOWN
	rain.spread = 2.0
	rain.initial_velocity_min = 8.0
	rain.initial_velocity_max = 10.0
	rain.gravity = Vector3.ZERO
	rain.position.y = from_height
	add_child(rain)


func _bone(at: Vector3, angle: float) -> void:
	var bone := Node3D.new()
	_spinner.add_child(bone)
	bone.position = at
	bone.rotation = Vector3(0.0, -angle, 0.35)
	var mat := Greybox.material(Color(0.93, 0.9, 0.78), 0.25)
	Fx._part(bone, Fx._cone(0.0, 0.2, 1.7), Vector3.ZERO, Vector3(90, 0, 0), mat)
	# A pale smear behind each bone, so the spin reads as speed.
	var smear := MeshInstance3D.new()
	smear.mesh = Fx.cone_mesh(34.0, Vector2(at.x, at.z).length())
	smear.material_override = Fx._material(color.lerp(Color.WHITE, 0.4), true, 0.16)
	smear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spinner.add_child(smear)
	smear.position.y = at.y
	smear.rotation.y = -angle - PI * 0.5 + 0.3


func _sapling(at: Vector3, height: float, delay: float) -> void:
	var tree := Node3D.new()
	add_child(tree)
	tree.position = at
	tree.rotation.y = randf() * TAU
	Fx._part(tree, Fx._cone(0.04, 0.09, height * 0.6), Vector3(0, height * 0.3, 0), Vector3.ZERO, Greybox.material(Color(0.33, 0.24, 0.16)))
	var leaf := Greybox.material(LEAF_COLOR.lightened(randf_range(0.0, 0.12)))
	Fx._part(tree, Fx._cone(0.0, 0.42, height * 0.7), Vector3(0, height * 0.75, 0), Vector3.ZERO, leaf)
	Fx._part(tree, Fx._cone(0.0, 0.3, height * 0.55), Vector3(0, height * 1.15, 0), Vector3.ZERO, leaf)
	tree.scale = Vector3.ONE * 0.05
	tree.create_tween().tween_property(tree, "scale", Vector3.ONE, 0.35).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A friend's outline on the ground showing exactly how far it reaches. Your own comes from GroundZone.
func _edge(magic: StringName) -> void:
	if time_left < 0.0 or radius <= 0.0:
		return
	var mark := ZoneMark.make(AbilityZone.circle(radius, AbilityZone.Anchor.SELF), magic, color.lightened(0.15), ZoneMark.Mode.LIVE)
	mark.strength = ZoneMark.tuning().friend_strength
	add_child(mark)
