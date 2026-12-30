extends Senan
## Offline trial. The live encounter still uses Senan and his imported model.
const Keeper = preload("res://scripts/models/lockkeeper/keeper.gd")
const RULES = preload("res://data/dungeons/salt_court/bosses/lockkeeper.tres")
var channel := "--channel-keeper" in OS.get_cmdline_user_args()
var tide:ChannelTide
const ChannelTide = preload("res://scripts/models/lockkeeper/channel_tide.gd")
var rig:Keeper
var elapsed := -1.0
var recovery := 0.0
var blocked := false
var contact := Vector3.ZERO
var committed := Vector3.ZERO
var probes:Array[PhysicsShapeQueryParameters3D]=[]
var offsets:Array[Vector3]=[]
var facing := Basis.IDENTITY
var limb_query := PhysicsShapeQueryParameters3D.new()
var step_time := 0.0
var sweep_next := false
var struck := {}
var minimum_clearance := INF
var sweep_from := Vector3.ZERO
var sweep_to := Vector3.ZERO

# The trial builds its stairs after entering the tree. Bake once the room is complete.
func _trial_navigation() -> void:
	if is_inside_tree() and not is_puppet() and not WalkMap.of(self):
		WalkMap.make(get_parent_node_3d())

func _make_model() -> CharacterModel:
	rig = Keeper.new()
	rig.channel=channel
	if channel:
		if "--keeper-nav" in OS.get_cmdline_user_args():
			_trial_navigation.call_deferred()
		tide=ChannelTide.new()
		add_child(tide)
	# The shaft, three teeth, and the outer envelope of the ring handle.
	_probe(Vector3(0,0,-2.73),Vector3(.64,.64,7.65))
	for i in 3:
		_probe(Vector3(0,-.65,-5-.65*i),Vector3(.48,1.30,.53))
	_probe(Vector3(0,0,1.98),Vector3(.27,2.05,2.05))
	var limb := SphereShape3D.new()
	limb.radius=.46
	limb_query.shape=limb
	limb_query.collision_mask=LAYER_WORLD
	return rig.build()

func _probe(center_point:Vector3,size:Vector3) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size=size
	q.shape=shape
	q.collision_mask=LAYER_WORLD
	probes.append(q)
	offsets.append(center_point)

func _above(point:Vector3) -> bool:
	return get_parent_node_3d().to_local(point).y >= float(RULES.get_meta("deck_height"))-.18

func half_at(place:Vector3) -> SluiceHalf:
	# A pull from the channel must not drag someone through the solid guard.
	return null if _above(place) else super.half_at(place)

func desired_velocity() -> Vector3:
	if elapsed>=0 or recovery>0: return Vector3.ZERO
	var target:=attack_target()
	if is_engaged and target and _above(target.global_position) and not is_casting() and stunned_left<=0:
		var goal:=target.global_position
		var dist:=float(RULES.get_meta("stand_off"))
		if channel:
			# The gallery ends at the stairs. Stop following small lateral feints.
			var room:=get_parent_node_3d()
			var mark:=room.to_local(goal)
			var gap:=mark.x-float(RULES.get_meta("rail_x"))
			var station:=room.to_local(global_position)
			var stand:=lerpf(8.2,dist,smoothstep(.7,2.5,gap))
			mark.x=clampf(mark.x-stand,-.25,3.25)
			if absf(mark.z-station.z)<.25: mark.z=station.z
			mark.z=clampf(mark.z,-9.0,4.0)
			var travel:=(room.to_global(mark)-global_position).slide(Vector3.UP)
			if travel.length()<.08: return Vector3.ZERO
			return travel.limit_length(1)*move_speed
		goal.x=minf(goal.x-dist,float(RULES.get_meta("rail_x"))-body_radius-.35)
		var delta_pos:=(goal-global_position).slide(Vector3.UP)
		return delta_pos.limit_length(1)*move_speed
	if channel and target and is_engaged and not _above(target.global_position):
		# Hold the wet bank when a player is within melee reach. Outside
		# reach the tank can still lead him all the way to a pressure plate.
		if _flat(target.global_position,global_position)<=f("reach"):
			return Vector3.ZERO
	return super.desired_velocity()

func melee(dt:float,p:Player,damage:float,interval:float=2.0) -> void:
	if elapsed>=0 or recovery>0: return
	var point:=aim_target(p).global_position
	if _above(point):
		if not is_casting(): face_toward(point)
		return
	super.melee(dt,p,damage,interval)

