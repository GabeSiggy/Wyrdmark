extends Node3D
## Local presentation only. The world rig still owns animation, effects and gameplay sockets.
var actor: ClassModel
var grip := Node3D.new()
var staff := false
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
const Relics := preload("res://scripts/models/forged_swords.gd")
const Wake := preload("res://scripts/models/marrow_wake.gd")
var wake: Wake
var sword_rest := 1.0
var marrow_rest := 1.0
var marrow_roll := PI-.44
var marrow_blade: Node3D
var marrow_bind: Basis
var relic_id := -1
var relic_light: ShaderMaterial
const RelicFX := preload("res://scripts/player/relic_fx.gd")
var effects: RelicFX
var pistol_light: ShaderMaterial
var study := "--armory" in OS.get_cmdline_user_args()
var paired := false
var kick := 0.0
var cast_light: OmniLight3D
const Flourish := preload("res://scripts/player/cast_flourish.gd")
var flourish: Flourish
var contact_fx: Flourish
var flash_left := 0.0
var flash_length := 0.0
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
	if study:
		relic_id = Relics.selection()
	if relic_id<0:
		relic_id = rig.relic_index
	if relic_id>=0 and (not rig.host is Player or not Relics.fits(relic_id,(rig.host as Player).class_id)):
		relic_id = -1
	if relic_id>=0:
		study = true
	var captain := rig.host is Player and (rig.host as Player).class_id==&"wreck_captain"
	var item := rig.find_child("weapon_*", true, false) as MeshInstance3D
	var paired_blade := rig.officer.blade if rig.officer else null
	if paired_blade:
		item = paired_blade
	if item == null:
		return
	# Compress the entire assembly about the lens, keeping its apparent size.
	scale = Vector3.ONE * 0.15
	add_child(grip)
	if rig.host is Player:
		(rig.host as Player).combat.ability_used.connect(_flash)
		(rig.host as Player).combat.dealt_damage.connect(_contact)
	if ("--cast-gestures" in OS.get_cmdline_user_args() or relic_id>=0 or captain) and rig.host is Player:
		gesture = Gesture.new()
		(rig.host as Player).combat.ability_used.connect(_release_gesture)
	if item.name == &"weapon_barrow_knight" and rig.host is Player and (rig.host as Player).class_id == &"barrow_knight":
		knight = KnightMotion.new()
		(rig.host as Player).combat.dealt_damage.connect(_on_damage)
		for flag in OS.get_cmdline_user_args():
			if flag in ["--heavy=hammer","--heavy=axe","--heavy=glaive","--heavy=sword","--heavy=moon","--heavy=thorn"]:
				heavy = flag.get_slice("=",1)
		if relic_id>=0 and Relics.family_of(relic_id)!=4:
			knight.wide = true
			heavy = Relics.FAMILIES[Relics.family_of(relic_id)]
			# Let the long working end lean away from the shoulder at rest.
			# The same axis is used for recovery and the next windup.
			knight.guard_axis = Vector3(0.33,0.72,-0.61).normalized()
			if relic_id==Relics.MARROW:
				knight.guard_axis = Vector3(.31,.66,-.66).normalized()
			elif Relics.is_due(relic_id):
				knight.guard_axis = Vector3(.32,.86,-.49).normalized()
			elif Relics.is_king(relic_id):
				knight.guard_axis = Vector3(.22,.98,-.12).normalized()
			elif relic_id in [Relics.LOOKS[&"sunshard"],Relics.LOOKS[&"ember_sentence"]]:
				knight.guard_axis = Vector3(.13,.97,-.21).normalized()
			elif heavy=="glaive":
				knight.guard_axis = Vector3(0.37,0.65,-0.66).normalized()
			elif heavy=="hammer":
				knight.guard_axis = Vector3(0.27,0.79,-0.54).normalized()
		else:
			relic_id = -1
		if heavy.is_empty():
			_equip(_part(KnightArms.new().sword(study)))
		else:
			_equip(_part(Relics.new().forge(relic_id) if relic_id>=0 else Armory.new().heavy(heavy)))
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
	if captain and paired_blade:
		paired = true
		tracer = HandArcs.new()
		add_child(tracer)
		if gesture:
			gesture.paired = true
		_equip(_part(Relics.new().forge(relic_id) if relic_id>=0 else Armory.new().rapier()))
		free_arm = ViewArm.new()
		free_arm.style = &"wreck_captain"
		add_child(free_arm)
		var pistol := Relics.new().forge(relic_id,true) if relic_id>=0 else Armory.new().pistol()
		if relic_id>=0:
			pistol_light = pistol.surface_get_material(pistol.get_surface_count()-1) as ShaderMaterial
		free_arm.equip(_part(pistol))
		(rig.host as Player).combat.ability_used.connect(_on_use)
		return
	if study and rig.host is Player and (rig.host as Player).class_id in [&"ogham_seer",&"grief_binder"]:
		staff = true
		_equip(_part(Relics.new().forge(relic_id) if relic_id>=0 else Armory.new().relic((rig.host as Player).class_id == &"grief_binder")))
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
	if paired_blade:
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
		if relic_id>=0 and (Relics.family_of(relic_id)==4 or relic_id==Relics.LANTHORN):
			tool.queue_free()
			tool = _part(Relics.new().forge(relic_id))
		elif study and not storm.focus.is_empty():
			tool.queue_free()
			tool = _part(Armory.new().staff())
			tool.set_surface_override_material(tool.mesh.get_surface_count()-1,storm.focus[0])
		_equip(tool)
		free_arm = ViewArm.new()
		free_arm.style = &"stormcaller"
		add_child(free_arm)
		free_arm.hide()
		arcs = HandArcs.new()
		add_child(arcs)
		return
	_equip(tool)


