extends Node3D
## Local presentation only. The world rig still owns animation, effects and gameplay sockets.
var actor: ClassModel
var grip := Node3D.new()
var staff := false
var storm_tool: MeshInstance3D
var original_staff: Mesh
var original_focus: Material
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
var tracer: HandArcs
const Armory := preload("res://scripts/player/armory.gd")
var study := "--armory" in OS.get_cmdline_user_args()
var paired := false
var kick := 0.0
var heavy := ""
var held_item: Node3D
var socket_bind: Transform3D
var travel := 0.0
var relic_age := 1.0
var relic_side := -1.0
var relic_finish := false
var carry_blend := 1.0
const Gesture := preload("res://scripts/player/cast_gesture.gd")
var gesture: Gesture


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
	if "--cast-gestures" in OS.get_cmdline_user_args() and rig.host is Player:
		gesture = Gesture.new()
		(rig.host as Player).combat.ability_used.connect(_release_gesture)
	if item.name == &"weapon_barrow_knight" and rig.host is Player and (rig.host as Player).class_id == &"barrow_knight":
		knight = KnightMotion.new()
		(rig.host as Player).combat.dealt_damage.connect(_on_damage)
		for flag in OS.get_cmdline_user_args():
			if flag in ["--heavy=hammer","--heavy=axe","--heavy=glaive","--heavy=sword","--heavy=moon","--heavy=thorn"]:
				heavy = flag.get_slice("=",1)
		if heavy.is_empty():
			_equip(_part(KnightArms.new().sword(study)))
		else:
			_equip(_part(Armory.new().heavy(heavy)))
			knight.hammer = heavy=="hammer"
			knight.greatsword = knight.wide and heavy in ["sword","thorn"]
			knight.inertia = {"hammer":1.0,"axe":0.78,"sword":0.55,"glaive":0.38}.get(heavy,0.75)
			free_arm = ViewArm.new()
			free_arm.style = &"barrow_knight"
			grip.add_child(free_arm)
			free_arm.position = Vector3.DOWN*0.214
			free_arm.scale = Vector3(-1,1,1)
			if knight.hammer or knight.greatsword:
				held_item = arm.socket.get_child(0) as Node3D
				socket_bind = held_item.transform
				arm.limit_flex = true
				free_arm.limit_flex = true
		return
	if study and anchor != null and rig.host is Player and (rig.host as Player).class_id == &"wreck_captain":
		paired = true
		tracer = HandArcs.new()
		add_child(tracer)
		if gesture:
			gesture.paired = true
		_equip(_part(Armory.new().rapier()))
		free_arm = ViewArm.new()
		free_arm.style = &"wreck_captain"
		add_child(free_arm)
		free_arm.equip(_part(Armory.new().pistol()))
		(rig.host as Player).combat.ability_used.connect(_on_use)
		return
	if study and rig.host is Player and (rig.host as Player).class_id in [&"ogham_seer",&"grief_binder"]:
		staff = true
		_equip(_part(Armory.new().relic((rig.host as Player).class_id == &"grief_binder")))
		(rig.host as Player).combat.dealt_damage.connect(_on_relic_hit)
		if gesture and (rig.host as Player).class_id == &"ogham_seer":
			free_arm = ViewArm.new()
			free_arm.style = &"ogham_seer"
			add_child(free_arm)
			tracer = HandArcs.new()
			add_child(tracer)
		arcs = HandArcs.new()
		add_child(arcs)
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
		if study and not storm.focus.is_empty():
			tool.queue_free()
			tool = _part(Armory.new().staff())
			tool.set_surface_override_material(tool.mesh.get_surface_count()-1,storm.focus[0])
		storm_tool = tool
		original_staff = tool.mesh
		original_focus = tool.get_surface_override_material(tool.mesh.get_surface_count()-1)
		_equip(tool)
		free_arm = ViewArm.new()
		storm_bind = storm_tool.transform
		free_arm.style = &"stormcaller"
		add_child(free_arm)
		free_arm.hide()
		arcs = HandArcs.new()
		add_child(arcs)
		return
	_equip(tool)


const StormArms := preload("res://scripts/player/storm_arms.gd")
var cutting_edge: MeshInstance3D
var family := ""
var off_tool: MeshInstance3D
var storm_bind: Transform3D


