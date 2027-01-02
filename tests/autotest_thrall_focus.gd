extends "res://tests/autotest_channel_keeper.gd"
## Two simultaneous threats. Exercise the local presentation independently
## of the player's targeting algorithm and the normal inputs in the film.
func counter_test() -> bool:
	return true

func reversal() -> void:
	place(Vector3(-14,0,-5),-PI*.5)
	await ticks(16)
	var left:=b.spawn_add(Boss.THRALL,Vector3(-7,0,-6))
	var right:=b.spawn_add(Boss.THRALL,Vector3(-7,0,-4))
	var other:=b.spawn_add(load(Boss.DWELLER) as EnemyData,Vector3(-8,0,-9))
	left.set_targeted(true)
	right.set_reticle_hover(true)
	b.tide._process(0)
	verify(b.tide.focus==right and not right.shows_health() and not left.shows_health(),"hover wins over selection")
	right.set_reticle_hover(false)
	b.tide._process(0)
	verify(b.tide.focus==left and not left.shows_health() and not right.shows_health(),"selection retained")
	verify(not left._name_label.visible and not right._name_label.visible,"ordinary thralls stay clear")
	verify(not other.shows_health() and not b.tide.bars.has(other),"ordinary dwellers carry no bar")
	left.apply_soaked(12)
	await ticks(5)
	verify(left.is_soaked(),"status intact")
	b.reset_boss()
	await ticks(6)
	verify(b.tide.bars.is_empty() and not is_instance_valid(b.tide.focus),"released on reset")