func _sluice_key(p:Player) -> void:
	var goal:=aim_target(p).global_position
	var high:=_above(goal)
	var distance:=_flat(goal,global_position)
	if high and (distance>f("key_range") or distance<8.1):
		timers[&"key"]=.45
		return
	face_toward(goal)
	facing=global_basis
	rig.gallery=high
	rig.lateral=high and sweep_next
	if high:
		sweep_next=not sweep_next
	struck.clear()
	minimum_clearance=INF
	if rig.lateral:
		rig.half_arc=deg_to_rad(float(RULES.get_meta("sweep_degrees"))*.5)
		var top:=float(RULES.get_meta("deck_height"))+float(RULES.get_meta("rail_height"))
		rig.handle_height=top+float(RULES.get_meta("clearance"))+Keeper.COLLAR_RADIUS-get_parent_node_3d().to_local(global_position).y
		var room:=get_parent_node_3d()
		var forward_local:=(room.to_local(goal)-room.to_local(global_position)).slide(Vector3.UP).normalized()
		rig.north_angle=atan2(-forward_local.z,forward_local.x)
		rig.north_space=SluiceHalf.LONG*.5+room.to_local(global_position).z
		rig.extension=clampf(distance-5.61,3.65,5.05)
	if high:
		goal.y=get_parent_node_3d().global_position.y+float(RULES.get_meta("deck_height"))
		rig.destination=to_local(goal)
	if channel and high and not rig.lateral:
		# Steepen the descent over the near edge without offsetting the hit.
		var gap:=get_parent_node_3d().to_local(goal).x-float(RULES.get_meta("rail_x"))
		rig.rail_weight=1.0-smoothstep(.7,2.35,gap)
		rig.contact_yaw=.31*(1-rig.rail_weight)
		# Reserve the outside half of the rail plus 9 cm for the moving teeth.
		var steep:=-atan2(float(RULES.get_meta("rail_height")),maxf(.24,gap-.19))
		rig.contact_pitch=lerpf(steep,-.48,smoothstep(1.7,2.35,gap))
	committed=goal
	elapsed=0
	blocked=false
	start_cast("Gallery Sweep" if rig.lateral else "Sluice Key",f("key_cast"),false,Callable())
	var tell:={"seconds":f("key_cast"), "gallery":high,
		"lateral":rig.lateral, "destination":rig.destination, "height":rig.handle_height,
		"arc":rig.half_arc, "extension":rig.extension, "edge":rig.edge_sign,
		"travel":float(RULES.get_meta("sweep_seconds"))}
	if channel and high:
		tell["guard"]=rig.raised_guard
		if rig.lateral:
			tell["north_angle"]=rig.north_angle
			tell["north_space"]=rig.north_space
		else:
			tell["pitch"]=rig.contact_pitch
			tell["yaw"]=rig.contact_yaw
			tell["weight"]=rig.rail_weight
	pose_tell(&"windup_key",tell)
	rig.pose_at(0)

func _pull_the_plug() -> void:
	if elapsed>=0 or recovery>0:
		timers[&"plug"]=.5
		return
	super._pull_the_plug()

func _grate_hit(caught:Array[Player]) -> void:
	if not channel:
		super._grate_hit(caught)
		return
	if is_dead or not is_engaged: return
	# The inherited test treats every null half as grate, including the balcony.
	for m in Party.members(get_tree()):
		if m.is_dead or (m not in caught and (_above(m.global_position) or super.half_at(m.global_position)!=null)):
			continue
		Fx.spray(get_parent(),m.global_position+Vector3.UP*.5,Fx.WATER_COLOR,30,9.0)
		m.take_damage(dmg(f("plug_damage")),&"water","Pull the Plug")

func _caught_himself() -> void:
	super._caught_himself()
	if channel:
		tide.rebound(global_position,get_parent_node_3d())
		_wash_survivors()

