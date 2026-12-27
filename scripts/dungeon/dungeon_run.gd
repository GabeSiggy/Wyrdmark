class_name DungeonRun
extends Node
## Run state for one dungeon: sections, checkpoints, wipes, the clear timer, feats and Wyrd luck, and
## loot. Each dungeon has a small script on top that fills in what is its own: SaltgraveRun, WispmireRun.

## Set by each dungeon in _init().
var dungeon_id: StringName = &""
var title: String = ""
var level_path: String = ""
var loot_path: String = ""
## Killing this boss ends the run.
var final_boss: StringName = &""
## What testing keys turn off, for the tracker.
var assisted_note: String = "the Mark timer is off"
## Feat id -> [name, how to get it].
var feat_book: Dictionary = {}

var sections: Array[Dictionary] = []
var checkpoint: Vector3
var player: Player
var hud: Hud
var loot_table: LootTable
var bosses: Array[BossBase] = []
var feats: Dictionary = {}
var start_time: float = 0.0
var end_time: float = -1.0
## Every item won this run, as BBCode lines, for the end-of-run screen.
var run_loot: Array[String] = []
var deaths: int = 0
var assisted: bool = false
## A buff won in this run that comes back when you stand up after dying (Seer's Blessing, Lanternlight).
var blessing: StringName = &""
var current_section: int = -1
## Mark ladder (specs/mark-ladder/spec.md): par time, the Mark gain when the run ends, the live affixes.
var par_seconds: float = 0.0
var upgrade: int = 0
var timed: bool = false
var affix_director: AffixDirector
## Where this run started (D40), and the gates on the route by id (D43).
var start: Dictionary = {}
var gates: Dictionary = {}
var _rng := RandomNumberGenerator.new()
## Group deaths (online co-op spec N19, N20): who was dead last frame, and the stand-up timer.
var _was_dead: Dictionary = {}
var _down_timer: float = -1.0


func _ready() -> void:
	add_to_group(&"dungeon_run")
	_rng.randomize()
	loot_table = load(loot_path)
	start_time = now()
	Cosmetics.start_run()
	for id in feat_book:
		feats[id] = &"open"
	_start_feats()
	var dd := Game.dungeon_data()
	start = StartPicker.by_id(dd.starts, Game.forced_start)
	if start.is_empty():
		start = StartPicker.pick(dd.starts, Game.party_size, Game.level_seed)
	par_seconds = Game.ladder.par_for(dungeon_id) + float(start["extra_seconds"])
	assisted = Game.start_was_forced_by_key()
	affix_director = AffixDirector.new()
	affix_director.name = "AffixDirector"
	affix_director.run = self
	add_child(affix_director)


func now() -> float:
	return Game.time


func elapsed() -> float:
	return (end_time if end_time > 0.0 else now()) - start_time


## Time on the Mark clock: elapsed time plus the death penalty for each death (L5). Normal has no penalty.
func mark_elapsed() -> float:
	if Game.mark <= 0:
		return elapsed()
	return elapsed() + deaths * Game.ladder.death_penalty_seconds


func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


## One line naming this run's affixes, or "".
func affix_names() -> String:
	var names: Array[String] = []
	for a in Game.active_affixes:
		names.append(Game.ladder.affix_name(a))
	return ", ".join(names)


func bind(p: Player, h: Hud) -> void:
	player = p
	hud = h
	hud.run = self
	checkpoint = p.global_position


## Adds a section of the route. `z_start` > `z_end` because the route runs toward -Z.
## Returns the section, so a caller can set more: "x_from" (only counts east of this, for a room beside
## the route), "entry" (where the F11 skip puts you) and "checkpoint" (saved on first entry, D42).
func add_section(section_name: String, z_start: float, z_end: float, packs: Array, boss: BossBase = null) -> Dictionary:
	var s := {"name": section_name, "z_start": z_start, "z_end": z_end, "packs": packs, "boss": boss,
		"x_from": -INF, "entry": Vector3(0, 1.0, z_start - 2.0), "gates": []}
	sections.append(s)
	if boss != null:
		bosses.append(boss)
		boss.defeated.connect(_on_boss_defeated)
		boss.event.connect(_on_boss_event)
	return s


