class_name BrannocModel
extends CharacterModel
## Brannoc the Wreck-Warden: a drowned sea giant wearing a ship's hull as armour,
## a harpoon in his right hand, an anchor in his left and a broken mast on his back.
## Tells (models spec V5 to V8): he raises the harpoon and sights you before a Harpoon Volley,
## lifts the anchor overhead before Hullsmash, hoists wreckage before a Wreck Toss
## and sweeps the water toward himself for Undertow.

const SKIN := Color(0.5, 0.58, 0.55)
const WOOD := Color(0.36, 0.25, 0.15)
const IRON := Color(0.32, 0.33, 0.35)
const ROPE := Color(0.62, 0.52, 0.34)
const KELP := Color(0.16, 0.32, 0.18)
const BONE := Color(0.86, 0.82, 0.7)
const GLOW := Color(1.0, 0.45, 0.2)

var harpoon_head_mat: StandardMaterial3D
var _aim_line: MeshInstance3D
var _aim_mat: StandardMaterial3D
var _aim_target: Node3D = null


func build(coat: Color) -> BrannocModel:
	body_material = CharacterModel.mat(coat)
	walk_swing_degrees = 22.0
	var skin := CharacterModel.mat(SKIN)
	var wood := CharacterModel.mat(WOOD)
	var iron := CharacterModel.mat(IRON, 0.0, 0.5)
	var rope := CharacterModel.mat(ROPE)
	var kelp := CharacterModel.mat(KELP)
	var bone := CharacterModel.mat(BONE)
	# Legs with sea boots.
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", null, Vector3(0.55 * side, 1.6, 0))
		limb(leg, 1.4, 0.4, 0.32, CharacterModel.mat(coat.darkened(0.35)))
		part(leg, CharacterModel.box(Vector3(0.62, 0.38, 0.9)), Vector3(0, -1.42, -0.12), CharacterModel.mat(Color(0.2, 0.15, 0.1)))
	var torso := joint(&"torso", null, Vector3(0, 1.55, 0))
	# Barrel chest and belly in his coat, hull planks strapped on as armour.
	part(torso, CharacterModel.ball(1.15, 2.5), Vector3(0, 1.1, 0), body_material, Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
	part(torso, CharacterModel.rod(1.02, 1.02, 0.28, 16), Vector3(0, 0.3, 0), rope)
	for i in 4:
		var x := -0.6 + i * 0.4
		part(torso, CharacterModel.box(Vector3(0.36, 1.3, 0.14)), Vector3(x, 1.25, -0.88 + absf(x) * 0.22), wood, Vector3(-8, -x * 25.0, 0))
	part(torso, CharacterModel.box(Vector3(1.5, 0.12, 0.16)), Vector3(0, 1.55, -0.92), iron)
	# Barnacles.
	for b in [Vector3(-0.7, 0.7, -0.75), Vector3(0.8, 1.6, -0.6), Vector3(-0.3, 1.9, -0.75), Vector3(0.5, 0.55, -0.85)]:
		part(torso, CharacterModel.ball(0.1), b, bone)
	# Hull-plank pauldrons.
	for side in [-1.0, 1.0]:
		part(torso, CharacterModel.box(Vector3(1.0, 0.28, 1.0)), Vector3(1.1 * side, 2.2, 0), wood, Vector3(0, 0, -22 * side))
		part(torso, CharacterModel.box(Vector3(1.04, 0.1, 0.1)), Vector3(1.1 * side, 2.32, -0.3), iron, Vector3(0, 0, -22 * side))
	# Broken mast and torn sail on his back.
	var mast := part(torso, CharacterModel.rod(0.16, 0.12, 3.4), Vector3(0.45, 2.4, 0.95), wood, Vector3(10, 0, -14))
	part(mast, CharacterModel.box(Vector3(1.5, 1.5, 0.04)), Vector3(-0.8, 0.6, 0.05), CharacterModel.mat(Color(0.7, 0.66, 0.55)), Vector3(0, 0, 8))
	part(mast, CharacterModel.box(Vector3(1.8, 0.12, 0.12)), Vector3(-0.2, 1.4, 0), wood, Vector3(0, 0, 12))
	# Head: drowned face, kelp beard, iron helm with whalebone horns.
	var head := joint(&"head", torso, Vector3(0, 2.45, -0.2))
	part(head, CharacterModel.ball(0.5), Vector3(0, 0.1, 0), skin)
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.ball(0.08), Vector3(0.18 * side, 0.16, -0.44), CharacterModel.mat(Color(0.5, 1.0, 0.8), 3.0))
		part(head, CharacterModel.rod(0.14, 0.0, 0.9), Vector3(0.55 * side, 0.55, 0), bone, Vector3(0, 0, -60 * side))
	part(head, CharacterModel.rod(0.48, 0.16, 1.1), Vector3(0, -0.45, -0.3), kelp, Vector3(-18, 0, 0))
	part(head, CharacterModel.ball(0.54, 0.62), Vector3(0, 0.3, 0), iron)
	part(head, CharacterModel.box(Vector3(0.1, 0.5, 0.1)), Vector3(0, 0.12, -0.5), iron)
	# Arms. Hands are joints so props can be posed on their own.
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(1.3 * side, 2.0, 0), Vector3(0, 0, 8 * side))
		limb(arm, 1.9, 0.34, 0.27, skin)
		part(arm, CharacterModel.rod(0.32, 0.32, 0.5), Vector3(0, -1.45, 0), CharacterModel.mat(Color(0.3, 0.2, 0.12)))
		var hand := joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -2.0, 0))
		part(hand, CharacterModel.ball(0.3), Vector3.ZERO, skin)
	# Harpoon in the right hand: held upright like a staff, pointed at you when he aims.
	var hp := joint(&"harpoon", joints[&"hand_r"], Vector3(0, 0, 0))
	part(hp, CharacterModel.rod(0.07, 0.07, 4.2, 8), Vector3(0, 0.6, 0), wood)
	part(hp, CharacterModel.ring(0.08, 0.16), Vector3(0, 0.3, 0), rope)
	part(hp, CharacterModel.ring(0.08, 0.16), Vector3(0, 0.5, 0), rope)
	harpoon_head_mat = CharacterModel.mat(IRON, 0.0, 0.4)
	harpoon_head_mat.emission = GLOW
	part(hp, CharacterModel.rod(0.2, 0.0, 0.7, 8), Vector3(0, 3.05, 0), harpoon_head_mat)
	for side in [-1.0, 1.0]:
		part(hp, CharacterModel.box(Vector3(0.06, 0.4, 0.06)), Vector3(0.18 * side, 2.75, 0), harpoon_head_mat, Vector3(0, 0, 35 * side))
	marker(&"harpoon_tip", hp, Vector3(0, 3.4, 0))
	# Anchor in the left hand.
	var an := joint(&"anchor", joints[&"hand_l"], Vector3(0, 0, 0))
	part(an, CharacterModel.rod(0.1, 0.1, 1.5, 8), Vector3(0, -0.7, 0), iron)
	part(an, CharacterModel.ring(0.12, 0.24), Vector3(0, 0.15, 0), iron, Vector3(90, 0, 0))
	part(an, CharacterModel.box(Vector3(1.5, 0.18, 0.18)), Vector3(0, -1.35, 0), iron)
	for side in [-1.0, 1.0]:
		part(an, CharacterModel.box(Vector3(0.18, 0.6, 0.18)), Vector3(0.75 * side, -1.15, 0), iron, Vector3(0, 0, 20 * side))
		part(an, CharacterModel.rod(0.0, 0.2, 0.3, 4), Vector3(0.84 * side, -0.8, 0), iron)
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

