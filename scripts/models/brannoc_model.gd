class_name BrannocModel
extends RiggedBossModel
## Brannoc the Wreck-Warden: a drowned sea giant wearing a ship's hull as armour,
## a harpoon in his right hand, an anchor in his left and a broken mast on his back.
## Tells (models spec V5 to V8): he raises the harpoon and sights you before a Harpoon Volley,
## lifts the anchor overhead before Hullsmash, hoists wreckage before a Wreck Toss
## and drags both arms back for Undertow.

const SCENE := "res://assets/models/brannoc.glb"
const SIZE := 1.98
const WOOD := Color(0.36, 0.25, 0.15)
const GLOW := Color(1.0, 0.45, 0.2)
const SWAY: Array[Array] = [
	["sail_1", "sail_2", 3.2, 0.45, 1.4, 0.03, false],
	["beard", "beard_2", 2.6, 0.5, 1.4, 0.03, false],
]

var _harpoon: MeshInstance3D
var _tip_at_rest: Vector3
var _aim_line: MeshInstance3D
var _aim_mat: StandardMaterial3D
var _aim_target: Node3D = null


func build(coat: Color) -> BrannocModel:
	_move_speed = 1.29 * SIZE
	_load(SCENE, SIZE, coat, {"Eyes": Color(0.4, 1.0, 0.75), "Hot": GLOW}, "Cloth")
	top = 2.55 * SIZE
	_sway = Sway.add(skeleton, SWAY, [])
	_harpoon = skeleton.find_child("weapon_harpoon", true, false) as MeshInstance3D
	_tip_at_rest = skeleton.get_bone_global_rest(skeleton.find_bone("weapon")).origin + Vector3(0, 0, -1.5)
	_bone_marker(&"harpoon_tip", "weapon", _tip_at_rest)
	# The aim line drawn from the harpoon tip to his target while he winds up.
	_aim_mat = Fx._material(GLOW, true, 0.0)
	_aim_line = MeshInstance3D.new()
	_aim_line.mesh = CharacterModel.box(Vector3(0.08, 0.08, 1.0))
	_aim_line.material_override = _aim_mat
	_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_line.top_level = true
	_aim_line.visible = false
	add_child(_aim_line)
	return self


# ------------------------------------------------------------ tells

## Harpoon Volley wind-up: raise the harpoon beside his head, point it at the target,
## heat the barbs and sight a line to them. Lasts the whole cast.
func windup_harpoon(seconds: float, target: Node3D) -> void:
	_sound("boss_windup")
	_act(&"harpoon_windup", seconds, true)
	_aim_target = target
	_aim_line.visible = true
	_aim_mat.albedo_color.a = 0.0
	_glow("Hot", 0.0, 0.0)
	_glow("Hot", 5.0, seconds)
	create_tween().tween_property(_aim_mat, "albedo_color:a", 0.85, seconds)


## Release: the arm snaps forward and harpoons fly to every point in `targets`.
func throw_harpoons(targets: Array[Vector3]) -> void:
	_sound("harpoon_throw")
	_stop_aim()
	var from := marker_position(&"harpoon_tip")
	_act(&"harpoon_throw", 0.0, false, 0.03)
	_harpoon.visible = false
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(_harpoon):
			_harpoon.visible = true)
	for i in targets.size():
		_fly_harpoon(from, targets[i], 0.18 + 0.03 * i)


func _fly_harpoon(from: Vector3, to: Vector3, seconds: float) -> void:
	var parent := _level()
	if parent == null:
		return
	var h := Node3D.new()
	parent.add_child(h)
	# The same harpoon he holds, moved so that its tip is the point that flies.
	var copy := MeshInstance3D.new()
	copy.mesh = _harpoon.mesh
	for i in copy.mesh.get_surface_count():
		copy.set_surface_override_material(i, _harpoon.get_surface_override_material(i))
	h.add_child(copy)
	copy.scale = Vector3.ONE * SIZE
	copy.position = -_tip_at_rest * SIZE
	h.global_position = from
	var dir := to - from
	if dir.length() > 0.1:
		h.global_basis = Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.FORWARD)
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", to, seconds)
	tw.tween_interval(1.2)
	tw.tween_callback(h.queue_free)


## Hullsmash wind-up: the anchor goes high overhead. It is up after 80% of the cast and waits there (V5).
func windup_hullsmash(seconds: float) -> void:
	_sound("boss_windup")
	_act(&"smash_windup", seconds, true)


## The anchor comes down. `at` is where the dust flies.
func slam(at: Vector3) -> void:
	_sound("slam")
	_act(&"smash", 0.0, false, 0.02)
	var parent := _level()
	if parent != null:
		Fx.burst(parent, at, Color(0.7, 0.62, 0.5), 2.5, 0.5)


## Wreck Toss: hoist a chunk of hull overhead and lob it so it lands when the telegraph ends.
func toss_wreck(at: Vector3, seconds: float) -> void:
	_sound("harpoon_throw")
	_act(&"toss")
	var parent := _level()
	if parent == null:
		return
	var plank := Node3D.new()
	parent.add_child(plank)
	var wood := CharacterModel.mat(WOOD)
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = CharacterModel.box(Vector3(2.0, 0.22, 0.45))
		mi.material_override = wood
		mi.position = Vector3(0, 0, -0.5 + i * 0.5)
		mi.rotation_degrees.y = randf_range(-10, 10)
		plank.add_child(mi)
	var start := global_position + Vector3(0, 5.6, 0)
	plank.global_position = start
	var flight := maxf(seconds - 0.45, 0.4)
	var tw := plank.create_tween()
	tw.tween_interval(0.45)
	tw.tween_method(_move_plank.bind(plank, start, at), 0.0, 1.0, flight)
	tw.tween_callback(plank.queue_free)


func _move_plank(t: float, plank: Node3D, start: Vector3, at: Vector3) -> void:
	var p := start.lerp(at, t)
	p.y += sin(t * PI) * 4.0
	plank.global_position = p
	plank.rotation.x = t * TAU * 1.5


## Undertow: reach out and drag both arms back through the water.
func undertow_sweep() -> void:
	_act(&"undertow")


func cancel_tells() -> void:
	_stop_aim()
	super.cancel_tells()


func _stop_aim() -> void:
	_aim_target = null
	_aim_line.visible = false
	_glow("Hot", 0.0, 0.0)


func _process(delta: float) -> void:
	super._process(delta)
	if _aim_line.visible:
		if _aim_target == null or not is_instance_valid(_aim_target):
			_stop_aim()
			return
		var a := marker_position(&"harpoon_tip")
		var b := _aim_target.global_position + Vector3(0, 1.0, 0)
		var dist := a.distance_to(b)
		if dist > 0.1:
			var dir := (b - a) / dist
			_aim_line.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD) * Basis.from_scale(Vector3(1, 1, dist)), (a + b) * 0.5)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"windup_harpoon":
			windup_harpoon(float(info.get("seconds", 3.0)), info.get("target") as Node3D)
		&"throw_harpoons":
			var t: Array[Vector3] = []
			for p in info.get("targets", []):
				t.append(p)
			throw_harpoons(t)
		&"windup_hullsmash":
			windup_hullsmash(float(info.get("seconds", 1.8)))
		&"slam":
			slam(info.get("at", global_position) as Vector3)
		&"toss_wreck":
			toss_wreck(info.get("at", global_position) as Vector3, float(info.get("seconds", 2.0)))
		&"undertow_sweep":
			undertow_sweep()
		_:
			return super.play_tell(id, info)
	return true