func add_gate(g: RouteGate, section: Dictionary) -> void:
	gates[String(g.gate_id)] = g
	section["gates"].append(g)


func feats_done() -> int:
	var n := 0
	for id in feats:
		if feats[id] == &"done":
			n += 1
	return n


func complete_feat(id: StringName) -> void:
	if feats.get(id) == &"open":
		feats[id] = &"done"
		Cosmetics.record_feat(id)
		Game.announce("Feat complete: %s! (+1.25%% recipe luck this run)" % feat_book[id][0], Color(1.0, 0.85, 0.3))


func fail_feat(id: StringName) -> void:
	if feats.get(id) == &"open":
		feats[id] = &"failed"
		Game.log_text("Feat failed: %s" % feat_book[id][0])


func active_boss() -> EnemyBase:
	for b in bosses:
		if b.is_engaged and not b.is_dead:
			return b
	return null


# ---------------------------------------------------------------- tracker

func tracker_text() -> String:
	var t := elapsed()
	var lines: Array[String] = []
	if Game.mark >= 1:
		var mt := mark_elapsed()
		lines.append("%s (%s)  %s / %s%s" % [title.to_upper(), Game.mark_title(), _clock(mt), _clock(par_seconds),
			"  OVER PAR" if mt > par_seconds else ""])
		if not Game.active_affixes.is_empty():
			lines.append("Affixes: " + affix_names())
	else:
		lines.append("%s (Normal)  %s" % [title.to_upper(), _clock(t)])
	if current_section >= 0:
		lines.append(sections[current_section]["name"])
	if end_time > 0.0:
		lines.append("CLEARED! Use the portal to return.")
	lines.append("")
	if not feat_book.is_empty():
		lines.append("FEATS  (%d done, +%.2f%% recipe luck)" % [feats_done(), feats_done() * 1.25])
	for id in feat_book:
		var st: StringName = feats[id]
		var mark := "[ ]"
		match st:
			&"done":
				mark = "[x]"
			&"failed":
				mark = "[-]"
			&"n/a":
				mark = "[ ]"
		var suffix := "  (failed)" if st == &"failed" else ("  (groups only)" if st == &"n/a" else "")
		lines.append("%s %s%s" % [mark, feat_book[id][0], suffix])
	if not feat_book.is_empty():
		lines.append("")
	lines.append("Wyrd: %d clears (+%.2f%%)  Deaths: %d" % [Game.total_clears(), Game.total_clears() * 0.05, deaths])
	if assisted:
		lines.append("(admin panel used: %s)" % assisted_note)
	return "\n".join(lines)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if player == null:
		return
	if not Net.is_authority():
		# A friend's machine: the host runs the run and sends its state (spec N23).
		_update_section()
		return
	_tick_party_deaths(delta)
	# Testing switches count as help, so timed goals are off for this run.
	if not assisted and (Game.debug_god_mode or Game.debug_damage_multiplier != 1.0 or Game.debug_one_shot or Game.debug_no_cooldowns or player.flying):
		_use_help()
	_update_section()
	_run_tick(delta)


## Each dungeon's own feats and rules, on the machine that runs the world.
func _start_feats() -> void:
	pass


func _run_tick(_delta: float) -> void:
	pass


func _member_died() -> void:
	pass


## A testing key helped: goals against the clock no longer count.
func _use_help() -> void:
	assisted = true


func _update_section() -> void:
	var at := player.global_position
	for i in sections.size():
		var s := sections[i]
		if at.z <= s["z_start"] and at.z > s["z_end"] and at.x > s["x_from"]:
			if i != current_section:
				if s.has("checkpoint") and Net.is_authority():
					set_checkpoint(s["checkpoint"])
					s.erase("checkpoint")
				current_section = i
				Game.announce(s["name"], Color(0.85, 0.9, 1.0))
			return


# ---------------------------------------------------------------- wipes

