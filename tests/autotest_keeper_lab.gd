extends "res://tests/autotest_channel_keeper.gd"
## LK19. Physics-clock measurements only. The trial owns attacks and the player owns the camera.
const CASES:=["slam","late","step","sweep","inside","post"]
var label:=""
var start:=0
var hits:=0
var solid:StaticBody3D
var damage_tick:=-1
var overlapping:=false
var practice:=false
var scan:=false
var leave:=103

func counter_test() -> bool:
	return true

func reversal() -> void:
	verify(b.channel,"Version B")
	print("LAB engine ",p.get_world_3d().direct_space_state.get_class()," fov ",p.camera.fov," hz ",Engine.physics_ticks_per_second)
	p.damaged.connect(_damage)
	var slice_scan:="--lab-scan-sweep" in OS.get_cmdline_user_args()
	scan=slice_scan or "--lab-scan" in OS.get_cmdline_user_args()
	if scan:
		await _attempt("sweep" if slice_scan else "slam")
		var deadline:=damage_tick
		verify(hits==1 and deadline>103 and overlapping,"stationary contact reference")
		var last:=-1
		for tick in range(103,deadline+1):
			leave=tick
			await _attempt("inside" if slice_scan else "step")
			if hits==0 and tick<deadline: last=tick
		print("LIMIT ",last," deadline ",deadline," lead ",deadline-last)
		verify(last>=103 and last<deadline,"positive movement window")
		return
	var selected:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lab-practice="):
			selected=arg.trim_prefix("--lab-practice=")
			practice=true
	if practice:
		if selected not in CASES:
			verify(false,"choose slam, late, step, sweep, inside or post")
			return
		while is_inside_tree():
			await _attempt(selected)
			await ticks(120)
	else:
		for scenario in CASES:
			await _attempt(scenario)

func _post() -> void:
	# Matching mesh and collider. The original railing remains in place.
	var size:=Vector3(1.45,2.85,.8)
	solid=Scenery.block(b.get_parent_node_3d(),size,Vector3(9.45,4.025,-11.4))
	var mesh:=BoxMesh.new()
	mesh.size=size
	var bronze:=StandardMaterial3D.new()
	bronze.albedo_color=Color("9f693e")
	bronze.metallic=.55
	bronze.roughness=.42
	mesh.material=bronze
	var body:=MeshInstance3D.new()
	body.mesh=mesh
	solid.add_child(body)

func _damage(amount:float) -> void:
	if label.is_empty() or amount<=0: return
	hits+=1
	damage_tick=Engine.get_physics_frames()-start
	# Sample the actual posed key synchronously, before knockback or the next substep.
	var q:=PhysicsShapeQueryParameters3D.new()
	q.collision_mask=EnemyBase.LAYER_PLAYER
	for i in range(1,4):
		q.shape=b.probes[i].shape
		q.transform=b.rig.key.global_transform.translated_local(b.offsets[i])
		for hit in p.get_world_3d().direct_space_state.intersect_shape(q):
			if hit.collider==p: overlapping=true
	print("DAMAGE ",label," tick ",damage_tick," amount ",amount," teeth ",overlapping," target ",p.global_position," tip ",b.rig.key.to_global(Boss.Keeper.BIT))

func _attempt(scenario:String) -> void:
	seed(91027)
	var side:=scenario in ["sweep","post","inside"]
	var action:=&"move_forward" if side else &"move_left"
	if scenario=="post" and not is_instance_valid(solid): _post()
	place(Vector3(10 if side else 8.2,2.6,-9),PI*.5)
	p.camera_pitch=.17
	b.global_position=Vector3(0,-.000521,-9)
	b.velocity=Vector3.ZERO
	await ticks(30)
	b.sweep_next=side
	var before:=p.health
	label=scenario
	hits=0
	damage_tick=-1
	overlapping=false
	start=Engine.get_physics_frames()
	b._sluice_key(p)
	var release:=-1
	var post_overlap:=0
	var guard:=-1
	print("BEGIN ",scenario," clock ",start," player ",p.global_position," boss ",b.global_position," lock ",b.committed)
	for i in 245:
		if not practice and scenario in ["step","late","inside"]:
			var move_at:=118 if scenario=="late" else leave
			if i==move_at: Input.action_press(action)
			if i==move_at+24: Input.action_release(action)
		await get_tree().physics_frame
		if release<0 and b.elapsed<0:
			release=i
		if release>=0 and guard<0 and b.rig.recovery<=0 and b.recovery<=0:
			guard=i
		if scenario=="post" and release>=0:
			for j in b.probes.size():
				var check:=PhysicsShapeQueryParameters3D.new()
				check.shape=b.probes[j].shape
				check.collision_mask=EnemyBase.LAYER_WORLD
				check.transform=b.rig.key.global_transform.translated_local(b.offsets[j])
				for entry in b.get_world_3d().direct_space_state.intersect_shape(check):
					if entry.collider==solid: post_overlap+=1
	var lost:=before-p.health
	if scenario=="post": print("RETURN post overlaps ",post_overlap)
	print("RESULT ",label," hits ",hits," lost ",lost," damage_tick ",damage_tick," release ",release," guard ",guard," blocked ",b.blocked," clearance ",b.minimum_clearance," contact ",b.contact," end ",p.global_position)
	label=""
	if practice: return
	if scan:
		print("SCAN ",scenario," leave ",leave," hits ",hits," lost ",lost)
		verify(not b.blocked and hits<=1 and guard>release and release>0,"uninterrupted attack")
		if side:
			verify(p.global_position.x>float(Boss.RULES.get_meta("rail_x")) and b.minimum_clearance>0,"inside rail")
		else:
			verify(b.contact.distance_to(b.committed)<.02,"same slam aim")
		return
	var expected:=1 if scenario in ["slam","late","sweep"] else 0
	verify(hits==expected and (lost>0)==(expected==1),scenario+" damage count")
	verify(b.blocked==(scenario=="post"),scenario+" obstruction")
	verify(release>0 and guard>release,scenario+" recovered")
	if scenario=="inside":
		verify(p.global_position.x>7.5 and p.global_position.x<8.1 and b.minimum_clearance>0,"rail stopped player safely")
	if scenario=="post":
		verify(post_overlap==0,"return clear of post")
	if scenario=="slam": verify(overlapping,"direct slam tooth contact")
	if scenario=="sweep":
		verify(overlapping and b.struck.size()==1 and b.minimum_clearance>0,"single tooth contact over rail")
	if scenario=="step":
		verify(b.contact.distance_to(b.committed)<.02,"slam holds aim")