func _equip(item: Node3D) -> void:
	if relic_id>=0 and item is MeshInstance3D and item.mesh.resource_name==Relics.NAMES[relic_id]:
		relic_light = item.mesh.surface_get_material(item.mesh.get_surface_count()-1) as ShaderMaterial
		if (relic_id in [Relics.MARROW,Relics.EMBER,Relics.SUN] or Relics.study_axe(relic_id)) and DisplayServer.get_name()!="headless":
			wake = Wake.new()
			Relics.configure_wake(wake,relic_id)
			add_child(wake)
		if Relics.is_due(relic_id):
			item.rotate_y(PI-.36)
			effects = preload("res://scripts/models/grave_effect.gd").new(relic_id)
		elif Relics.is_king(relic_id):
			effects = preload("res://scripts/models/king_effect.gd").new(relic_id)
		else:
			effects = RelicFX.new(relic_id)
		add_child(effects)
		(actor.host as Player).combat.dealt_damage.connect(effects.impact)
	arm = ViewArm.new()
	# The Captain and Binder borrow other classes' world skeletons.
	arm.style = (actor.host as Player).class_id if actor.host is Player else actor.player_class
	grip.add_child(arm)
	arm.equip(item)
	if relic_id==Relics.MARROW:
		marrow_blade=item
		marrow_bind=item.basis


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
	if visible and paired and ability.id in AbilityData.PISTOL_SHOTS:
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


func _contact(hit: HitInfo, target: EnemyBase) -> void:
	if hit.amount<=0 or not is_visible_in_tree() or not is_instance_valid(target):
		return
	if not Flourish.PATTERNS.has(hit.ability_id) or HitLook.style()!=HitLook.Style.TODAY:
		return
	if contact_fx and contact_fx.is_processing():
		return
	if not contact_fx:
		contact_fx = Flourish.new()
		add_child(contact_fx)
	contact_fx.land(hit.ability_id,target.center(),hit.is_crit)