## Group death rules (online co-op spec N19, N20; solo is a party of one):
## everyone dead -> after 3s the fight resets and everyone stands up at the checkpoint;
## some dead -> they stand up at the checkpoint once no enemy has been fighting for 3s.
func _tick_party_deaths(delta: float) -> void:
	var members := Party.members(get_tree())
	var dead: Array[Player] = []
	for m in members:
		var key := m.get_instance_id()
		if m.is_dead and not _was_dead.get(key, false):
			deaths += 1
			_member_died()
		_was_dead[key] = m.is_dead
		if m.is_dead:
			dead.append(m)
	if dead.is_empty():
		_down_timer = -1.0
		return
	var wipe := Party.all_dead(members)
	if not wipe and _fight_going():
		_down_timer = -1.0
		return
	if _down_timer < 0.0:
		_down_timer = 3.0
	_down_timer -= delta
	if _down_timer > 0.0:
		return
	_down_timer = -1.0
	if wipe:
		_wipe()
	for m in dead:
		_stand_up(m)


func _fight_going() -> bool:
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and e.in_combat:
			return true
	return false


func _stand_up(m: Player) -> void:
	if m is RemotePlayer:
		Net.send_respawn(m.peer_id, checkpoint, blessing)
	elif m == player:
		Net.respawn_local(checkpoint, blessing)


## Everyone died: reset whatever was fighting, engaged bosses and packs in combat (dungeon spec D3).
func _wipe() -> void:
	for b in bosses:
		if b.is_engaged and not b.is_dead:
			b.reset_boss()
	for s in sections:
		for pk: Pack in s["packs"]:
			if not pk.is_cleared:
				for m in pk.members():
					if m.in_combat:
						pk.reset_pack()
						break


func set_checkpoint(at: Vector3) -> void:
	checkpoint = at
	player.respawn_point = at
	Game.log_text("Checkpoint reached.")


# ---------------------------------------------------------------- bosses and feats

## Things a boss reports, such as a feat being lost.
func _on_boss_event(_event_name: StringName, _info: Dictionary) -> void:
	pass


## Everyone gets this buff now, and again each time they stand up after dying.
func grant_blessing(id: StringName) -> void:
	blessing = id
	for m in Party.members(get_tree()):
		m.auras.apply(id, INF)


func _on_boss_defeated(boss: BossBase) -> void:
	Cosmetics.record_boss_kill(boss.data.id)
	# The host decides feats and checkpoints and tells friends (spec N23); every machine then
	# rolls its own personal loot (spec N22).
	if Net.is_authority():
		_boss_reward(boss)
		Net.send_boss_defeated(boss, net_state())
	elif boss.data.id == final_boss and end_time < 0.0:
		end_time = now()
	if boss.data.id == final_boss:
		Game.record_clear()
		_finish_mark()
		Cosmetics.refresh()
	# Weekly goals and the Wyrd Cache are personal, so every machine records its own.
	Game.record_weekly_boss()
	if boss.data.id == final_boss:
		# Tier: 0 Normal, 1 and up = the Mark.
		Game.record_weekly_run({"tier": Game.mark, "feats": feats_done(), "deaths": deaths})
	_roll_loot(boss)
	if boss.data.id == final_boss:
		_finish_run(boss)


## The host decides feats and the next checkpoint when a boss dies. The last boss sets `end_time`.
func _boss_reward(_boss: BossBase) -> void:
	pass


## Works out the Mark gain (L6, L7) and reports the result (L16).
func _finish_mark() -> void:
	timed = Game.mark >= 1 and not assisted and mark_elapsed() < par_seconds
	upgrade = Game.ladder.upgrade_for(mark_elapsed(), par_seconds) if timed else 0
	Game.finish_run(dungeon_id, timed, upgrade)
	if Game.mark >= 1:
		if timed:
			Game.announce("In time! Mark %d +%d: Mark %d is open." % [Game.mark, upgrade, mini(Game.mark + upgrade, Game.ladder.max_mark)], Color(0.6, 1.0, 0.6))
		else:
			Game.announce("Over time. Your loot is yours, but the Mark doesn't go up.", Color(1.0, 0.7, 0.4))


