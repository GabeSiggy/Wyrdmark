class_name DungeonRun
extends Node
## Run state for Saltgrave Barrow: sections, checkpoints, wipes, the clear timer,
## feats and Wyrd luck, loot, the tide in each area and the Causeway waves.

const FEATS := {
	&"shipshape": ["Shipshape", "Kill Brannoc before any Wreckage pile floats away"],
	&"seers_path": ["Seer's Path", "Finish the Stonecircle without a wrong stone"],
	&"starved": ["Starved", "Morrigh's Devours only ever eat builders or fillers"],
	&"unbroken_hunt": ["Unbroken Hunt", "Never set down or lose the Hunt Rune before phase 3"],
	&"restless_no_more": ["Restless No More", "Groups only (no Barrow Skeleton rises)"],
	&"grounded": ["Grounded", "No Stormbrand hits you while Soaked"],
	&"written_in_time": ["Written in Time", "Carve Hrafnkel's whole name within 30s of phase 3"],
	&"low_tide": ["Low Tide", "Full clear in under 20 minutes with no deaths"],
}

var sections: Array[Dictionary] = []
var checkpoint: Vector3
var player: Player
var hud: Hud
var loot_table: LootTable
var bosses: Array[BossBase] = []
var feats: Dictionary = {}
var start_time: float = 0.0
var end_time: float = -1.0
## Driftwood and debris tops: a player standing on one is safe from Causeway waves.
var wave_shelters: Array[AABB] = []
## Every item won this run, as BBCode lines, for the end-of-run screen.
var run_loot: Array[String] = []
var deaths: int = 0
var assisted: bool = false
var seers_blessing: bool = false
var current_section: int = -1
var stair_water: WaterZone
var _wave_timer: float = 12.0
## Mark ladder (specs/mark-ladder/spec.md): par time, the Mark gain when the run ends, the live affixes.
var par_seconds: float = 0.0
var upgrade: int = 0
var timed: bool = false
var affix_director: AffixDirector
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(&"dungeon_run")
	_rng.randomize()
	loot_table = load("res://data/dungeons/saltgrave/loot.tres")
	start_time = now()
	for id in FEATS:
		feats[id] = &"open"
	if Game.party_size == 1:
		feats[&"restless_no_more"] = &"n/a"
	par_seconds = Game.ladder.par_for(&"saltgrave")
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
	p.died.connect(_on_player_died)


## Adds a section of the route. `z_start` > `z_end` because the route runs toward -Z.
func add_section(section_name: String, z_start: float, z_end: float, packs: Array, boss: BossBase = null) -> void:
	sections.append({"name": section_name, "z_start": z_start, "z_end": z_end, "packs": packs, "boss": boss})
	if boss != null:
		bosses.append(boss)
		boss.defeated.connect(_on_boss_defeated)
		boss.event.connect(_on_boss_event)


func feats_done() -> int:
	var n := 0
	for id in feats:
		if feats[id] == &"done":
			n += 1
	return n


func complete_feat(id: StringName) -> void:
	if feats.get(id) == &"open":
		feats[id] = &"done"
		Game.announce("Feat complete: %s! (+1.25%% recipe luck this run)" % FEATS[id][0], Color(1.0, 0.85, 0.3))


func fail_feat(id: StringName) -> void:
	if feats.get(id) == &"open":
		feats[id] = &"failed"
		Game.log_text("Feat failed: %s" % FEATS[id][0])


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
		lines.append("SALTGRAVE BARROW (%s)  %s / %s%s" % [Game.mark_title(), _clock(mt), _clock(par_seconds),
			"  OVER PAR" if mt > par_seconds else ""])
		if not Game.active_affixes.is_empty():
			lines.append("Affixes: " + affix_names())
	else:
		lines.append("SALTGRAVE BARROW (Normal)  %s" % _clock(t))
	if current_section >= 0:
		lines.append(sections[current_section]["name"])
	if end_time > 0.0:
		lines.append("CLEARED! Use the portal to return.")
	lines.append("")
	lines.append("FEATS  (%d done, +%.2f%% recipe luck)" % [feats_done(), feats_done() * 1.25])
	for id in FEATS:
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
		lines.append("%s %s%s" % [mark, FEATS[id][0], suffix])
	lines.append("")
	lines.append("Wyrd: %d clears (+%.2f%%)  Deaths: %d" % [Game.total_clears(), Game.total_clears() * 0.05, deaths])
	if assisted:
		lines.append("(testing keys used: Low Tide and the Mark timer are off)")
	return "\n".join(lines)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if player == null:
		return
	# Testing switches count as help, so the Low Tide feat is off for this run.
	if not assisted and (Game.debug_god_mode or Game.debug_damage_multiplier != 1.0 or Game.debug_one_shot):
		assisted = true
		fail_feat(&"low_tide")
	_update_section()
	# Causeway waves: a wave crosses the path every 12s and knocks you sideways into the water.
	if current_section >= 0 and sections[current_section]["name"] == "The Unwritten Causeway" and not player.is_dead:
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_timer = _wave_interval()
			_wave()


