extends "res://tests/autotest_dungeon.gd"
## Checks the Mark ladder in the real dungeon (specs/mark-ladder/spec.md): Mark scaling on trash,
## the tracker, every rotating affix firing in the Wreckers' Cove fight, and the end-of-run lines.
## Run with:
##   godot --path . res://scenes/saltgrave_barrow.tscn -- --autotest=marks --mark=7 --affixes=hardened,rallying,runeburst,wyrdfall,downpour
## Prints "MARKS OK" or lists what failed, then quits (exit code 1 on failure).

var counts: Dictionary = {}
var fails: Array[String] = []


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails.append(what)


func run() -> void:
	await wait(1.0)
	var p := player()
	var d := dungeon()
	d.affix_director.triggered.connect(func(a: StringName) -> void: counts[a] = int(counts.get(a, 0)) + 1)
	expect(Game.mark == 7, "L3 the run is at Mark 7 (got %d)" % Game.mark)
	expect(d.tracker_text().contains("Mark 7") and d.tracker_text().contains("/ 25:00"), "L4 the tracker shows the Mark and par")
	expect(d.tracker_text().contains("Rallying"), "L4 the tracker lists the affixes")
	# L3 and L10: a trash enemy's health is base x party x Mark x Hardened.
	var trash: Enemy = null
	for e in alive_enemies():
		if e is Enemy and (e as Enemy).pack != null:
			trash = e as Enemy
			break
	var want := trash.data.max_health * Game.dungeon_data().trash_health_multiplier * Game.ladder.health_scale(7) * 1.2
	expect(is_equal_approx(trash.max_health, want), "L3/L10 trash health %.0f = base x Mark 7 x Hardened (%.0f)" % [trash.max_health, want])
	# Fight the cove packs; god mode is on, so the affixes can't kill the bot.
	p.global_position = Vector3(0, 0.5, -8)
	await wait(0.5)
	await clear_enemies_near(Vector3(0, 0, -30), 30.0, 60.0)
	await shot("marks_cove")
	print("affix counts ", counts)
	expect(int(counts.get(&"runeburst", 0)) > 0, "L12 Runeburst circles appeared on trash deaths")
	expect(int(counts.get(&"rallying", 0)) > 0, "L11 Rallying healed nearby trash")
	expect(int(counts.get(&"wyrdfall", 0)) > 0, "L13 Wyrdfall struck under the player in combat")
	expect(int(counts.get(&"downpour", 0)) > 0, "L14 Downpour Soaked everyone in combat")
	# L5: a death adds the penalty to the Mark clock.
	var before := d.mark_elapsed()
	d.deaths += 1
	expect(is_equal_approx(d.mark_elapsed() - before, Game.ladder.death_penalty_seconds), "L5 a death adds %ds to the Mark clock" % int(Game.ladder.death_penalty_seconds))
	d.deaths -= 1
	# L7: god mode marks the run as testing, so it can't be timed.
	d._finish_mark()
	expect(d.assisted and not d.timed and d.upgrade == 0, "L7 a run with testing keys is untimed (+0)")
	expect("\n".join(d.mark_summary_lines()).contains("untimed"), "L17 the end screen says untimed")
	# L2 and L16 through Game.finish_run, then put the save back as it was.
	var saved_unlocked: Dictionary = Game.unlocked_marks.duplicate()
	var saved_best: Dictionary = Game.best_timed_marks.duplicate()
	var saved_pick := Game.picked_mark
	var heard: Array = []
	Game.run_finished.connect(func(id: StringName, m: int, t: bool, u: int) -> void: heard.append([id, m, t, u]))
	Game.finish_run(&"saltgrave", true, 2)
	expect(Game.unlocked_mark(&"saltgrave") >= 9 and Game.best_timed_mark(&"saltgrave") >= 7, "L2 timing Mark 7 with +2 unlocks Mark 9")
	expect(heard.size() == 1 and heard[0] == [&"saltgrave", 7, true, 2], "L16 run_finished reports dungeon, Mark, timed and upgrade")
	Game.unlocked_marks = saved_unlocked
	Game.best_timed_marks = saved_best
	Game.picked_mark = saved_pick
	Game.save_progress()
	print("MARKS OK" if fails.is_empty() else "MARKS FAILED: %s" % ", ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