func _flash(ability: AbilityData) -> void:
	if not is_visible_in_tree() or (actor.host as Player).is_dead:
		return
	if not Flourish.PATTERNS.has(ability.id):
		return
	var source: Node3D = grip
	var point := Vector3(0,.21,.08)
	var color: Color = Flourish.PATTERNS[ability.id][4]
	var duration := .32
	if paired:
		if ability.id in AbilityData.PISTOL_SHOTS:
			source = free_arm
			point = Vector3(0,.127,-.319)
			duration = .17
		elif ability.id in Gesture.ORDERS:
			duration = .62
		else:
			duration = .21
	elif storm or (actor.host as Player).class_id==&"ogham_seer":
		var palm := ability.id not in storm.STAFF if storm else ability.id in Gesture.SEER_HAND
		if palm and free_arm:
			source = free_arm
			point = Vector3(-.102,.03,.018)
		else:
			point = Vector3.UP*(.72 if storm else .69)
	elif not knight:
		return
	elif knight.CUTS.has(ability.id):
		duration = .24
	if not cast_light:
		cast_light = OmniLight3D.new()
		cast_light.omni_range = .15
		cast_light.light_indirect_energy = 0
		source.add_child(cast_light)
	elif cast_light.get_parent()!=source:
		cast_light.reparent(source,false)
	cast_light.position = point
	cast_light.light_color = color
	cast_light.light_energy = 0
	flash_length = duration
	flash_left = duration
	if not flourish:
		flourish = Flourish.new()
		add_child(flourish)
	flourish.start(cast_light,(actor.host as Player).class_id,ability.id)


