extends Node3D
## Local presentation only. The world rig still owns animation, effects and gameplay sockets.
const HIDE := Color(0.14, 0.068, 0.032, 2 + Sculpt.Stuff.CLOTH)
const IRON := Color(0.20, 0.25, 0.28, 2 + Sculpt.Stuff.IRON)
const BRASS := Color(0.65, 0.38, 0.15, 2 + Sculpt.Stuff.BRONZE)
var actor: ClassModel
var grip := Node3D.new()
var staff := false
var cuff: Node3D
var impact_nod := "--impact-nod" in OS.get_cmdline_user_args()
const KnightArms := preload("res://scripts/player/knight_arms.gd")
const KnightMotion := preload("res://scripts/player/knight_motion.gd")
var knight: KnightMotion
const StormMotion := preload("res://scripts/player/storm_motion.gd")
var storm: StormMotion
const ViewArm := preload("res://scripts/player/view_arm.gd")
var arm: ViewArm
var free_arm: ViewArm
const HandArcs := preload("res://scripts/player/hand_arcs.gd")
var arcs: HandArcs


func setup(rig: ClassModel) -> void:
	actor = rig
	var item := rig.find_child("weapon_*", true, false) as MeshInstance3D
	var anchor := rig.find_child("DredgeAnchor", true, false) as MeshInstance3D
	if anchor != null:
		item = anchor
	if item == null:
		return
	# Compress the entire assembly about the lens, keeping its apparent size.
	scale = Vector3.ONE * 0.15
	add_child(grip)
	if item.name == &"weapon_barrow_knight" and rig.host is Player and (rig.host as Player).class_id == &"barrow_knight":
		knight = KnightMotion.new()
		(rig.host as Player).combat.dealt_damage.connect(_on_damage)
		_equip(_part(KnightArms.new().sword()))
		return
	var tool := _part(item.mesh)
	tool.material_override = item.material_override
	for i in item.mesh.get_surface_count():
		tool.set_surface_override_material(i, item.get_surface_override_material(i))
	if anchor != null:
		tool.rotation.y = PI * 0.5
		tool.scale = Vector3.ONE * 0.72
	else:
		# Hero GLBs share a rest pose with the weapon pointing down local -Z.
		var socket := rig.skeleton.find_bone("weapon")
		var origin := rig.skeleton.get_bone_global_rest(socket).origin
		tool.rotation.x = PI * 0.5
		tool.position = -(tool.basis * origin)
		staff = rig.player_class != &"barrow_knight"
	if rig.host is Player and (rig.host as Player).class_id == &"stormcaller":
		storm = StormMotion.new()
		(rig.host as Player).combat.ability_used.connect(_on_use)
		(rig.host as Player).combat.dealt_damage.connect(_on_spark)
		# Shrink around the grip socket so the crown leaves aiming space.
		tool.position *= 0.82
		tool.scale *= 0.82
		storm.bind_staff(tool)
		_equip(tool)
		free_arm = ViewArm.new()
		free_arm.storm_sleeve = true
		add_child(free_arm)
		free_arm.hide()
		arcs = HandArcs.new()
		add_child(arcs)
		return
	var s := Sculpt.new(82)
	s.floor_dark = 0.0
	s.worn_edges = false
	# Leather fist, folded thumb, four overlapping finger plates and a flared cuff.
	s.ball(Vector3(0.066, 0.086, 0.056), Vector3(0.038, 0, 0.014), HIDE)
	for i in 4:
		var y := 0.052 - i * 0.034
		var q := Vector3(0, y, 0)
		s.tube([q + Vector3(0.06,0,-0.02), q + Vector3(0.015,0,-0.05),
			q + Vector3(-0.038,0,-0.038), q + Vector3(-0.042,0,0.01),
			q + Vector3(-0.018,0,0.032)], 0.021, 0.016, HIDE, 9)
		s.ball(Vector3(0.017,0.016,0.029), q + Vector3(-0.046,0,-0.01), IRON)
		s.tube([q + Vector3(-0.051,0.009,0.018), q + Vector3(-0.019,0.009,0.049)], 0.002, 0.002, BRASS, 6)
	s.tube([Vector3(0.065,-0.01,0.042), Vector3(0.01,0.04,0.067),
		Vector3(-0.035,0.05,0.05), Vector3(-0.055,0.028,0.024)], 0.036, 0.021, HIDE, 12)
	s.ball(Vector3(0.041,0.034,0.022), Vector3(0.018,0.042,0.087), IRON, 0, 2, Vector3(0,0,-22))
	s.ball(Vector3(0.014,0.014,0.006), Vector3(0.018,0.042,0.109), BRASS)
	_part(s.mesh(0.1))
	cuff = Node3D.new()
	grip.add_child(cuff)
	s = Sculpt.new(83)
	s.floor_dark = 0.0
	s.worn_edges = false
	var wrist := Vector3(0.06,-0.025,0.005)
	cuff.position = wrist
	wrist = Vector3.ZERO
	var axis := Vector3(0.83,-0.55,0.03).normalized()
	s.tube([wrist, wrist + axis * 0.85], 0.066, 0.132, HIDE, 16)
	for i in 4:
		var r := 0.078 + i * 0.006
		var start := wrist + axis * (0.038 + i * 0.056)
		s.tube([start, start + axis * 0.055], r, r + 0.006, IRON, 16)
		s.tube([start, start + axis * 0.008], r + 0.003, r + 0.004, BRASS, 16)
	var sleeve := _part(s.mesh(0.1))
	sleeve.reparent(cuff, false)


