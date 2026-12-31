extends "res://tests/autotest_channel_keeper.gd"

func counter_test() -> bool:
	return true

func reversal() -> void:
	b.fill_hall()
	b.global_position=Vector3(-10,0,0)
	b.outlet_side=-1
	place(b._outlet(0,0),0)
	b._release_group(0)
	verify(b._living_adds().is_empty(),"skip occupied outlet")
	place(Vector3(-17,0,3),0)
	b._release_group(0)
	b._release_group(1)
	verify(b._living_adds().size()==2,"solo count")
	if b._living_adds().size()!=2: return
	var first:=b._living_adds()[0]
	var second:=b._living_adds()[1]
	first.global_position=Vector3(-12,0,-7)
	second.global_position=Vector3(-12,0,-3)
	b._release_group(0)
	verify(b._living_adds().size()==2,"no backlog")
	b._pull_the_plug()
	await ticks(325)
	verify(b.own_medicine==0 and b._living_adds().size()==2 and b.rig.carriers.is_empty(),"miss leaves survivors")
	first.take_hit(HitInfo.make(first.health*2,&"physical",&"press_gang","Press Gang",p))
	verify(first.is_dead and b._living_adds().size()==1,"kill removes one")
	var kelp:=b.spawn_add(load(Boss.DWELLER) as EnemyData,Vector3(-9,0,0))
	var outside:=Enemy.from_data(Boss.THRALL)
	b.get_parent().add_child(outside)
	outside.global_position=Vector3(16,0,6)
	b._caught_himself()
	verify(b.rig.carriers.size()==2 and second.is_dead and kelp.is_dead,"only remaining thrall and prior strangler")
	await ticks(6)
	verify(not is_instance_valid(second) and not is_instance_valid(kelp) and not outside.is_dead,"combat actors retired and outsider safe")
	b.reset_boss()
	await ticks(110)
	verify(b.rig.carriers.is_empty() and b._living_adds().is_empty() and b.release_index==-1,"reset while travelling")
	outside.queue_free()