func show_storm_staff(mesh: Mesh, id := "") -> void:
	if storm_tool == null:
		return
	family = id if id in ["wand","hammer","blades"] else ""
	if cutting_edge:
		cutting_edge.hide()
	if off_tool:
		off_tool.hide()
		off_tool.queue_free()
		off_tool = null
	if free_arm.get_parent() != self:
		free_arm.reparent(self, false)
	free_arm.transform = Transform3D.IDENTITY
	arm.transform = Transform3D.IDENTITY
	storm_tool.transform = storm_bind
	arm.limit_flex = family == "hammer"
	free_arm.limit_flex = arm.limit_flex
	free_arm.visible = not family.is_empty()
	arcs.clear_strike()
	if family == "hammer":
		free_arm.reparent(grip, false)
		free_arm.position = Vector3.DOWN*0.24
	elif family != "":
		off_tool = _part(mesh if family == "blades" else StormArms.new().build("book"))
		free_arm.equip(off_tool)
	storm_tool.set_surface_override_material(storm_tool.mesh.get_surface_count()-1, null)
	storm_tool.mesh = mesh if mesh != null else original_staff
	if mesh == null:
		storm_tool.set_surface_override_material(original_staff.get_surface_count()-1, original_focus)


func _equip(item: Node3D) -> void:
	arm = ViewArm.new()
	# The Captain and Binder borrow other classes' world skeletons.
	arm.style = (actor.host as Player).class_id if actor.host is Player else actor.player_class
	grip.add_child(arm)
	arm.equip(item)


func _two_hand_arm(limb: ViewArm, side: float, field: float) -> void:
	# Tuck toward the ribs. Both elbows travel with the grip across the body.
	var hand := grip.transform*limb.position
	var pole := Vector3(side*0.17*field+hand.x*0.56,minf(-1.02*field,hand.y-0.60),-0.24)
	var shaft := grip.basis.y.normalized()
	# A positive lateral component keeps each palm on its own side of the
	# haft even when the elbow direction passes directly through the shaft.
	var neutral := Basis(Quaternion(Vector3.UP,shaft))
	var horizontal := smoothstep(0.42,0.92,absf(shaft.x))
	var down := lerpf((pole-hand).normalized().dot(neutral.z),-1.0,horizontal)
	var lateral := lerpf(0.61,0.32,horizontal)
	var x := (neutral.x*lateral + neutral.z*down*side).normalized()
	limb.basis = grip.basis.inverse()*Basis(x,shaft,x.cross(shaft))*Basis.from_scale(Vector3(side,1,1))
	var local := (grip.transform*limb.transform).affine_inverse()
	# Separate the cuffs on lateral cuts. Allow downward flex on overheads.
	var elbow_target := local*pole
	if elbow_target.y*side < 0.0:
		elbow_target.y *= 1.0-horizontal
	limb.solve(elbow_target,local*Vector3(side*0.41*field,-0.52*field,0.025))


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


func _on_relic_hit(hit: HitInfo, target: EnemyBase) -> void:
	var player := actor.host as Player
	if visible and hit.ability_id==&"" and hit.ability_name==player.basic.CONFIG.get_meta(player.class_id).title:
		relic_age = 0.0
		relic_side *= -1.0
		relic_finish = actor.current_pose==&"sling"
		discharge(target.center(),false)


func _relic_pose(field: float, delta: float) -> float:
	var player := actor.host as Player
	var binder := player.class_id==&"grief_binder"
	var t := relic_age
	var drive := smoothstep(0,0.105,t)*(1.0-smoothstep(0.13,0.43,t))
	var trail := smoothstep(0.055,0.21,t)*(1.0-smoothstep(0.24,0.58,t))
	var weight := 1.18 if relic_finish else 1.0
	var at := Vector3(0.37,-0.40,-0.47)
	var angle := Vector3(-39,-10,-9)
	if binder:
		# Cast the thread, then close the hand back toward the ribs.
		at += (Vector3(-0.14,0.26,-0.20)*drive+Vector3(0.09,0.05,0.12)*trail)*weight
		angle += Vector3(-29,9,16)*drive+Vector3(8,6*relic_side,5)*trail
	else:
		# Briar Flick sweeps laterally, with the tip trailing the hand.
		at += (Vector3(-0.18,0.21,-0.105)*drive+Vector3(-0.06,0.065*relic_side,0)*trail)*weight
		angle += Vector3(-21,5,11)*drive+Vector3(-12*relic_side,8,7)*trail
	grip.position = at*Vector3(field,field,1)
	grip.rotation_degrees = angle
	relic_age = minf(1.0,t+delta)
	return maxf(drive,trail)


