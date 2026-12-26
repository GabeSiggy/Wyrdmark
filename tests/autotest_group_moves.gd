extends Node
## The bosses' group moves (dungeon spec D6, D9, D11, D21 to D24, D50 to D56) with you and two
## pretend friends on one machine:
##   godot --headless --fixed-fps 60 --path . res://scenes/saltgrave_barrow.tscn -- --autotest=group_moves --party=3

const FakeFriend = preload("res://tests/fake_friend.gd")

var failures: int = 0
var me: Player
var ann: FakeFriend
var bo: FakeFriend


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	Game.debug_god_mode = true
	go.call_deferred()


func friend(peer: int, cls: StringName) -> FakeFriend:
	var f := FakeFriend.new()
	f.class_id = cls
	f.peer_id = peer
	get_tree().current_scene.add_child(f)
	return f


## Everyone into the room, with nothing on any timer until the test asks for it.
func stage(b: BossBase, z: float) -> void:
	for f: FakeFriend in [ann, bo]:
		f.revive(1.0)
		f.auras.clear()
		f.hits.clear()
	me.global_position = b.arena_center + Vector3(0, 0.3, z)
	ann.go_to(b.arena_center + Vector3(-5, 0, z))
	bo.go_to(b.arena_center + Vector3(5, 0, z))
	b.engage()
	await wait(0.2)
	hold(b)


func hold(b: BossBase) -> void:
	for k: StringName in b.timers.keys():
		b.timers[k] = 999.0


func hit(b: EnemyBase, amount: float, who: Node, small: bool = true, aimed: bool = false) -> void:
	var h := HitInfo.make(amount, &"physical", &"test_hit", "Test hit", who)
	h.is_small = small
	h.is_aimed = aimed
	b.take_hit(h)