func _physics_process(dt:float) -> void:
	super._physics_process(dt)
	if channel and elapsed<0 and recovery<=0 and rig.recovery<=0 and not is_puppet():
		# Bring the guard up on approach, never teleport it at commitment.
		var target:=attack_target() if is_engaged and not is_dead else null
		var raise_by:=0.0
		if target and _above(target.global_position):
			var at:=get_parent_node_3d().to_local(target.global_position)
			var station_x:=get_parent_node_3d().to_local(global_position).x
			raise_by=maxf(smoothstep(.2,1.4,station_x),smoothstep(9.3,11.0,-at.z))
		rig.raised_guard=move_toward(rig.raised_guard,raise_by,dt*2.5)
	if channel:
		var drawing:=not is_dead and is_engaged and cast_name=="Pull the Plug" and is_casting()
		tide.show_draw(halves,1.0-cast_remaining/maxf(.01,cast_total) if drawing else -1.0,f("high_water"))
	recovery=maxf(0,recovery-dt)
	if elapsed<0:
		if not is_dead and velocity.slide(Vector3.UP).length()>.5:
			step_time+=dt
			if step_time>1.01:
				step_time=0
				var foot:=to_global(Vector3(1 if sin(rig._walk)>0 else -1,.15,0))
				if WaterZone.any_contains(get_tree(),global_position):
					Fx.spray(get_parent(),foot,Color("80bac5"),18,3.4)
					Fx.ring(get_parent(),foot,Color("9de1ec"),2.1)
		return
	if is_dead or not is_engaged or stunned_left>0 or not rig.held:
		elapsed=-1
		Net.send_tell(self, &"cancel_key", {})
		rig.cancel_tells()
		return
	global_basis=facing
	var old:=rig.progress
	elapsed+=dt
	var phase := rig.key_phase(elapsed, f("key_cast"), float(RULES.get_meta("sweep_seconds")))
	if old<.25 and phase>=.25:
		var foot:=to_global(Vector3(1,.22,-.6))
		Fx.spray(get_parent(),foot,Color("87bfcb"),26,4)
		Fx.ring(get_parent(),foot,Color("93d6dc"),2.4)
	if old<.57 and phase>=.57:
		Fx.spray(get_parent(),rig.key.to_global(Vector3.FORWARD*5),Color("a9dfed"),16,1.7)
	# Subdivide the rotation too. A linear cast alone can miss the tip of an arc.
	var steps:=maxi(1,ceili((phase-old)*480))
	var prev:=rig.key.global_transform
	for i in steps:
		var t:=lerpf(old,phase,float(i+1)/steps)
		var next:=global_transform*rig.path(t)
		if _obstructed(prev,next):
			blocked=true
			_release()
			return
		var safe:=rig.progress
		rig.pose_at(t)
		if _arms_blocked():
			rig.pose_at(safe)
			blocked=true
			_release()
			return
		if rig.lateral and t>=Keeper.DRAW:
			if safe<Keeper.DRAW: sweep_from=next*Keeper.BIT
			sweep_to=next*Keeper.BIT
			var top:=float(RULES.get_meta("deck_height"))+float(RULES.get_meta("rail_height"))
			minimum_clearance=minf(minimum_clearance,get_parent_node_3d().to_local(next.origin).y-Keeper.COLLAR_RADIUS-top)
			_sweep_contact()
		prev=next
	if phase>=1:
		contact=rig.key.to_global(Keeper.BIT)
		_release()

# Reuse the three tooth shapes at each rotational substep. At 84 degrees
# over 120 substeps, even the outer tooth moves less than a player radius.
func _sweep_contact() -> void:
	for i in range(1,4):
		var q:=probes[i]
		q.collision_mask=LAYER_PLAYER
		var hits:=get_world_3d().direct_space_state.intersect_shape(q)
		q.collision_mask=LAYER_WORLD
		for entry in hits:
			var member:=entry.collider as Player
			if not member or member.is_dead or struck.has(member) or not _above(member.global_position):
				continue
			struck[member]=true
			member.take_damage(dmg(f("key_damage")),&"physical","Gallery Sweep")
			member.knockback(global_position,7)
			Fx.spray(get_parent(),q.transform.origin,Color("ffbf70"),16,4,true)

func _arms_blocked() -> bool:
	# Sweep along both bones up to the wrist. Core locomotion still uses
	# EnemyBase's capsule, so no moving limb collider can fling a player.
	var space:=get_world_3d().direct_space_state
	for i in 2:
		var points:=[rig.upper[i].global_position,rig.lower[i].global_position,rig.hands[i].global_position]
		for j in 2:
			limb_query.transform=Transform3D(Basis.IDENTITY,points[j])
			limb_query.motion=points[j+1]-points[j]
			var result:=space.cast_motion(limb_query)
			if result.size()>0 and result[0]<1.0:
				contact=points[j]+limb_query.motion*result[0]
				return true
	return false

