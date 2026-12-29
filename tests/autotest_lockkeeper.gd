extends Node
const Lockkeeper=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
var failures:=0
func _ready() -> void:
	if "--practice" not in OS.get_cmdline_user_args():
		run.call_deferred()

func check(ok:bool,msg:String) -> void:
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok: failures+=1

func wait(seconds:float) -> void:
	await get_tree().create_timer(seconds).timeout

func run() -> void:
	var scene:=get_tree().current_scene
	var film:="--film" in OS.get_cmdline_user_args()
	var camera:=Camera3D.new() if film else null
	if film:
		scene.add_child(camera)
		camera.position=Vector3(13,5.5,2.7)
		camera.look_at(Vector3(4,5.4,-9))
		camera.fov=70
		camera.make_current()
	await wait(.65)
	var b:=scene.room.boss as Lockkeeper
	var p:Player=scene.player
	var start:=p.global_position
	print("Positions ",start," ",b.global_position)
	check(p.is_on_floor() and absf(start.y-2.6)<.05 and b.is_engaged,"LK1 elevated start")
	if "--live" in OS.get_cmdline_user_args():
		var before:=p.health
		await wait(12.5)
		print("Natural attack ",b.contact," vs ",start," hp ",p.health)
		check(not b.blocked and b.contact.distance_to(start)<.1 and p.health<before,"LK2 natural AI")
		p.global_position=start
		p.external_velocity=Vector3.ZERO
		p.velocity=Vector3.ZERO
		p.health=p.max_health
		for i in 250:
			if b.rig.lateral and b.elapsed<0: break
			await wait(.1)
		check(b.rig.lateral and not b.blocked and b.struck.has(p),"LK5 natural AI alternates")
		get_tree().quit(failures)
		return
	b.set_process(false)
	b.cancel_cast()
	if "--rail-check" in OS.get_cmdline_user_args():
		check_rail(b,p,0.0)
		check_rail(b,p,-2.0)
		get_tree().quit(failures)
		return
	var hp:=p.health
	b._sluice_key(p)
	await wait(1.67)
	print("Lift ",b.rig.progress," ",b.contact)
	check(not b.blocked and b.rig.key.global_position.y>8 and p.health==hp,"LK2 raised before damage")
	await wait(.61)
	print("End ",b.rig.progress," ",b.contact," blocked ",b.blocked," hp ",hp," -> ",p.health)
	check(not b.blocked and b.contact.distance_to(start)<.1 and p.health<hp,"LK2 hit deck on time")
	check(b.rig.clean_return,"LK9 slam return active")
	check_return(b.rig)
	check(not b._can_hit(start-Vector3.UP*2.6),"LK3 safe underneath")
	await wait(1.15)
	p.global_position=start
	p.velocity=Vector3.ZERO
	p.external_velocity=Vector3.ZERO
	p.health=p.max_health
	b.sweep_next=false
	if film:
		p.camera.make_current()
		await wait(.42)
	b._sluice_key(p)
	await wait(.6)
	if film:
		p.dash(Vector3.BACK,3.5,.35)
	else:
		p.global_position=start+Vector3.BACK*3
	await wait(1.8)
	check(not b.blocked and p.health==p.max_health and b.contact.distance_to(start)<.1,"LK3 sidestep")
	await wait(1)
	p.global_position=start
	p.health=p.max_health
	p.velocity=Vector3.ZERO
	p.external_velocity=Vector3.ZERO
	if film:
		camera.position=Vector3(15,10.8,-3.5)
		camera.look_at(Vector3(5,4.4,-9))
		camera.make_current()
	b._sluice_key(p)
	await wait(2.06)
	check(b.rig.lateral and p.health==p.max_health and not b.blocked,"LK5 no early hit")
	await wait(.35)
	var blade:=b.rig.key.global_basis
	check(absf(blade.y.y)<.001 and absf(blade.x.y)>.999,"LK6 flat bow and horizontal teeth")
	var tooth:=b.rig.path(.88).basis*Vector3.DOWN
	var wanted:=-1.0 if "--reverse-edge" in OS.get_cmdline_user_args() else 1.0
	check(tooth.dot(b.rig.path(.88).basis.z.cross(Vector3.UP))*wanted < -.999,"LK6 slice direction")
	await wait(.66)
	print("Arc ",b.sweep_from," to ",b.sweep_to," minimum clearance ",b.minimum_clearance," blocked ",b.blocked," hp ",p.health)
	check(not b.blocked and b.sweep_from.z<start.z and b.sweep_to.z>start.z,"LK5 left to right")
	check(b.minimum_clearance>.2 and b.minimum_clearance<.3,"LK5 clears rail")
	check(p.health<hp and b.struck.size()==1,"LK5 teeth connect once")
	check(b.rig.clean_return,"LK9 slice return active")
	check_return(b.rig)
	var after:=p.health
	await wait(1.04)
	check(p.health==after,"LK5 no return hit")
	check(b.rig.key.basis.y.y>.9,"LK6 recovers upright")
	p.global_position=start
	p.external_velocity=Vector3.ZERO
	p.velocity=Vector3.ZERO
	p.health=p.max_health
	if film:
		get_tree().quit(failures)
		return
	b.sweep_next=true
	b._sluice_key(p)
	await wait(1.6)
	p.global_position=start+Vector3.RIGHT*3
	await wait(1.53)
	check(p.health==p.max_health and b.struck.is_empty() and not b.blocked,"LK5 outside sweep")
	await wait(1)
	p.global_position=start
	var wall:=Scenery.block(scene,Vector3(.4,15,5),Vector3(6,7,-9))
	b._sluice_key(p)
	await wait(2.4)
	check(b.blocked and p.health==p.max_health,"LK3 stops on tall obstruction")
	b.sweep_next=true
	b._sluice_key(p)
	await wait(3.2)
	check(b.blocked and b.struck.is_empty() and p.health==p.max_health,"LK5 wall blocks sweep")
	wall.queue_free()
	await wait(1)
	b._sluice_key(p)
	await wait(.45)
	b.stunned_left=1
	await wait(.15)
	check(b.elapsed<0 and not b.rig.held,"LK3 stunned")
	b.stunned_left=0
	b.cancel_cast()
	await wait(1.2)
	p.global_position=Vector3(0,.1,-3)
	await wait(.25)
	b._sluice_key(p)
	await wait(2.35)
	check(not b.rig.gallery and not b.blocked and p.health<p.max_health,"LK3 lower channel sweep")
	print("Lockkeeper failures ",failures)
	get_tree().quit(failures)