func _on_spark(hit: HitInfo, target: EnemyBase) -> void:
	if visible and hit.amount > 0 and hit.ability_id == &"" and hit.ability_name == (actor.host as Player).basic.CONFIG.get_meta(&"stormcaller").title:
		storm.spark(actor.current_pose == &"hurl")
		if DisplayServer.get_name()!="headless":
			arcs.strike(target.center(),storm.finisher,true)


func discharge(target: Vector3, strong: bool = true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	arcs.strike(target,strong)


func _release_gesture(ability: AbilityData) -> void:
	if visible:
		gesture.release(ability)


func _on_use(ability: AbilityData) -> void:
	if visible and paired and ability.id in [&"powder_run",&"chain_shot",&"dead_reckoning"]:
		kick = 1.0
	elif visible and storm:
		storm.release(ability.id)


func _shoulder_carry(field: float, delta: float, action: float) -> void:
	if not actor.host is Player:
		return
	var velocity := (actor.host as Player).velocity
	var walking := smoothstep(0.2,3.6,Vector2(velocity.x,velocity.z).length())
	travel = lerpf(travel,walking,1.0-exp(-10.0*delta))
	# Settle the grip near the ribs. Let the crown travel past the right edge.
	# Blend out before contact and solve both arms from the resulting pose.
	var weight := travel*(1.0-clampf(action,0,1))
	if knight:
		# A chained cut starts from the preceding follow-through, never from carry.
		carry_blend = move_toward(carry_blend,smoothstep(0.70,1.12,actor.weapon.since_swing),delta*10.0)
		weight *= carry_blend
	grip.position += Vector3(-0.085*field,-0.035*field,0.065)*weight
	grip.basis = Basis(Vector3.BACK,-0.30*weight)*Basis(Vector3.RIGHT,0.24*weight)*grip.basis


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(actor):
		if tracer:
			tracer.clear_strike()
		if arcs and arcs.visible:
			arcs.clear_strike()
		if impact_nod and knight and get_parent() is Camera3D:
			(get_parent() as Camera3D).v_offset = 0.0
		kick = 0.0
		if gesture:
			gesture.reset()
		return
	if gesture and (actor.host as Player).is_dead:
		if tracer:
			tracer.clear_strike()
		if arcs and arcs.visible:
			arcs.clear_strike()
		gesture.reset()
		return
	var field := tan(deg_to_rad(Settings.eye_fov * 0.5)) / tan(deg_to_rad(35.0))
	if family != "":
		_family_pose(field,_delta)
		return
	if paired:
		kick = move_toward(kick,0.0,_delta*3.5)
		var impulse := kick*kick*(1.0-smoothstep(0.72,1.0,kick))
		if tracer.trace_spell == &"chain_shot":
			impulse *= 1.35
		free_arm.position = Vector3(-0.32*field,(-0.315+0.055*impulse)*field,-0.56+0.085*impulse)
		free_arm.basis = Basis.from_euler(Vector3(0.085+impulse*0.36,-0.12,0.1))*Basis.from_scale(Vector3(-1,1,1))
		var inv := free_arm.transform.affine_inverse()
		free_arm.solve(inv*Vector3(-0.55*field,-0.48*field,-0.15),inv*Vector3(-0.53*field,-0.54*field,0.025))
	if knight:
		knight.pose(grip,actor,field,_delta)
		_shoulder_carry(field,_delta,0.0)
		if gesture:
			var base := grip.transform
			gesture.pose(grip,(actor.host as Player).combat,field,_delta)
			if gesture.released and knight.hammer and knight.wide and knight.CUTS.has(gesture.spell):
				grip.transform = base
				knight.ability_cut(grip,gesture.spell,gesture.elapsed)
		if held_item:
			# Let both palms turn around the haft independently of the cap roll.
			# Counter-rotate at the socket to preserve the original striking face.
			_two_hand_arm(arm,1.0,field)
			_two_hand_arm(free_arm,-1.0,field)
			held_item.transform = socket_bind*Transform3D(arm.basis.inverse(),Vector3.ZERO)
		elif not heavy.is_empty():
			var local := free_arm.transform.affine_inverse()*grip.transform.affine_inverse()
			free_arm.solve(local*Vector3(-0.43*field,-0.48*field,-0.2),local*Vector3(-0.5*field,-0.53*field,0.025))
		if not held_item:
			_solve(field,knight.drive)
		if impact_nod:
			(get_parent() as Camera3D).v_offset = -0.003*sin(PI*knight.recoil)
		return
	var beat := clampf(actor.weapon.since_swing / 0.54, 0.0, 1.0)
	var arc := sin(PI * beat)
	var side := -1.0 if actor.current_pose == &"swing_b" else 1.0
	grip.position = Vector3(0.43 * field - arc * 0.28, -0.39 * field + arc * 0.25, -0.48 - arc * 0.25)
	var turn := 10.0 if staff else 54.0
	grip.rotation_degrees = Vector3((-43 if staff else -38) - 32 * arc, -12, -5 + side * turn * arc)
	if storm:
		storm.pose(grip,free_arm,(actor.host as Player).combat,field,_delta)
		_shoulder_carry(field,_delta,storm.thrust)
		_solve(field,storm.thrust)
		if DisplayServer.get_name() != "headless":
			arcs.draw(free_arm,grip,global_position,storm.lift,_delta,storm)
		return
	if study and staff and actor.host is Player and (actor.host as Player).class_id in [&"ogham_seer",&"grief_binder"]:
		arc = _relic_pose(field,_delta)
	_shoulder_carry(field,_delta,arc)
	if gesture:
		gesture.pose(grip,(actor.host as Player).combat,field,_delta)
	_solve(field,arc)
	if tracer:
		if not paired:
			gesture.seer_pose(free_arm,field)
		tracer.draw_trace(free_arm,grip,global_position,_delta)
	if arcs and DisplayServer.get_name()!="headless":
		arcs.draw_relic(grip,global_position,(actor.host as Player).class_id==&"grief_binder",_delta)


func _family_pose(field: float, delta: float) -> void:
	var p := actor.host as Player
	var kit := (p.combat as StormcallerCombat).kit
	var style := kit.style
	var age := Game.time-style.started
	var t := clampf(age/kit.weapon.interval,0.0,1.0)
	var wave := sin(PI*t)
	var bob := sin(Game.time*10.0)*0.014 if p.is_moving else sin(Game.time*2.0)*0.006
	if family == "hammer":
		var rise := smoothstep(0,0.40,age)
		var hit: float = pow(smoothstep(0.40,kit.weapon.windup,age), 1.35)
		var recover := smoothstep(kit.weapon.windup+0.19,kit.weapon.interval,age)
		var up := rise-hit
		var recoil := clampf((Game.time-style.last_impact)/0.24, 0, 1)
		var down := hit-recover-0.12*sin(PI*recoil)
		grip.position = Vector3((0.23-0.16*down-0.075*up)*field,(-0.285+bob+0.27*up-0.07*down)*field,-0.54+0.13*up-0.23*down)
		grip.rotation_degrees = Vector3(-42+47*up-61*down, -8, -21+24*up+32*down)
		_two_hand_arm(arm,1.0,field)
		_two_hand_arm(free_arm,-1.0,field)
		storm_tool.transform = storm_bind*Transform3D(arm.basis.inverse(),Vector3.ZERO)
	else:
		var r := wave if style.swing%2==0 else 0.0
		var l := wave-r
		if family == "wand":
			grip.position = Vector3(0.36*field,(-0.32+bob+wave*0.08)*field,-0.56-wave*0.14)
			grip.rotation_degrees = Vector3(-40-24*wave,-9,7+8*wave)
			free_arm.position = Vector3(-0.405*field,(-0.345+bob)*field,-0.57)
			free_arm.basis = Basis.from_euler(Vector3(-0.67,0.22,-0.12))*Basis.from_scale(Vector3(-1,1,1))
		else:
			if DisplayServer.get_name() != "headless":
				if not cutting_edge:
					cutting_edge = StormArms.trail(self)
				cutting_edge.show()
				StormArms.draw_cut(cutting_edge,t,1.0 if style.swing%2==0 else -1.0,field,bob)
			grip.position = Vector3((0.42-0.4*r)*field,(-0.35+bob+0.19*r)*field,-0.57-0.23*r)
			grip.rotation_degrees = Vector3(-41-34*r,6, -4+88*r)
			free_arm.position = Vector3((-0.42+0.4*l)*field,(-0.35-bob+0.19*l)*field,-0.57-0.23*l)
			free_arm.basis = Basis.from_euler(Vector3(-0.72-0.59*l,-0.105,0.07-1.54*l))*Basis.from_scale(Vector3(-1,1,1))
		var local := free_arm.transform.affine_inverse()
		free_arm.solve(local*Vector3(-0.55*field,-0.54*field,-0.2),local*Vector3(-0.55*field,-0.54*field,0.025))
		_solve(field,r)
	if DisplayServer.get_name() != "headless":
		arcs.draw(free_arm,grip,global_position,0.0,delta)