## Harpoon Volley wind-up: raise the harpoon behind his head, point it at the target,
## heat the barbs and sight a line to them. Lasts the whole cast.
func windup_harpoon(seconds: float, target: Node3D) -> void:
	_sound("boss_windup")
	pose(&"harpoon_windup", {
		&"arm_r": Vector3(-155, 0, -15),
		&"harpoon": Vector3(65, 0, 0),
		&"torso": Vector3(0, -25, 0),
		&"arm_l": Vector3(-40, 0, 25),
		&"head": Vector3(0, 20, 0),
	}, minf(0.8, seconds * 0.4))
	_aim_target = target
	_aim_line.visible = true
	_aim_mat.albedo_color.a = 0.0
	harpoon_head_mat.emission_enabled = true
	harpoon_head_mat.emission_energy_multiplier = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(harpoon_head_mat, "emission_energy_multiplier", 5.0, seconds)
	tw.tween_property(_aim_mat, "albedo_color:a", 0.85, seconds)


## Release: the arm snaps forward and harpoons fly to every point in `targets`.
func throw_harpoons(targets: Array[Vector3]) -> void:
	_sound("harpoon_throw")
	_stop_aim()
	var from := marker_position(&"harpoon_tip")
	strike(&"harpoon_throw", {
		&"arm_r": Vector3(75, 0, -10),
		&"harpoon": Vector3(-160, 0, 0),
		&"torso": Vector3(15, 20, 0),
	}, 0.1, 0.5)
	var hp: Node3D = joints[&"harpoon"]
	hp.visible = false
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(hp):
			hp.visible = true)
	for i in targets.size():
		_fly_harpoon(from, targets[i], 0.18 + 0.03 * i)


