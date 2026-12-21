extends Node
## Group roles autotest (group roles spec G2, G4, G6 to G12) in the Training Yard. Starts the
## Group Drill, then checks threat, taunt, healing threat, party buffs and the party bots.
## Run with:  godot --headless --path . res://scenes/training_yard.tscn -- --autotest=group
## Add --class=ogham_seer or --class=stormcaller to drill another role (default Barrow Knight).
## Add --fixed-fps 60 before -- to run faster than real time.

const ClassBot = preload("res://tests/class_bot.gd")

var failures: int = 0
var checks: int = 0


func _ready() -> void:
	var picked := false
	for a in OS.get_cmdline_user_args():
		picked = picked or a.begins_with("--class=")
	if not picked:
		Game.player_class = &"barrow_knight"
	Game.party_size = 1
	# Start from default party buffs; put the player's own saved picks back at the end.
	_saved_choices = Game.party_buff_choice.duplicate()
	Game.party_buff_choice = {}
	run.call_deferred()


var _saved_choices: Dictionary = {}


func check(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func drill() -> GroupDrill:
	return get_tree().current_scene.get_node("GroupDrill") as GroupDrill


func run() -> void:
	await wait(1.0)
	var p := player()
	var d := drill()
	print("group autotest as ", p.combat.class_title)
	check(d != null, "the Training Yard has a Group Drill stone")
	# G8: solo, no party buff and no party.
	await wait(0.6)
	check(p.party_buffs.is_empty(), "G8 solo: no party buff")
	check(is_equal_approx(p.party_buff("max_health"), 1.0), "G8 solo: max health unchanged")
	var solo_max := p.max_health
	# G12: start the drill.
	p.global_position = d.global_position + Vector3(0, 0.2, 3)
	d.start(p)
	await wait(0.8)
	check(d.bots.size() == 2 and Game.party_size == 3, "G12 the drill adds two bots and a party of 3")
	var roles: Array = d.bots.map(func(b: PartyBot) -> StringName: return b.data.role)
	var mine: StringName = GroupDrill.CLASS_ROLE[p.party_class_id()]
	check(not (mine in roles), "G12 the bots fill the roles your class doesn't (" + ", ".join(roles) + ")")
	check(p.party_buffs.size() == 2, "G9 a default trio has two party buffs (%s)" % ", ".join(p.party_buffs))
	check(is_equal_approx(p.max_health, solo_max), "G19 no party buff changes max health")
	check(get_tree().get_nodes_in_group(&"party").size() == 3, "G12 bots count as party members")

	if p.party_class_id() == &"barrow_knight":
		await knight_drill(p, d)
	else:
		await bot_tank_drill(p, d)

	# G2: the Mender's (or Seer's) heals make threat on the fight.
	var healer: Node = p if p.party_class_id() == &"ogham_seer" else _bot(d, &"healer")
	var heal_threat := 0.0
	for e in d.enemies:
		if is_instance_valid(e) and not e.is_dead:
			heal_threat += e.threat.threat_of(healer)
	check(heal_threat > 0.0, "G2 healing made threat (%d)" % int(heal_threat))
	# G13-lite: someone took damage and the healer healed it.
	var healed := 0.0
	if healer is PartyBot:
		healed = (healer as PartyBot).healing_done
	else:
		healed = p.combat.meter_heal_total
	check(healed > 0.0, "G13 the healer healed the party (%d)" % int(healed))

	# G18: switch to your class's curse and check it lands on what you hit.
	var cls := p.party_class_id()
	var curse: StringName = GroupBuffs.options(cls)[-1]
	Game.party_buff_choice[cls] = curse
	var victim: Enemy = null
	for e in d.enemies:
		if is_instance_valid(e) and not e.is_dead:
			victim = e
			break
	if victim != null:
		p.global_position = victim.global_position + Vector3(0, 0.3, 7)
		for i in 20:
			ClassBot.step(p, victim, true)
			await wait(0.1)
		check(victim.is_dead or victim.auras.has(curse), "G18 %s lands on the enemy you hit" % GroupBuffs.display_name(curse))
		if victim.auras.has(&"curse_of_the_grave"):
			check(victim.outgoing_damage_multiplier() < 1.0, "G18 Curse of the Grave lowers its damage")
		if victim.auras.has(&"squall_hex"):
			check(victim.slow_multiplier() < 1.0, "G18 Squall Hex slows it")
	check(not (curse in p.party_buffs), "G18 a curse is not a party buff")
	Game.party_buff_choice.erase(cls)

	# Finish the pack, then end the drill.
	await clear_pack(p, d, 90.0)

	d.stop()
	await wait(6.0)
	check(Game.party_size == 1 and get_tree().get_nodes_in_group(&"party").size() == 1, "G12 ending the drill goes back to solo")
	check(p.party_buffs.is_empty(), "G8 party buffs end with the drill")
	# G16: your own class stone cycles your party buff out of combat.
	var stone: ClassStone = null
	for n in get_tree().current_scene.get_children():
		if n is ClassStone and (n as ClassStone).class_id == cls:
			stone = n
	var before := p.party_buff_id()
	if stone != null:
		p.last_damage_time = -100.0
		stone.interact(p)
	check(stone != null and p.party_buff_id() == GroupBuffs.next_option(cls, before) and (GroupBuffs.options(cls).size() == 1 or p.party_buff_id() != before), "G16 your class stone switches %s -> %s (in combat %s)" % [before, p.party_buff_id(), p.in_combat()])
	Game.party_buff_choice.erase(cls)
	Game.party_buff_choice = _saved_choices
	Game.save_progress()
	print("GROUP AUTOTEST: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _bot(d: GroupDrill, role: StringName) -> PartyBot:
	for b in d.bots:
		if b.data.role == role:
			return b
	return null


func _huscarl(d: GroupDrill) -> Enemy:
	for e in d.enemies:
		if e.data.id == &"drowned_huscarl":
			return e
	return d.enemies[0]


## Knight: the Striker and Mender pull first; the Knight taunts and then holds with 5x threat.
func knight_drill(p: Player, d: GroupDrill) -> void:
	var striker := _bot(d, &"dps")
	var hus := _huscarl(d)
	# The bots go in alone: engage the pack, the Knight waits at the stone.
	for e in d.enemies:
		e.engage()
	await wait(3.0)
	check(hus.threat.current != null and hus.threat.current != p, "G4 a pulled enemy attacks a party member (%s)" % _name(hus.threat.current))
	check(hus.threat.threat_of(striker) > 0.0, "G1 the Striker's damage made threat")
	# G6: taunt.
	p.global_position = hus.global_position + Vector3(0, 0.3, 3)
	p.targeting.set_target(hus)
	var used := ClassBot.use(p.combat, &"grave_call")
	await wait(0.1)
	check(used and hus.threat.current == p, "G6 Grave Call makes the Huscarl attack the Knight")
	check(hus.threat.threat_of(p) >= hus.threat.top_threat() * 0.999, "G6 the Knight is on top of the threat table")
	# G7: hold it for 10s with the rotation while the Striker keeps hitting.
	var t := 0.0
	var lost := 0
	while t < 10.0 and not hus.is_dead:
		ClassBot.step(p, hus, true)
		await wait(0.1)
		t += 0.1
		if t > 3.5 and hus.threat.current != p:
			lost += 1
	check(lost == 0, "G7 the Knight holds the Huscarl through 10s of rotation (Knight %d vs Striker %d threat)" % [int(hus.threat.threat_of(p)), int(hus.threat.threat_of(striker))])


## Seer or Stormcaller: the Shieldbearer bot tanks and taunts enemies off you.
func bot_tank_drill(p: Player, d: GroupDrill) -> void:
	var tank := _bot(d, &"tank")
	var hus := _huscarl(d)
	# The tank pulls and you wait a moment before attacking, as in any group. Then the Seer or
	# Stormcaller opens up with the full rotation.
	for e in d.enemies:
		e.engage()
	await wait(3.0)
	p.global_position = hus.global_position + Vector3(0, 0.3, 9)
	# Give the tank time to taunt and build threat (8s taunt cooldown, 3 enemies), then count how
	# much of the next 10s the Huscarl spends on the tank. A DPS can still pull it now and then
	# (crits, AoE); the tank taunts it back.
	var t := 0.0
	var on_tank := 0
	var samples := 0
	while t < 16.0 and not hus.is_dead:
		ClassBot.step(p, hus, true)
		await wait(0.1)
		t += 0.1
		if t > 6.0:
			samples += 1
			if hus.threat.current == tank:
				on_tank += 1
	var share := float(on_tank) / maxf(samples, 1.0)
	var held := 0
	for e in d.enemies:
		if not e.is_dead and e.threat.current == tank:
			held += 1
	check(share >= 0.5, "G6 G12 the Shieldbearer kept the Huscarl %d%% of the time (tank %d vs you %d threat)" % [int(share * 100.0), int(hus.threat.threat_of(tank)), int(hus.threat.threat_of(p))])
	check(held >= 1, "G12 the Shieldbearer holds %d enemies" % held)


func _name(n: Object) -> String:
	if n == null or not is_instance_valid(n):
		return "nobody"
	if n is Player:
		return "you"
	return String(n.get(&"display_name"))


func clear_pack(p: Player, d: GroupDrill, max_seconds: float) -> void:
	var t := 0.0
	while t < max_seconds:
		var target: Enemy = null
		for e in d.enemies:
			if is_instance_valid(e) and not e.is_dead:
				target = e
				break
		if target == null:
			print("pack cleared in %.0fs" % t)
			return
		target.engage()
		if p.is_dead:
			await wait(3.5)
		else:
			ClassBot.step(p, target, true)
		await wait(0.1)
		t += 0.1
	print("pack not cleared in %ds" % int(max_seconds))