func _roll_loot(boss: BossBase) -> void:
	var result := LootRoller.roll(loot_table, String(boss.data.id), Game.mark, feats_done(), Game.total_clears(), Game.won_recipes, _rng, Game.party_size, Game.wyrd_bonus_chance())
	var won: String = result["recipe_won"]
	if won != "":
		Game.won_recipes.append(won)
	var lost := 0
	for it: Dictionary in result["items"]:
		run_loot.append(LootRoller.describe(it))
		Cosmetics.record_loot(str(it.get("name", "")))
		if not Game.bag.add(it):
			lost += 1
	Game.save_progress()
	var lines: Array = result["lines"].duplicate()
	var items: Array = result["items"]
	for i in items.size():
		lines[i] += Game.upgrade_tag(items[i])
	var text := "[b]Loot from %s[/b]  (saved to your bag, B to open, click gear to wear it)\n" % boss.display_name + "\n".join(lines)
	if lost > 0:
		text += "\n[color=#ff6060]Your bag is full: %d item%s left behind.[/color]" % [lost, "" if lost == 1 else "s"]
	hud.show_loot(text)
	for line: String in result["lines"]:
		Game.log_text(_strip_bbcode(line))


func _strip_bbcode(s: String) -> String:
	var re := RegEx.new()
	re.compile("\\[[^\\]]*\\]")
	return re.sub(s, "", true)


func _finish_run(boss: BossBase) -> void:
	var t := elapsed()
	Game.announce("%s cleared in %d:%02d! A portal home has opened." % [title, int(t) / 60, int(t) % 60], Color(0.6, 1.0, 0.6))
	var portal := Portal.new()
	portal.destination = &"runewick"
	portal.title = "Return to Hawmoor"
	get_parent().add_child(portal)
	portal.global_position = boss.arena_center + Vector3(0, 0, 6)
	hud.show_summary(summary_text())


## The end-of-run screen: time, deaths, every feat done or failed this run, and the loot.
func summary_text() -> String:
	var t := elapsed()
	var lines: Array[String] = []
	lines.append("[b][font_size=22]%s cleared[/font_size][/b]" % title)
	lines.append("Time %d:%02d    Deaths %d    %s, %d player%s%s" % [int(t) / 60, int(t) % 60, deaths,
		Game.mark_title(), Game.party_size, "" if Game.party_size == 1 else "s",
		"    [color=#ff9a2e](admin panel used)[/color]" if assisted else ""])
	lines.append_array(mark_summary_lines())
	if not feat_book.is_empty():
		lines.append("")
		lines.append("[b]Feats this run[/b]  (%d done, +%.2f%% recipe luck)" % [feats_done(), feats_done() * 1.25])
	for id in feat_book:
		var st: StringName = feats[id]
		match st:
			&"done":
				lines.append("[color=#7fe07f]DONE    %s[/color]" % feat_book[id][0])
			&"n/a":
				lines.append("[color=#778]n/a     %s (groups only)[/color]" % feat_book[id][0])
			_:
				lines.append("[color=#ff7070]FAILED  %s[/color]  [color=#9aa]%s[/color]" % [feat_book[id][0], feat_book[id][1]])
	lines.append("")
	lines.append("[b]Loot this run[/b]")
	if run_loot.is_empty():
		lines.append("[color=#9aa]Nothing this time.[/color]")
	lines.append_array(run_loot)
	if not Cosmetics.run_unlocks.is_empty():
		lines.append("")
		lines.append("[b]New in your wardrobe[/b]  (U to open)")
		for u in Cosmetics.run_unlocks:
			lines.append("[color=#ffd966]%s[/color]" % u)
	lines.append("")
	lines.append("[color=#9aa]Walk into the portal to go home. Esc closes this.[/color]")
	return "\n".join(lines)


## End-screen lines for the Mark (L17): affixes, time against par and the gain.
func mark_summary_lines() -> Array[String]:
	var lines: Array[String] = []
	if Game.mark <= 0:
		return lines
	lines.append("%s    Affixes: %s" % [Game.mark_title(), affix_names() if not Game.active_affixes.is_empty() else "none"])
	var result := ""
	if assisted:
		result = "[color=#ff9a2e]untimed (testing keys)[/color]"
	elif timed:
		result = "[color=#7fe07f]IN TIME  +%d[/color]" % upgrade
	else:
		result = "[color=#ff7070]OVER TIME  +0[/color]"
	lines.append("Mark clock %s / par %s (%d death%s × %ds)    %s" % [_clock(mark_elapsed()), _clock(par_seconds), deaths,
		"" if deaths == 1 else "s", int(Game.ladder.death_penalty_seconds), result])
	return lines


