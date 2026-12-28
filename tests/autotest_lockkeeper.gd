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
	var hp:=p.health
	b._sluice_key(p)
	await wait(1.67)
	print("Lift ",b.rig.progress," ",b.contact)
	check(not b.blocked and b.rig.key.global_position.y>8 and p.health==hp,"LK2 raised before damage")
	await wait(.61)
	print("End ",b.rig.progress," ",b.contact," blocked ",b.blocked," hp ",hp," -> ",p.health)
	check(not b.blocked and b.contact.distance_to(start)<.1 and p.health<hp,"LK2 hit deck on time")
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
