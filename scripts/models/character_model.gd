class_name CharacterModel
extends Node3D
## A low-poly model built from simple shapes, with named joints that can be posed.
## Bosses, trash and classes all use this (models spec V1 to V4).
##
## How it works:
## - Builders add joints (pivot points such as "arm_r") and hang shapes on them.
## - pose() turns joints to new angles over a few seconds and holds them there.
##   Bosses use this to wind up an attack so players can read it (a tell).
## - Each frame the model adds a small idle sway and, while its owner walks, a leg swing.
## The model faces -Z, like every other node in the game.

## The shapes coloured with the owner's body colour. EnemyBase tints this when Soaked.
var body_material: StandardMaterial3D
## Owner, used to read walking speed. Optional.
var host: Node3D = null
## How much the legs swing when walking, in degrees.
var walk_swing_degrees: float = 28.0
## The height of a crown or mast that sticks out above the body, in metres. The name goes over it.
var top: float = 0.0
## Floating models (Morrigh, ghosts) bob instead of walking.
var floats: bool = false

var joints: Dictionary = {}          # StringName -> Node3D
var markers: Dictionary = {}         # StringName -> Node3D (hand tips, mouths)
var _rest: Dictionary = {}           # StringName -> Vector3 (radians)
var _pose_from: Dictionary = {}      # StringName -> Vector3 offset (radians)
var _pose_to: Dictionary = {}
var _pose_now: Dictionary = {}
var _pose_tween: Tween = null
var _time: float = 0.0
var _walk: float = 0.0
var _root_y: float = 0.0
var current_pose: StringName = &"rest"
var _hit_base_scale: Vector3 = Vector3.ZERO
var _lean_tween: Tween
var _lean_rest := Basis.IDENTITY