func _obstructed(a:Transform3D,b:Transform3D) -> bool:
	var space:=get_world_3d().direct_space_state
	for i in probes.size():
		var q:=probes[i]
		q.transform=a.translated_local(offsets[i])
		q.motion=b*offsets[i]-q.transform.origin
		var result:=space.cast_motion(q)
		var end:=b.translated_local(offsets[i])
		q.motion=Vector3.ZERO
		q.transform=end
		if (result.size()>0 and result[0]<.9999) or not space.intersect_shape(q,1).is_empty():
			contact=space.get_rest_info(q).get("point",end.origin)
			return true
	return false

func _can_hit(at:Vector3) -> bool:
	if blocked or _flat(at,global_position)>f("key_range"): return false
	var origin:=global_position+Vector3.UP*1.3
	if rig.gallery:
		if absf(at.y-committed.y)>float(RULES.get_meta("height_tolerance")) or _flat(at,committed)>float(RULES.get_meta("impact_radius")):
			return false
		origin=committed+Vector3.UP*.35
	else:
		if absf(at.y-global_position.y)>float(RULES.get_meta("height_tolerance")): return false
		var dir:=(at-global_position).slide(Vector3.UP).normalized()
		if forward().dot(dir)<cos(deg_to_rad(f("key_angle")*.5)): return false
	var query:=PhysicsRayQueryParameters3D.create(origin,at+Vector3.UP*.7,LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _release() -> void:
	elapsed=-1
	recovery=float(RULES.get_meta("recovery"))
	cancel_cast()
	pose_tell(&"sweep_key", {"end_phase":rig.progress})
	if rig.lateral and not blocked:
		return
	if rig.gallery or blocked:
		Fx.spray(get_parent(),contact,Color("ffc36a"),34,7,true)
		Fx.flash(get_parent(),contact,Color("ff943e"),3.5,5,.22)
		if not blocked:
			Fx.ring(get_parent(),contact+Vector3.UP*.05,Color("f4c184"),float(RULES.get_meta("impact_radius")))
			Fx.spray(get_parent(),contact,Color("897565"),17,4,true)
	else:
		ArtSlot.effect(get_parent(),"key_sweep",global_position,global_rotation.y)
	for member in party():
		if _can_hit(member.global_position):
			member.take_damage(dmg(f("key_damage")),&"physical","Sluice Key")
			member.knockback(global_position,7)

func _on_reset() -> void:
	sent_brute=false
	release_index=-1
	if elapsed >= 0:
		Net.send_tell(self, &"cancel_key", {})
	sweep_next=false
	struck.clear()
	elapsed=-1
	recovery=0
	rig.cancel_tells()
	super._on_reset()

const THRALL:=preload("res://data/dungeons/salt_court/lockkeeper/drowned_thrall.tres")
var release_index:=-1
var outlet_side:=0

func _boss_tick(delta:float,p:Player) -> void:
	super._boss_tick(delta,p)
	if not channel or stunned_left>0 or not is_engaged or is_dead: return
	var lead:=float(timers[&"plug"])
	_guard_pack()
	if lead>float(THRALL.get_meta("warning_lead")):
		sent_brute=false
		release_index=-1
		return
	if lead<=0 or (cast_name=="Pull the Plug" and is_casting()): return
	var leads:Array=THRALL.get_meta("release_leads")
	if release_index<0:
		if lead<=float(leads[0]):
			release_index=leads.size()
			return
		outlet_side=-1 if halves[0].is_wet else 1
		release_index=0
		call_out("The drowned are rising at the grate!",Color("acdcd8"))
		for j in leads.size():
			var at:=_outlet(j,0)+Vector3.UP*f("high_water")
			Fx.ring(get_parent(),at,Color("badfde"),2.3,1.3)
			Fx.spray(get_parent(),at,Fx.WATER_COLOR,22,4.5)
	if not sent_brute and lead<=float(BRUTE.get_meta("lead")) and lead>float(leads[0]) and not "--no-brute" in OS.get_cmdline_user_args():
		_send_brute()
	if release_index<leads.size() and lead<=float(leads[release_index]):
		_release_group(release_index)
		_guard_pack()
		release_index+=1

func _outlet(group:int,slot:int) -> Vector3:
	var z:=-13.5 if group==0 else -6.5
	return get_parent_node_3d().to_global(Vector3(outlet_side*3.6,.08,z+[0.0,1.6,-1.6][slot]))

func _living_adds() -> Array[Enemy]:
	var result:Array[Enemy]=[]
	for node in _spawned:
		if is_instance_valid(node) and node is Enemy and not node.is_dead and not node.is_queued_for_deletion():
			result.append(node)
	return result

func _release_group(group:int) -> void:
	var cap:=int(THRALL.get_meta("caps")[clampi(Game.party_size-1,0,4)])
	var alive:=0
	for e in _living_adds():
		if e.data==THRALL: alive+=1
	var size:=ceili(cap*.5) if group==0 else floori(cap*.5)
	for slot in mini(size,cap-alive):
		var at:=_outlet(group,slot)
		if not Party.within(get_tree(),at,float(THRALL.get_meta("clearance"))).is_empty(): continue
		if _flat(global_position,at)<body_radius+THRALL.body_radius: continue
		var occupied:=false
		for other in _living_adds():
			if _flat(other.global_position,at)<other.body_radius+THRALL.body_radius: occupied=true
		if occupied: continue
		var e:=spawn_add(THRALL,at)
		# Spread the rush without obstructing Senan.
		e.collision_mask |= LAYER_ENEMY
		e.add_collision_exception_with(self)
		Fx.spray(get_parent(),at+Vector3.UP*f("high_water"),Fx.WATER_COLOR,18,5.2)
		e.model.position.y=-e.body_height
		e.create_tween().tween_property(e.model,"position:y",0.0,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _wash_survivors() -> void:
	for e in _living_adds():
		var sink:=_grate_near(e.global_position)
		sink.y=get_parent_node_3d().global_position.y
		var duration:=float(THRALL.get_meta("wash_seconds"))
		# Deliver before tree exit sends the regular reliable despawn.
		Net.send_tell(self,&"undertow",{"add":e.net_id,"sink":sink,"duration":duration})
		e.cancel_cast()
		rig.carry(e,sink,duration)
		_spawned.erase(e)
		e._fade()

const BRUTE:=preload("res://data/dungeons/salt_court/lockkeeper/drowned_brute.tres")
var brute:Enemy
var sent_brute:=false
var guarded:Array[Enemy]=[]

func _send_brute() -> void:
	sent_brute=true
	if is_instance_valid(brute) and not brute.is_dead: return
	var outlets:=[-2.5,-10.0,2.5]
	if outlet_side>0 and "--keeper-nav" in OS.get_cmdline_user_args() and "--keeper-north" in OS.get_cmdline_user_args():
		outlets.push_front(float(BRUTE.get_meta("north_z")))
	for z in outlets:
		var at:=get_parent_node_3d().to_global(Vector3(outlet_side*4.8,.1,z))
		if _flat(at,global_position)<body_radius+BRUTE.body_radius: continue
		if not Party.within(get_tree(),at,float(BRUTE.get_meta("clearance"))).is_empty(): continue
		var busy:=false
		for e in _living_adds():
			if _flat(at,e.global_position)<BRUTE.body_radius+e.body_radius: busy=true
		if busy: continue
		brute=spawn_add(BRUTE,at)
		brute.collision_mask|=LAYER_ENEMY
		brute.add_collision_exception_with(self)
		brute.died.connect(_brute_down,CONNECT_ONE_SHOT)
		brute.model.position.y=-BRUTE.body_height
		brute.create_tween().tween_property(brute.model,"position:y",0.0,.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		call_out("The Brute shields the drowned. Break his ward!",Color("ffce87"))
		return

func _guard_pack() -> void:
	if not is_instance_valid(brute) or brute.is_dead: return
	var reach:=float(BRUTE.get_meta("radius"))
	for ally in _living_adds():
		if ally.data!=THRALL: continue
		if brute.global_position.distance_to(ally.global_position)<=reach:
			if not guarded.has(ally): guarded.append(ally)
			ally.auras.apply(&"warded",float(BRUTE.get_meta("ward_refresh")))
		elif guarded.has(ally):
			ally.auras.remove(&"warded")
			guarded.erase(ally)

func _brute_down(who:EnemyBase) -> void:
	# Reset emits died without killing, and drainage fades a living body.
	var broken:=who.is_dead and who.health<=0 and is_engaged and not is_dead and stunned_left<=0
	var affected:=0
	for ally in guarded:
		if not is_instance_valid(ally) or ally.is_dead: continue
		ally.auras.remove(&"warded")
		if broken:
			ally.auras.apply(&"stunned",maxf(ally.auras.remaining(&"stunned"),float(BRUTE.get_meta("stagger"))))
			affected+=1
	guarded.clear()
	brute=null
	if affected>0: call_out("Ward broken! The drowned stagger.",Color("ffdc96"))
