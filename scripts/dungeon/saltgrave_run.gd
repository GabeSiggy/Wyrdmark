class_name SaltgraveRun
extends DungeonRun
## What is Saltgrave Barrow's own in a run: its feats, the tide on the stair and the Causeway waves.

## Driftwood and debris tops: a player standing on one is safe from Causeway waves.
var wave_shelters: Array[AABB] = []
var stair_water: WaterZone
var _wave_timer: float = 12.0


func _init() -> void:
	dungeon_id = &"saltgrave"
	title = "Saltgrave Barrow"
	level_path = Game.SALTGRAVE
	loot_path = "res://data/dungeons/saltgrave/loot.tres"
	final_boss = &"hrafnkel"
	feat_book = SaltgraveFeats.FEATS
	assisted_note = "Low Tide and the Mark timer are off"


func _start_feats() -> void:
	if Game.party_size == 1:
		feats[&"restless_no_more"] = &"n/a"


## The Low Tide feat's limit for this start (D47).
func low_tide_limit() -> float:
	return Game.dungeon_data().low_tide_seconds + float(start["extra_seconds"])


func _member_died() -> void:
	fail_feat(&"low_tide")


func _use_help() -> void:
	super._use_help()
	fail_feat(&"low_tide")


func _run_tick(delta: float) -> void:
	# Causeway waves: a wave crosses the path every 12s and knocks you sideways into the water.
	if current_section >= 0 and sections[current_section]["name"] == "The Unsworn Causeway" and not player.is_dead:
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_timer = _wave_interval()
			_wave()


func _wave() -> void:
	var at := Vector3(-14.0, 0.0, player.global_position.z)
	Game.log_text("A wave rolls over the causeway!")
	Telegraph.line(get_parent(), at, Vector3.RIGHT, 28.0, 4.0, 2.0, _wave_hit, Color(0.3, 0.6, 1.0))


func _wave_hit(tg: Telegraph) -> void:
	Fx.disc(get_parent(), tg.global_position + Vector3(14, 0, 0), 4.0, Fx.WATER_COLOR, 0.6)
	for p in Party.in_telegraph(get_tree(), tg):
		if on_wave_shelter(p.global_position):
			if p == player:
				Game.log_text("The wave washes under your driftwood.")
			continue
		p.take_damage(_wave_damage() * Game.enemy_damage_scale(), &"water", "Causeway wave")
		p.knockback(p.global_position + Vector3(-1, 0, 0), 9.0)
		p.apply_soaked(15.0)


## True when feet at `pos` stand on top of a driftwood log or other wave shelter.
func on_wave_shelter(pos: Vector3) -> bool:
	return ShelterCheck.stands_on(wave_shelters, pos)


func _wave_damage() -> float:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	return d.causeway_wave_damage


func _wave_interval() -> float:
	var d := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	return d.causeway_wave_interval


# ---------------------------------------------------------------- bosses and feats

func _on_boss_event(event_name: StringName, info: Dictionary) -> void:
	match event_name:
		&"wreckage_lost":
			fail_feat(&"shipshape")
		&"ability_devoured":
			if not info.get("small", true):
				fail_feat(&"starved")
		&"feast_fed":
			fail_feat(&"starved")
		&"skeleton_rose":
			fail_feat(&"restless_no_more")
		&"stormbrand_chained":
			fail_feat(&"grounded")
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
	grant_blessing(&"seers_blessing")
	if perfect:
		complete_feat(&"seers_path")


func _boss_reward(boss: BossBase) -> void:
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
			complete_feat(&"restless_no_more")
			fail_feat(&"written_in_time")
			end_time = now()
			if elapsed() <= low_tide_limit() and deaths == 0 and not assisted:
				complete_feat(&"low_tide")
			else:
				fail_feat(&"low_tide")