func check_return(source:Lockkeeper.Keeper) -> void:
	var rig:=Lockkeeper.Keeper.new()
	rig.build()
	rig.gallery=true
	rig.lateral=source.lateral
	rig.destination=source.destination
	rig.handle_height=source.handle_height
	rig.half_arc=source.half_arc
	rig.extension=source.extension
	rig.pose_at(1)
	var peak:=0.0
	var worst_jump:=0.0
	var lowest:=INF
	var rail:=float(Lockkeeper.RULES.get_meta("rail_x"))
	var deck:=float(Lockkeeper.RULES.get_meta("deck_height"))
	var prior:=rig.key.transform*rig.BIT
	var previous_turn:=rig.trunk.rotation.y
	var turns_back:=false
	var attached:=true
	for i in 121:
		rig._recover_gallery(i/120.0)
		var tip:=rig.key.transform*rig.BIT
		worst_jump=maxf(worst_jump,prior.distance_to(tip))
		peak=maxf(peak,rig.key.position.y)
		if -tip.z>=rail: lowest=minf(lowest,tip.y)
		turns_back=turns_back or rig.trunk.rotation.y<previous_turn-.0001
		for hand in 2:
			var grip:=Vector3.BACK*(.52 if hand==0 else -.85)
			attached=attached and rig.hands[hand].position.is_equal_approx(rig.key.transform*grip)
		prior=tip
		previous_turn=rig.trunk.rotation.y
	check(attached,"LK9 both hands on shaft")
	check(peak<8 and not turns_back,"LK9 no second wind-up")
	check(worst_jump<.36 and lowest>=deck-.001,"LK9 continuous pull clear of deck")
	check(rig.key.transform.is_equal_approx(rig.path(0)),"LK9 back to guard")
	print("Return peak ",peak," max step ",worst_jump," min deck ",lowest)
	rig.free()

func check_rail(b:Lockkeeper,p:Player,origin_x:float) -> void:
	b.global_position.x=origin_x
	for x in [8.01,8.1,8.2,8.4,8.6,8.8,9.0,9.2,9.4,9.6,10.0]:
		if x-origin_x<8.1: continue
		p.global_position=Vector3(x,2.6,-9)
		b.sweep_next=false
		b._sluice_key(p)
		var rig:=b.rig
		var prev:=rig.key.global_transform
		var stretch:=0.0
		var worst:=0
		check(b.elapsed==0 and not rig.lateral and rig.gallery,"LK12 committed")
		var first:=-1
		for i in 961:
			if i<=480: rig.pose_at(i/480.0)
			else: rig._recover_gallery((i-480)/480.0)
			if i==480: check(rig.key.to_global(rig.BIT).distance_to(b.committed)<.001,"LK12 exact impact")
			var current:=rig.key.global_transform
			if b._obstructed(prev,current) or b._arms_blocked():
				first=i
				break
			for side in 2:
				if rig.upper[side].scale.y>stretch: worst=i
				stretch=maxf(stretch,rig.upper[side].scale.y)
			prev=current
		print("RAIL ",origin_x," to ",x," first ",first," contact ",b.contact," stretch ",stretch," at ",worst)
		check(first<0,"LK12 path")
		b.cancel_cast()
		rig.cancel_tells()