func _fly_harpoon(from: Vector3, to: Vector3, seconds: float) -> void:
	var parent := get_parent().get_parent() if get_parent() != null else null
	if parent == null:
		return
	var h := Node3D.new()
	parent.add_child(h)
	var wood := CharacterModel.mat(WOOD)
	var shaft := MeshInstance3D.new()
	shaft.mesh = CharacterModel.box(Vector3(0.08, 0.08, 2.4))
	shaft.material_override = wood
	h.add_child(shaft)
	var head := MeshInstance3D.new()
	head.mesh = CharacterModel.rod(0.16, 0.0, 0.5, 6)
	head.material_override = CharacterModel.mat(IRON, 2.0)
	head.rotation_degrees.x = -90
	head.position.z = -1.4
	h.add_child(head)
	h.global_position = from
	var dir := to - from
	if dir.length() > 0.1:
		h.global_basis = Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.FORWARD)
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", to, seconds)
	tw.tween_interval(1.2)
	tw.tween_callback(h.queue_free)


## Hullsmash wind-up: both arms lift the anchor high overhead.
func windup_hullsmash(seconds: float) -> void:
	_sound("boss_windup")
	pose(&"hullsmash_windup", {
		&"arm_l": Vector3(-165, 0, 20),
		&"arm_r": Vector3(-165, 0, -20),
		&"anchor": Vector3(0, 90, 0),
		&"torso": Vector3(-14, 0, 0),
		&"head": Vector3(-12, 0, 0),
	}, seconds * 0.85)


## The anchor comes down. `at` is where the dust flies.
func slam(at: Vector3) -> void:
	_sound("slam")
	strike(&"slam", {
		&"arm_l": Vector3(70, 0, 10),
		&"arm_r": Vector3(70, 0, -10),
		&"anchor": Vector3(0, 90, 0),
		&"torso": Vector3(28, 0, 0),
	}, 0.08, 0.45)
	var parent := get_parent().get_parent()
	if parent != null:
		Fx.burst(parent, at, Color(0.7, 0.62, 0.5), 2.5, 0.5)


## Wreck Toss: hoist a chunk of hull overhead and lob it so it lands when the telegraph ends.
func toss_wreck(at: Vector3, seconds: float) -> void:
	_sound("harpoon_throw")
	strike(&"toss", {
		&"arm_l": Vector3(-170, 0, 25),
		&"arm_r": Vector3(-170, 0, -25),
		&"torso": Vector3(-10, 0, 0),
	}, 0.3, 0.25)
	var parent := get_parent().get_parent()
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
	pose(&"undertow", {
		&"arm_l": Vector3(-85, 0, -35),
		&"arm_r": Vector3(-85, 0, 35),
		&"torso": Vector3(18, 0, 0),
	}, 0.2)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and current_pose == &"undertow":
			strike(&"undertow_pull", {
				&"arm_l": Vector3(30, 0, -10),
				&"arm_r": Vector3(30, 0, 10),
				&"torso": Vector3(-10, 0, 0),
			}, 0.35, 0.3))


func melee_swing() -> void:
	strike(&"swing", {&"arm_l": Vector3(-70, 30, 0), &"torso": Vector3(0, 25, 0)}, 0.15, 0.2)


func cancel_tells() -> void:
	_stop_aim()
	relax(0.3)


func _stop_aim() -> void:
	_aim_target = null
	_aim_line.visible = false
	harpoon_head_mat.emission_energy_multiplier = 0.0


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