func go() -> void:
	await wait(0.5)
	me = get_tree().get_first_node_in_group(&"player") as Player
	ann = friend(2, &"ogham_seer")
	bo = friend(3, &"barrow_knight")
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	await brannoc(run.bosses[0] as Brannoc)
	run.bosses[0].skip_boss()
	await morrigh(run, run.bosses[1] as Morrigh)
	run.bosses[1].skip_boss()
	await hrafnkel(run, run.bosses[2] as Hrafnkel)
	print("%d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func brannoc(b: Brannoc) -> void:
	await stage(b, 6.0)
	b.timers[&"chain"] = 0.0
	await wait(1.2)
	var pair := HarpoonChain.pair(get_tree())
	check(pair.size() == 2, "D9 two members are chained")
	var free: Player = null
	for m in Party.members(get_tree()):
		if not pair.has(m):
			free = m
	put(pair[0], b.arena_center + Vector3(-9, 0.3, 6))
	put(pair[1], b.arena_center + Vector3(9, 0.3, 6))
	await wait(0.2)
	check(HarpoonChain.pair(get_tree()).is_empty() and b.is_engaged, "D9 15m apart snaps the chain")
	check(ann.stuns + bo.stuns == 0, "D9 a snapped chain has no penalty")
	b.timers[&"chain"] = 0.0
	await wait(0.4)
	check(b._chain_link != null and not b._chain_link.is_dead, "D9 a party of 3 gets a chain link to hit")
	hit(b._chain_link, 1e6, free)
	await wait(0.1)
	check(HarpoonChain.pair(get_tree()).is_empty(), "D9 a friend can cut the chain")
	var stuns_before := ann.stuns + bo.stuns
	b.timers[&"chain"] = 0.0
	await wait(6.6)
	check(ann.stuns + bo.stuns > stuns_before, "D9 too slow: hauled in and stunned")
	hold(b)
	ann.revive(1.0)
	bo.revive(1.0)
	# Two waves, cover for one of you.
	for w in get_tree().get_nodes_in_group(&"wreckage"):
		w.free()
	b.global_position = b.arena_center + Vector3(0, 0.2, -8)
	var behind := b.arena_center + Vector3(-5, 0, 6)
	ann.go_to(behind)
	bo.go_to(b.arena_center + Vector3(6, 0, 6))
	b._spawn_pile(behind.lerp(b.global_position, 0.2))
	ann.hits.clear()
	bo.hits.clear()
	b._harpoon_volley()
	await wait(0.3)
	check(ann.took("Harpoon Volley") == 0 and bo.took("Harpoon Volley") == 1, "D8 D50 the volley hits everyone without cover")
	bo.revive(1.0)
	await wait(2.2)
	check(ann.took("Harpoon Volley") == 1, "D51 the second wave needs a second pile")
	bo.hits.clear()
	b.timers[&"undertow"] = 0.0
	var pulls := ann.pulls
	await wait(0.2)
	check(ann.is_soaked() and bo.is_soaked() and ann.pulls > pulls, "D50 Undertow drags and Soaks the whole party")


func put(p: Player, at: Vector3) -> void:
	if p is FakeFriend:
		(p as FakeFriend).go_to(at)
	else:
		p.cancel_pull()
		p.global_position = at


func morrigh(run: DungeonRun, m: Morrigh) -> void:
	await stage(m, 8.0)
	hit(m, 100.0, bo)
	m.timers[&"devour"] = 0.0
	await wait(4.4)
	check(ann.took("Devoured Test hit") == 1 and bo.took("Devoured Test hit") == 1, "D10 Devour comes back at the whole party")
	m.timers[&"blood_scrawl"] = 0.0
	await wait(0.1)
	m.timers[&"blood_scrawl"] = 0.0
	await wait(0.1)
	check(is_equal_approx(ann.auras.value(&"blood_scrawl"), 1.0), "D52 Blood Scrawl stacks in a group")
	m.timers[&"feast"] = 0.0
	await wait(0.2)
	check(m.cast_name == "Feast", "D11 Feast begins")
	hit(m, 5000.0, bo)
	await wait(1.2)
	hit(m, 1000.0, bo)
	EnemyBase.on_party_heal(get_tree(), ann, 2000.0)
	check(run.feats[&"starved"] == &"open", "D11 small hits don't fail Starved")
	hit(m, 200.0, bo, false)
	check(run.feats[&"starved"] == &"failed", "a big hit into a Feast fails Starved")
	var before := ann.health
	var healed := ann.heals
	await wait(5.2)
	check(ann.took("Morrigh's Feast") == 1, "D11 what she ate comes back at everyone")
	check(is_equal_approx(ann.heals - healed, 800.0), "D11 40%% of the healing comes back too (%d)" % int(ann.heals - healed))
	check(is_equal_approx(before - ann.health, 1200.0 * 1.5 - 800.0) or ann.health == ann.max_health, "D11 damage returns at +50%% and the first second is free (%d)" % int(before - ann.health))
	check(not ann.auras.has(&"blood_scrawl"), "D52 Feast's end clears Blood Scrawl")
	m.timers[&"feast"] = 0.0
	hold(m)
	m.timers[&"feast"] = 0.0
	await wait(6.4)
	check(ann.took("Morrigh's Feast") == 1, "D11 a hungry Feast hurts nobody")
	m._spawn_glyphs()
	# Glyphs land at random and anyone can step on one, so lay them in a row away from everybody.
	for i in m._glyphs.size():
		m._glyphs[i].global_position = m.arena_center + Vector3(i * 3.0, 0, -12)
	me.global_position = m.arena_center + Vector3(-9, 0.3, 8)
	bo.go_to(m.arena_center + Vector3(-12, 0.3, 8))
	ann.go_to(m.arena_center + Vector3(-6, 0.3, 8))
	await wait(0.1)
	ann.hits.clear()
	ann.go_to(m._glyphs[0].global_position)
	await wait(0.1)
	check(ann.took("rune") == 1, "N27 a friend can take a Hungry Glyph")


func hrafnkel(run: DungeonRun, h: Hrafnkel) -> void:
	await stage(h, 10.0)
	var hand_graves := h.graves.filter(func(g: Grave) -> bool: return g.is_hand_grave)
	check(hand_graves.all(func(g: Grave) -> bool: return g.hands_out()), "D21 the hands are out when the fight starts")
	# The Hunt Rune, carried by a friend.
	ann.go_to(h._rune_pickup.global_position)
	await wait(0.2)
	check(ann.carrying == &"hunt_rune", "D20 a friend picks up the Hunt Rune")
	check(is_equal_approx(h.incoming_damage_multiplier(HitInfo.make(1.0, &"physical")), 1.2), "D20 and everyone hits harder")
	h._spawn_ghost(ann)
	var ghost := h._spawned.back() as Enemy
	hit(ghost, 1.0, bo)
	ghost.threat.add(bo, 5000.0)
	check(ghost.attack_target() == ann, "D20 the ghost hunts the carrier only")
	var g: Grave = hand_graves[0]
	hit(g.hands, 1e6, bo)
	await wait(0.1)
	ann.go_to(g.global_position)
	await wait(0.2)
	check(ann.carrying == &"" and g.holds_rune, "D21 with the hands dead the grave takes the rune")
	ann.go_to(h.arena_center + Vector3(-5, 0, 12))
	h.timers[&"rise"] = 0.0
	await wait(0.2)
	var rising := hand_graves.filter(func(x: Grave) -> bool: return x.hands_out() and x.hands.cast_name == "Rise")
	check(rising.size() == 1, "D21 hands Rise, but not from the grave that holds the rune")
	check(run.feats[&"restless_no_more"] == &"open", "Restless No More is on in a group")
	await wait(8.3)
	check(run.feats[&"restless_no_more"] == &"failed" and me.targeting.alive_enemies().any(func(e: EnemyBase) -> bool: return e.display_name.contains("Skeleton")), "D21 a finished Rise lets a skeleton out")
	clear_adds(h)
	# A carrier dies: the rune falls, and their spirit is in an urn.
	ann.go_to(g.global_position)
	await wait(0.2)
	check(ann.carrying == &"hunt_rune", "D20 the rune comes back out of the grave")
	ann.go_to(h.arena_center + Vector3(-8, 0, 12))
	await wait(0.1)
	ann.take_damage(1e6, &"physical", "Test")
	await wait(0.2)
	var urn := h._urns.get(2) as Enemy
	check(urn != null and urn.cast_name == "Spirit fading", "D23 a dead friend leaves a Soul Urn")
	hit(urn, 1e6, bo)
	await wait(0.2)
	check(not ann.is_dead and is_equal_approx(ann.health, ann.max_health * 0.3), "D23 smashing it revives them at 30%")
	ann.go_to(h.arena_center + Vector3(-5, 0, 5))
	await wait(1.2)
	check(h._rune_pickup != null and is_instance_valid(h._rune_pickup) and h._rune_pickup.global_position.distance_to(h.arena_center + Vector3(-8, 0, 12)) < 1.5, "D54 the fallen carrier's rune lies where they fell")
	# The boss clears a rune away in the same frame as somebody steps on it.
	var gone := RunePickup.new()
	h.get_parent().add_child(gone)
	gone.global_position = ann.global_position
	gone.queue_free()
	gone._process(0.0)
	check(ann.carrying == &"", "D54 nobody picks up a rune that was just cleared away")
	h.health = h.max_health * 0.9
	bo.take_damage(1e6, &"physical", "Test")
	await wait(15.4)
	check(bo.is_dead and h._urns.has(3) and h.health > h.max_health * 0.94, "D23 left too long, he swallows the spirit and heals")
	bo.revive(1.0)
	ann.revive(1.0)
	# Judgment and Stormbrand.
	hit(h, 5000.0, bo)
	check(h.judged_member() == bo, "D24 Judgment picks whoever hits hardest")
	bo.hits.clear()
	h._judgment()
	await wait(2.3)
	check(bo.took("Judgment of the Dead") == 1, "D24 the smite finds them")
	bo.revive(1.0)
	me.global_position = h.arena_center + Vector3(0, 0.3, 18)
	ann.go_to(h.arena_center + Vector3(-12, 0, 0))
	bo.go_to(h.arena_center + Vector3(-4, 0, 0))
	ann.auras.apply(&"soaked", 30.0)
	bo.auras.apply(&"soaked", 30.0)
	bo.hits.clear()
	ann.hits.clear()
	var t := Telegraph.circle(get_tree().current_scene, ann.global_position, 3.0, 0.3, h._stormbrand_hit)
	h.track(t)
	await wait(0.6)
	check(ann.took("Stormbrand") == 1 and bo.took("Stormbrand") == 1, "D6 Stormbrand chains between Soaked players")
	check(run.feats[&"grounded"] == &"failed", "and that fails Grounded in a group")
	# Bindrune: an ally's heal breaks it.
	ann.auras.apply(&"bindrune_seal", 6.0)
	ann.health = 100.0
	me.combat.heal_unit(ann, 500.0)
	check(not ann.auras.has(&"bindrune_seal"), "D22 an ally's heal breaks the Bindrune Seal")
	# The shield-bearer.
	h._spawn_huscarls()
	var bearer: Enemy = null
	for n in h._spawned:
		if is_instance_valid(n) and n is Enemy and (n as Enemy).data.blocks_aimed_front:
			bearer = n
	bearer.set_physics_process(false)
	bearer.set_process(false)
	bo.go_to(bearer.global_position + bearer.forward() * 4.0)
	var full := bearer.health
	hit(bearer, 100.0, bo, true, true)
	check(bearer.health == full, "D56 the shield stops aimed abilities from the front")
	bo.go_to(bearer.global_position - bearer.forward() * 4.0)
	hit(bearer, 100.0, bo, true, true)
	check(bearer.health < full, "D56 but not from behind")
	clear_adds(h)
	# Phase 3: five runes, the last two together. Bo has been hit all fight and was one lucky blow
	# from death, which would drop the rune, so everyone starts this part healed.
	ann.revive(1.0)
	bo.revive(1.0)
	h.health = h.max_health * 0.6
	await wait(0.3)
	h.health = h.max_health * 0.3
	await wait(0.3)
	hold(h)
	check(h.phase == 3 and not hand_graves.any(func(x: Grave) -> bool: return x.hands_out()), "D21 the hands are gone in phase 3")
	for i in 3:
		ann.carry(&"name_rune")
		_drop_one_name_rune(h)
		ann.go_to(h.runestone.global_position + Vector3(0, 0, 2.5))
		await wait(0.2)
		h.runestone.interact(ann)
		await wait(2.2)
	check(h.names_carved == 3, "D12 a friend carves Name Runes (%d)" % h.names_carved)
	ann.carry(&"name_rune")
	_drop_one_name_rune(h)
	await wait(0.2)
	h.runestone.interact(ann)
	await wait(2.6)
	check(h.names_carved == 3, "D55 the last two can't be carved alone")
	bo.go_to(h.runestone.global_position + Vector3(0, 0, -2.5))
	bo.carry(&"name_rune")
	_drop_one_name_rune(h)
	await wait(0.2)
	h.runestone.interact(bo)
	await wait(2.3)
	check(h.named, "D55 two carvers on opposite faces finish the name")
	var p2 := h.health
	ann.take_damage(1e6, &"physical", "Test")
	hit(h, p2 * 10.0, bo)
	await wait(0.3)
	check(h.is_dead and not ann.is_dead, "the win stands everyone back up")


func _drop_one_name_rune(h: Hrafnkel) -> void:
	for r: Variant in h._name_pickups:
		if is_instance_valid(r) and not (r as Node).is_queued_for_deletion():
			(r as Node).queue_free()
			return


func clear_adds(h: Hrafnkel) -> void:
	for n in h._spawned:
		if is_instance_valid(n) and n is Enemy and not (n as Enemy).data.inert:
			n.queue_free()