# ---------------------------------------------------------------- developer skip (F11)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_skip"):
		skip_section()
	elif event.is_action_pressed(&"debug_next_start") and Net.is_authority():
		Game.change_level(level_path, -1, StartPicker.next_id(Game.dungeon_data().starts, StringName(start["id"])))


## Clears the current section's trash and moves you to the next section.
func skip_section() -> void:
	if player == null or player.is_dead:
		return
	if not Net.is_authority():
		Game.announce("Only the party leader can skip.", Color.ORANGE)
		return
	var i := maxi(current_section, 0)
	_use_help()
	for pk: Pack in sections[i]["packs"]:
		pk.skip()
	for g: RouteGate in sections[i]["gates"]:
		g.open()
	if i + 1 < sections.size():
		# Skipping past a boss takes it out of the run, so its pulls and walls can't drag you back.
		var boss: BossBase = sections[i]["boss"]
		if boss != null:
			boss.skip_boss()
		player.global_position = sections[i + 1]["entry"]
		Game.announce("Skipped to " + sections[i + 1]["name"], Color.ORANGE)


# ---------------------------------------------------------------- admin panel (specs/admin-panel)

## Stands the whole party at a boss's door, which is also where they stand up again.
func go_to_boss(boss: BossBase) -> void:
	_use_help()
	_leave_fights()
	for s in sections:
		if s["boss"] == boss:
			set_checkpoint(s["entry"])
	for m in Party.members(get_tree()):
		_stand_up(m)
	Game.announce("At %s's door" % boss.display_name, Color.ORANGE)


## Starts a fight over. A beaten boss comes back.
func reset_boss(boss: BossBase) -> void:
	_use_help()
	if boss.is_dead:
		boss.rise_again()
	else:
		boss.reset_boss()
	Game.announce("%s is back at full health" % boss.display_name, Color.ORANGE)


func kill_boss(boss: BossBase) -> void:
	_use_help()
	boss.engage()
	boss.kill()


func _leave_fights() -> void:
	for b in bosses:
		if b.is_engaged and not b.is_dead:
			b.reset_boss()


# ---------------------------------------------------------------- online co-op (spec N23)

## The run as the host sees it, sent to friends every second and with each boss kill.
func net_state() -> Dictionary:
	var f: Dictionary = {}
	for id: StringName in feats:
		f[String(id)] = String(feats[id])
	var locks: Dictionary = {}
	for id: String in gates:
		locks[id] = (gates[id] as RouteGate).net_state()
	return {"locks": locks, "feats": f, "deaths": deaths, "assisted": assisted, "elapsed": elapsed(),
		"cleared": end_time > 0.0, "checkpoint": checkpoint, "blessing": blessing}


func apply_net_state(s: Dictionary) -> void:
	var f: Dictionary = s.get("feats", {})
	for key: String in f:
		var id := StringName(key)
		var st := StringName(f[key])
		if feats.get(id) != st and st == &"done" and feat_book.has(id):
			Cosmetics.record_feat(id)
			Game.announce("Feat complete: %s! (+1.25%% recipe luck this run)" % feat_book[id][0], Color(1.0, 0.85, 0.3))
		feats[id] = st
	var locks: Dictionary = s.get("locks", {})
	for id: String in locks:
		if gates.has(id):
			(gates[id] as RouteGate).apply_net_state(locks[id])
	deaths = int(s.get("deaths", deaths))
	assisted = bool(s.get("assisted", assisted))
	blessing = StringName(s.get("blessing", blessing))
	if end_time < 0.0:
		start_time = now() - float(s.get("elapsed", 0.0))
		if s.get("cleared", false):
			end_time = now()
	checkpoint = s.get("checkpoint", checkpoint)
	if player != null:
		player.respawn_point = checkpoint