func _update_section() -> void:
	var z := player.global_position.z
	for i in sections.size():
		var s := sections[i]
		if z <= s["z_start"] and z > s["z_end"]:
			if i != current_section:
				current_section = i
				Game.announce(s["name"], Color(0.85, 0.9, 1.0))
			return


func _wave() -> void:
	var at := Vector3(-14.0, 0.0, player.global_position.z)
	Game.log_text("A wave rolls over the causeway!")
	Telegraph.line(get_parent(), at, Vector3.RIGHT, 28.0, 4.0, 2.0, _wave_hit, Color(0.3, 0.6, 1.0))


func _wave_hit(tg: Telegraph) -> void:
	Fx.disc(get_parent(), tg.global_position + Vector3(14, 0, 0), 4.0, Fx.WATER_COLOR, 0.6)
	if player != null and not player.is_dead and tg.contains(player.global_position):
		if on_wave_shelter(player.global_position):
			Game.log_text("The wave washes under your driftwood.")
			return
		player.take_damage(_wave_damage() * Game.enemy_damage_scale(), &"water", "Causeway wave")
		player.knockback(player.global_position + Vector3(-1, 0, 0), 9.0)
		player.apply_soaked(15.0)


## True when feet at `pos` stand on top of a driftwood log or other wave shelter.
func on_wave_shelter(pos: Vector3) -> bool:
	return ShelterCheck.stands_on(wave_shelters, pos)


# ---------------------------------------------------------------- wipes

func _on_player_died() -> void:
	deaths += 1
	fail_feat(&"low_tide")
	await get_tree().create_timer(3.0).timeout
	# Reset whatever was fighting: engaged bosses and packs in combat (dungeon spec D3).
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
	player.respawn_point = checkpoint
	player.respawn()
	player.combat.reset_for_respawn()
	if seers_blessing:
		player.auras.apply(&"seers_blessing", INF)


func set_checkpoint(at: Vector3) -> void:
	checkpoint = at
	player.respawn_point = at
	Game.log_text("Checkpoint reached.")


# ---------------------------------------------------------------- bosses and feats

func _on_boss_event(event_name: StringName, info: Dictionary) -> void:
	match event_name:
		&"wreckage_lost":
			fail_feat(&"shipshape")
		&"ability_devoured":
			if not info.get("small", true):
				fail_feat(&"starved")
		&"hunt_rune_dropped":
			fail_feat(&"unbroken_hunt")
		&"stormbrand_hit_soaked":
			fail_feat(&"grounded")
		&"name_complete":
			if float(info.get("time", 999.0)) <= 30.0:
				complete_feat(&"written_in_time")
			else:
				fail_feat(&"written_in_time")


func on_stone_circle(perfect: bool) -> void:
	seers_blessing = true
	player.auras.apply(&"seers_blessing", INF)
	if perfect:
		complete_feat(&"seers_path")


func _on_boss_defeated(boss: BossBase) -> void:
	match boss.data.id:
		&"brannoc":
			complete_feat(&"shipshape")
			set_checkpoint(Vector3(0, 0.2, -97))
		&"morrigh":
			complete_feat(&"starved")
			set_checkpoint(Vector3(0, 0.2, -243))
		&"hrafnkel":
			var h := boss as Hrafnkel
			if h._rune_ever_picked:
				complete_feat(&"unbroken_hunt")
			else:
				fail_feat(&"unbroken_hunt")
			complete_feat(&"grounded")
			fail_feat(&"written_in_time")
			end_time = now()
			if elapsed() <= 1200.0 and deaths == 0 and not assisted:
				complete_feat(&"low_tide")
			else:
				fail_feat(&"low_tide")
			Game.record_clear()
			_finish_mark()
	_roll_loot(boss)
	if boss.data.id == &"hrafnkel":
		_finish_run(boss)