static func mat(color: Color, glow: float = 0.0, roughness: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func see_through(color: Color, alpha: float, glow: float = 1.0) -> StandardMaterial3D:
	var m := mat(color, glow)
	m.albedo_color = Color(color, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A pivot point. `at` is relative to the parent joint (or the model when parent is null).
func joint(id: StringName, parent: Node3D, at: Vector3, rest_degrees: Vector3 = Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.name = String(id)
	(parent if parent != null else self).add_child(j)
	j.position = at
	j.rotation_degrees = rest_degrees
	joints[id] = j
	_rest[id] = j.rotation
	_pose_now[id] = Vector3.ZERO
	return j


## An empty point to read positions from (a harpoon tip, a mouth).
func marker(id: StringName, parent: Node3D, at: Vector3) -> Node3D:
	var m := Node3D.new()
	m.name = String(id)
	parent.add_child(m)
	m.position = at
	markers[id] = m
	return m


func marker_position(id: StringName) -> Vector3:
	var m: Node3D = markers.get(id)
	return m.global_position if m != null else global_position


func part(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, rot_degrees: Vector3 = Vector3.ZERO, scale_by: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	(parent if parent != null else self).add_child(mi)
	mi.position = at
	mi.rotation_degrees = rot_degrees
	mi.scale = scale_by
	return mi


# ------------------------------------------------------------ mesh shortcuts

static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func ball(radius: float, height: float = -1.0, segments: int = 12) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0 if height < 0.0 else height
	m.radial_segments = segments
	m.rings = maxi(segments / 2, 4)
	return m


static func rod(radius_bottom: float, radius_top: float, height: float, segments: int = 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = radius_bottom
	m.top_radius = radius_top
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


static func ring(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16
	m.ring_segments = 6
	return m


## A limb hanging down from a joint: a tapered rod whose top sits on the joint.
func limb(parent: Node3D, length: float, r_top: float, r_bottom: float, material: Material) -> MeshInstance3D:
	return part(parent, rod(r_bottom, r_top, length), Vector3(0, -length * 0.5, 0), material)


# ------------------------------------------------------------ posing

## Turn joints to new angles (degrees, added to their rest angles) over `seconds`, then hold.
## Joints not named go back to rest.
func pose(id: StringName, targets: Dictionary, seconds: float) -> void:
	current_pose = id
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_pose_from = _pose_now.duplicate()
	_pose_to = {}
	for j in joints.keys():
		var deg: Vector3 = targets.get(j, Vector3.ZERO)
		_pose_to[j] = deg * (PI / 180.0)
	if seconds <= 0.0:
		_blend(1.0)
		return
	_pose_tween = create_tween()
	_pose_tween.tween_method(_blend, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Back to the resting stance.
func relax(seconds: float = 0.4) -> void:
	pose(&"rest", {}, seconds)


## A quick pose that relaxes on its own: snap to `targets` in `seconds`, hold, then relax.
func strike(id: StringName, targets: Dictionary, seconds: float = 0.12, hold: float = 0.35) -> void:
	pose(id, targets, seconds)
	var my_tween := _pose_tween
	get_tree().create_timer(seconds + hold).timeout.connect(func() -> void:
		if is_instance_valid(self) and _pose_tween == my_tween and current_pose == id:
			relax(0.35))


func _blend(t: float) -> void:
	for j in joints.keys():
		var a: Vector3 = _pose_from.get(j, Vector3.ZERO)
		var b: Vector3 = _pose_to.get(j, Vector3.ZERO)
		_pose_now[j] = a.lerp(b, t)


func _process(delta: float) -> void:
	_time += delta
	var speed := 0.0
	if host is CharacterBody3D:
		var v := (host as CharacterBody3D).velocity
		speed = Vector2(v.x, v.z).length()
	_walk = move_toward(_walk, 1.0 if speed > 0.4 else 0.0, delta * 4.0)
	var swing := sin(_time * clampf(speed, 2.0, 8.0) * 1.6) * deg_to_rad(walk_swing_degrees) * _walk
	for j in joints.keys():
		var node: Node3D = joints[j]
		var r: Vector3 = _rest[j] + _pose_now[j]
		match j:
			&"leg_l":
				r.x += swing
			&"leg_r":
				r.x -= swing
			&"arm_l":
				if current_pose == &"rest":
					r.x -= swing * 0.6
			&"arm_r":
				if current_pose == &"rest":
					r.x += swing * 0.6
			&"torso":
				r.x += sin(_time * 1.7) * 0.02
		node.rotation = r
	if floats:
		position.y = _root_y + 0.25 + sin(_time * 1.5) * 0.15


## A quick swing with the right arm (auto attacks).
func melee_swing() -> void:
	strike(&"swing", {&"arm_r": Vector3(-95, 0, 0), &"torso": Vector3(0, -20, 0)}, 0.12, 0.15)


## Drop any wind-up in progress (cast cancelled, wipe, death).
func cancel_tells() -> void:
	relax(0.3)


## Play a death animation and return how long it takes. 0 = this model has none.
func fall_down() -> float:
	return 0.0


## Undo fall_down().
func get_up() -> void:
	pass


## Rotate only the visual model about its feet. Keep the actor, attack clock
## and animated joints independent, including during successive hits.
func lean_from_hit(direction: Vector3, big: bool, strength: float) -> void:
	if not is_inside_tree() or strength<=0.0:
		return
	var axis := Vector3.UP.cross(direction)
	if axis.length_squared()<0.0001:
		return
	var local_axis := (get_parent_node_3d().global_basis.inverse()*axis).normalized()
	if _lean_tween and _lean_tween.is_valid():
		_lean_tween.kill()
	else:
		_lean_rest = basis
	var angle := minf(0.14,strength*(1.95 if big else 1.20))
	var away := _lean_rest.rotated(local_axis,angle)
	var rebound := _lean_rest.rotated(local_axis,-angle*0.20)
	_lean_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_lean_tween.tween_property(self,"basis",away,0.068).set_ease(Tween.EASE_OUT)
	_lean_tween.tween_property(self,"basis",rebound,0.14).set_ease(Tween.EASE_IN_OUT)
	_lean_tween.tween_property(self,"basis",_lean_rest,0.115).set_ease(Tween.EASE_IN_OUT)


## Hit reaction (game feel spec G2): freeze for a moment and swell slightly, then carry on.
func hit_react(freeze_seconds: float, pop: float) -> void:
	if not is_inside_tree():
		return
	var base := scale
	if _hit_base_scale != Vector3.ZERO:
		base = _hit_base_scale
	_hit_base_scale = base
	set_process(false)
	scale = base * (1.0 + pop)
	get_tree().create_timer(freeze_seconds).timeout.connect(func() -> void:
		if is_instance_valid(self):
			set_process(true)
			var tw := create_tween()
			tw.tween_property(self, "scale", base, 0.08))


## Play a sound from this model's position (game feel spec G3).
func _sound(id: String) -> void:
	var level := get_parent().get_parent() if get_parent() != null else null
	if level != null:
		Sfx.play(level, id, global_position + Vector3(0, 2, 0), Sfx.tuning().boss_volume_db)


## Play a tell by name, for online co-op: the host sends the name and each friend's copy of the
## model plays it. `info` can hold "seconds", "target" (Node3D), "at" (Vector3), "targets" (Array).
## Returns false for a name this model doesn't know. Subclasses add their tells.
func play_tell(id: StringName, _info: Dictionary = {}) -> bool:
	match id:
		&"melee_swing":
			melee_swing()
		&"cancel":
			cancel_tells()
		_:
			return false
	return true