func _process(_delta: float) -> void:
	if cast_light and flash_left>0:
		flash_left = maxf(0,flash_left-_delta)
		if not is_visible_in_tree() or not is_instance_valid(actor) or (actor.host as Player).is_dead:
			flash_left = 0
		cast_light.visible = flash_left>0
		var phase := 1.0-flash_left/flash_length
		flourish.phase = phase
		cast_light.light_energy = .32*smoothstep(0,.12,phase)*(1.0-smoothstep(.12,1.0,phase))
	if not is_visible_in_tree() or not is_instance_valid(actor):
		if effects:
			effects.reset_fx()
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
		if effects:
			effects.reset_fx()
		if tracer:
			tracer.clear_strike()
		if arcs and arcs.visible:
			arcs.clear_strike()
		gesture.reset()
		return
	var field := tan(deg_to_rad(Settings.eye_fov * 0.5)) / tan(deg_to_rad(35.0))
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
		if relic_id==Relics.MARROW:
			marrow_rest = move_toward(marrow_rest,smoothstep(.68,1.16,actor.weapon.since_swing),_delta*5.0)
			var settle := smoothstep(0.,1.,marrow_rest)
			grip.position += Vector3(.025,-.185*field,-.045)*settle
		elif relic_id in [Relics.LOOKS[&"sunshard"],Relics.LOOKS[&"ember_sentence"]]:
			sword_rest = move_toward(sword_rest,smoothstep(.68,1.16,actor.weapon.since_swing),_delta*6.0)
			var carry := Vector3(.104*field,.015*field,-.145) if relic_id==Relics.SUN else Vector3(.16*field,-.036*field,-.105)
			grip.position += carry*smoothstep(0.,1.,sword_rest)
		elif wake and wake.soul:
			sword_rest = move_toward(sword_rest,smoothstep(.68,1.16,actor.weapon.since_swing),_delta*6.)
			grip.position += Vector3(.11*field,-.31*field,-.47)*smoothstep(0.,1.,sword_rest)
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
		if effects:
			var cut := gesture.released and knight.CUTS.has(gesture.spell)
			var tip := Vector3.UP*(1.45 if heavy=="sword" else 1.13)
			if knight.hammer:
				tip = Armory.hammer_face(knight.CUTS[gesture.spell] if cut else knight.move)
			elif relic_id==Relics.MARROW:
				# Local +X is the sharpened side. Roll around the haft without
				# twisting the IK poles, and keep the trail on that same edge.
				var lead: Vector3 = [Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN][knight.move]
				var local_lead := grip.basis.inverse()*lead
				var target_roll := atan2(-local_lead.z,local_lead.x)
				var rest := smoothstep(.03,.51,knight.drive)
				target_roll = lerp_angle(PI-.44,target_roll,rest)
				marrow_roll += clampf(angle_difference(marrow_roll,target_roll),-24.*_delta,24.*_delta)
				var roll := Basis(Vector3.UP,marrow_roll)
				marrow_blade.basis = marrow_bind*roll
				tip = roll*Relics.Marrow.TIP
			elif relic_id in [Relics.EMBER,Relics.SUN]:
				tip = Vector3.UP*1.76
			elif relic_id==8:
				tip = Vector3(-0.62,1.03,0)
			elif heavy=="axe":
				tip = Vector3(0.29,1.04,0)
			elif heavy=="glaive":
				tip = Vector3.UP*1.68
			_echo(_delta,tip,knight.drive>0.1 or (cut and gesture.elapsed<0.55),maxf(knight.drive,knight.recoil))
		if impact_nod:
			(get_parent() as Camera3D).v_offset = -0.003*sin(PI*knight.recoil)
		return
	var beat := clampf(actor.weapon.since_swing / 0.54, 0.0, 1.0)
	var arc := sin(PI * beat)
	if paired and gesture.rallying():
		arc = 0.0
	var side := -1.0 if actor.current_pose == &"swing_b" else 1.0
	grip.position = Vector3(0.43 * field - arc * 0.28, -0.39 * field + arc * 0.25, -0.48 - arc * 0.25)
	var turn := 10.0 if staff else 54.0
	grip.rotation_degrees = Vector3((-43 if staff else -38) - 32 * arc, -12, -5 + side * turn * arc)
	if storm:
		storm.pose(grip,free_arm,(actor.host as Player).combat,field,_delta)
		_shoulder_carry(field,_delta,storm.thrust)
		_solve(field,storm.thrust)
		if effects:
			_echo(_delta,Vector3.UP*0.72,storm.thrust>0.15,maxf(storm.lift,storm.thrust))
		if DisplayServer.get_name() != "headless":
			arcs.draw(free_arm,grip,global_position,storm.lift,_delta,storm)
		return
	if study and staff and actor.host is Player and (actor.host as Player).class_id in [&"ogham_seer",&"grief_binder"]:
		arc = _relic_pose(field,_delta)
	_shoulder_carry(field,_delta,arc)
	if gesture:
		gesture.pose(grip,(actor.host as Player).combat,field,_delta)
	_solve(field,arc)
	if effects:
		_echo(_delta,Vector3.UP*(1.12 if paired else 0.69),arc>0.12 or (gesture.released and gesture.elapsed<0.23),arc)
		if pistol_light:
			pistol_light.set_shader_parameter("charge",kick)
	if tracer:
		if not paired:
			gesture.seer_pose(free_arm,field)
		tracer.draw_trace(free_arm,grip,global_position,_delta)
	if arcs and DisplayServer.get_name()!="headless":
		arcs.draw_relic(grip,global_position,(actor.host as Player).class_id==&"grief_binder",_delta)


func _echo(delta: float, tip: Vector3, moving: bool, charge: float) -> void:
	var trail := grip.transform*tip
	if wake and (wake.soul or wake.grave):
		var mount := global_transform.affine_inverse()*(arm.socket.get_child(0) as Node3D).global_transform
		trail = mount*wake.tip_anchor
		wake.step(delta,mount,moving,effects.flash,relic_light)
	effects.step(delta,trail,moving)
	if wake and not (wake.soul or wake.grave):
		var pose := grip.transform
		if relic_id==Relics.MARROW:
			pose *= Transform3D(Basis(Vector3.UP,marrow_roll),Vector3.ZERO)
		wake.step(delta,pose,moving,effects.flash,relic_light)
	relic_light.set_shader_parameter("charge",maxf(charge,effects.flash))
