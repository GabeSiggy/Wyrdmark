extends "res://tests/autotest_channel_keeper.gd"
## LK18. Compare the trial to its existing dungeon navigation option.
func counter_test() -> bool:
	return true

func reversal() -> void:
	b.fill_hall()
	b.global_position=Vector3(0,0,-11)
	var map:=WalkMap.of(self)
	print("MAP present ",map!=null," radius ",WalkMap.BODY_RADIUS," brute ",Boss.BRUTE.body_radius)
	verify((map!=null)==("--keeper-nav" in OS.get_cmdline_user_args()),"map selection")
	for half in b.halves:
		b.outlet_side=half.side
		b._start_wet=b.halves.find(half)
		b.fill_hall()
		place(half.plate_place(),0)
		b._send_brute()
		var big:=b.brute
		verify(is_instance_valid(big),"spawn")
		if not big: return
		for goal:Vector3 in [half.plate_place(),half.wheel_place()]:
			place(goal,0)
			if map:
				var path:=map.path(big.global_position,goal)
				verify(not path.is_empty() and path[-1].distance_to(goal)<big.data.attack_range,"path reaches target")
			var start:=big.global_position
			var frames:=0
			while frames<900 and b._flat(big.global_position,p.global_position)>big.data.attack_range:
				await get_tree().physics_frame
				frames+=1
			print("LANE ",start," to ",goal," ended ",big.global_position," ticks ",frames)
			verify(frames<900 and frames>0 and big.sees(p) and not big.is_dead and not p.is_dead,"in reach")
		big.queue_free()
		await ticks(3)