## Works out the Mark gain (L6, L7) and reports the result (L16).
func _finish_mark() -> void:
	timed = Game.mark >= 1 and not assisted and mark_elapsed() < par_seconds
	upgrade = Game.ladder.upgrade_for(mark_elapsed(), par_seconds) if timed else 0
	Game.finish_run(&"saltgrave", timed, upgrade)
	if Game.mark >= 1:
		if timed:
			Game.announce("In time! Mark %d +%d: Mark %d is open." % [Game.mark, upgrade, mini(Game.mark + upgrade, Game.ladder.max_mark)], Color(0.6, 1.0, 0.6))
		else:
			Game.announce("Over time. Your loot is yours, but the Mark doesn't go up.", Color(1.0, 0.7, 0.4))


func _roll_loot(boss: BossBase) -> void:
	var result := LootRoller.roll(loot_table, String(boss.data.id), Game.mark, feats_done(), Game.total_clears(), Game.won_recipes, _rng, Game.party_size)
	var won: String = result["recipe_won"]
	if won != "":
		Game.won_recipes.append(won)
	var lost := 0
	for it: Dictionary in result["items"]:
		run_loot.append(LootRoller.describe(it))
		if not Game.bag.add(it):
			lost += 1
	Game.save_progress()
	var text := "[b]Loot from %s[/b]  (saved to your bag, B to open)\n" % boss.display_name + "\n".join(result["lines"])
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
	Game.announce("Saltgrave Barrow cleared in %d:%02d! A portal home has opened." % [int(t) / 60, int(t) % 60], Color(0.6, 1.0, 0.6))
	var portal := Portal.new()
	portal.destination = &"training_yard"
	portal.title = "Return to the Training Yard"
	get_parent().add_child(portal)
	portal.global_position = boss.arena_center + Vector3(0, 0, 6)
	hud.show_summary(summary_text())


## The end-of-run screen: time, deaths, every feat done or failed this run, and the loot.
func summary_text() -> String:
	var t := elapsed()
	var lines: Array[String] = []
	lines.append("[b][font_size=22]Saltgrave Barrow cleared[/font_size][/b]")
	lines.append("Time %d:%02d    Deaths %d    %s, %d player%s%s" % [int(t) / 60, int(t) % 60, deaths,
		Game.mark_title(), Game.party_size, "" if Game.party_size == 1 else "s",
		"    [color=#ff9a2e](testing keys used)[/color]" if assisted else ""])
	lines.append_array(mark_summary_lines())
	lines.append("")
	lines.append("[b]Feats this run[/b]  (%d done, +%.2f%% recipe luck)" % [feats_done(), feats_done() * 1.25])
	for id in FEATS:
		var st: StringName = feats[id]
		match st:
			&"done":
				lines.append("[color=#7fe07f]DONE    %s[/color]" % FEATS[id][0])
			&"n/a":
				lines.append("[color=#778]n/a     %s (groups only)[/color]" % FEATS[id][0])
			_:
				lines.append("[color=#ff7070]FAILED  %s[/color]  [color=#9aa]%s[/color]" % [FEATS[id][0], FEATS[id][1]])
	lines.append("")
	lines.append("[b]Loot this run[/b]")
	if run_loot.is_empty():
		lines.append("[color=#9aa]Nothing this time.[/color]")
	lines.append_array(run_loot)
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


## Clears the current section's trash and moves you to the next section.
func skip_section() -> void:
	if player == null or player.is_dead:
		return
	var i := maxi(current_section, 0)
	assisted = true
	fail_feat(&"low_tide")
	for pk: Pack in sections[i]["packs"]:
		pk.skip()
	if i + 1 < sections.size():
		var z: float = sections[i + 1]["z_start"] - 2.0
		player.global_position = Vector3(0, 1.0, z)
		Game.announce("Skipped to " + sections[i + 1]["name"], Color.ORANGE)


func _wave_damage() -> float:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	return d.causeway_wave_damage


func _wave_interval() -> float:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	return d.causeway_wave_interval
