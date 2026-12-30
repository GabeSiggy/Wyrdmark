extends Node
## LK13. Let the boss walk into position. Never relocate him between marks.
const Boss=preload("res://scripts/bosses/salt_court/lockkeeper.gd")
const MARKS:=[Vector2(8.02,-9),Vector2(8.2,-9),Vector2(10,-9),Vector2(11,-9),
	Vector2(13.7,-9),Vector2(13.7,-14.1),Vector2(10,-14.1),Vector2(8.2,-14.1),Vector2(10,3)]
var failures:=0
var b:Boss
var p:Player

func _ready() -> void:
	seed(91027)
	run.call_deferred()

func place(at:Vector3) -> void:
	p.global_position=at
	p.velocity=Vector3.ZERO
	p.external_velocity=Vector3.ZERO
	p._air_lock=Vector3.ZERO
	p.health=p.max_health

func run() -> void:
	for i in 32: await get_tree().physics_frame
	b=get_tree().current_scene.room.boss
	p=get_tree().current_scene.player
	b.set_process(false)
	b.cancel_cast()
	for mark:Vector2 in MARKS:
		var at:=Vector3(mark.x,2.61,mark.y)
		place(at)
		for i in 530: await get_tree().physics_frame
		for side in [false,true]:
			place(at)
			for i in 32: await get_tree().physics_frame
			var stance:=b.global_position
			b.sweep_next=side
			b._sluice_key(p)
			var began:bool=b.elapsed>=0 and p.is_on_floor() and b.rig.lateral==side
			var stretch:=0.0
			for i in 245:
				await get_tree().physics_frame
				for arm in b.rig.upper: stretch=maxf(stretch,arm.scale.y)
			var ok:bool=began and not b.blocked and p.health<p.max_health
			if not ok: failures+=1
			print("ZONE ",mark," stance ",stance," sweep ",side," pass ",ok," contact ",b.contact," stretch ",snapped(stretch,.01))
	# Empty the captured list. Only the real grate should hit.
	b.set_physics_process(false)
	for spot:Vector3 in [Vector3(10,2.61,-9),Vector3(0,0,0),Vector3(-6,0,0)]:
		place(spot)
		b._grate_hit([])
		var damaged:=p.health<p.max_health
		if damaged!=(spot.x==0): failures+=1
		print("GRATE ",spot," hurt ",damaged)
	place(Vector3(10,2.61,-9))
	var caught:Array[Player]=[p]
	b._grate_hit(caught)
	if p.health==p.max_health: failures+=1
	print("Position failures ",failures)
	get_tree().quit(failures)