func _equip(item: Node3D) -> void:
	arm = ViewArm.new()
	arm.storm_sleeve = storm != null
	grip.add_child(arm)
	arm.equip(item)


func _solve(field: float, drive: float) -> void:
	# Keep the upper sleeve below the lens even at full extension.
	var shoulder := Vector3(0.52*field,-0.52*field,0.025)
	var pole := Vector3((0.52-drive*0.22)*field,(-0.5+drive*0.09)*field,-0.16-drive*0.19)
	if storm:
		shoulder = Vector3(0.56*field,-0.57*field,0.025)
		pole = Vector3(0.58*field,-0.46*field,-0.2)
	var local := grip.transform.affine_inverse()
	arm.solve(local*pole,local*shoulder)


func _part(mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grip.add_child(part)
	return part


func _on_damage(hit: HitInfo, _target: EnemyBase) -> void:
	if visible and hit.amount > 0 and hit.ability_id == &"" and hit.ability_name == (actor.host as Player).basic.CONFIG.get_meta(&"barrow_knight").title:
		knight.pending = 0.45


func _on_spark(hit: HitInfo, target: EnemyBase) -> void:
	if visible and hit.amount > 0 and hit.ability_id == &"" and hit.ability_name == (actor.host as Player).basic.CONFIG.get_meta(&"stormcaller").title:
		storm.side *= -1
		discharge(target.center())


func discharge(target: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	arcs.strike(target)


func _on_use(ability: AbilityData) -> void:
	if visible:
		storm.release(ability.id)


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(actor):
		return
	var field := tan(deg_to_rad(Settings.eye_fov * 0.5)) / tan(deg_to_rad(35.0))
	if knight:
		knight.pose(grip,actor,field,_delta)
		_solve(field,knight.drive)
		if impact_nod:
			(get_parent() as Camera3D).v_offset = -0.003*sin(PI*knight.recoil)
		return
	var beat := clampf(actor.weapon.since_swing / 0.54, 0.0, 1.0)
	var arc := sin(PI * beat)
	var side := -1.0 if actor.current_pose == &"swing_b" else 1.0
	grip.position = Vector3(0.32 * field - arc * 0.17, -0.22 * field + arc * 0.08, -0.51 - arc * 0.13)
	var turn := 10.0 if staff else 54.0
	grip.rotation_degrees = Vector3((-50 if staff else -52) - 22 * arc, -12, -5 + side * turn * arc)
	if storm:
		storm.pose(grip,free_arm,(actor.host as Player).combat,actor.weapon.since_swing,field,_delta)
		_solve(field,storm.thrust)
		if DisplayServer.get_name() != "headless":
			arcs.draw(free_arm,grip,global_position,storm.lift,_delta)
		return
	# Keep the elbow low while the hand turns the weapon.
	cuff.basis = grip.basis.inverse() * Basis(Vector3.RIGHT, -0.38)
