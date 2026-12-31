extends "res://tests/autotest_channel_keeper.gd"
## Isolate ward rules from the FPS film. Probe only the trial's own adds.
func counter_test() -> bool:
	return true

func reversal() -> void:
	b.fill_hall()
	b.global_position=Vector3(-11,0,0)
	b.outlet_side=-1
	place(Vector3(-18,0,3),0)
	b._send_brute()
	var big:=b.brute
	verify(is_instance_valid(big),"brute emerged")
	if not big: return
	b._send_brute()
	verify(b._living_adds().size()==1 and b.brute==big,"no duplicate")
	var near:=b.spawn_add(Boss.THRALL,Vector3(-6,0,-6))
	var far:=b.spawn_add(Boss.THRALL,Vector3(-18,0,9))
	var kelp:=b.spawn_add(load(Boss.DWELLER) as EnemyData,Vector3(-8,0,-4))
	b._guard_pack()
	verify(not big.auras.has(&"warded") and not kelp.auras.has(&"warded") and not b.auras.has(&"warded"),"only thralls")
	var hp:=near.health
	near.take_hit(HitInfo.make(100,&"physical"))
	verify(is_equal_approx(hp-near.health,25) and not far.auras.has(&"warded"),"75 percent mitigation in range")
	near.global_position=Vector3(-18,0,8)
	b._guard_pack()
	verify(not near.auras.has(&"warded"),"leave radius")
	near.global_position=Vector3(-6,0,-6)
	b._guard_pack()
	big.take_hit(HitInfo.make(big.health*2,&"physical"))
	verify(not near.auras.has(&"warded") and near.auras.has(&"stunned") and not far.auras.has(&"stunned"),"guard breaks once")
	hp=near.health
	near.take_hit(HitInfo.make(100,&"physical"))
	verify(is_equal_approx(hp-near.health,100),"normal damage restored")
	await ticks(130)
	verify(not near.auras.has(&"stunned"),"stagger expires")
	b.reset_boss()
	await ticks(6)
	verify(not b.sent_brute and b.guarded.is_empty() and b._living_adds().is_empty(),"reset")
