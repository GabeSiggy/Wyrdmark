class_name SaltCourtRun
extends DungeonRun
## The Salt Court's run (specs/salt-court/spec.md), first playable version: seven bosses in three parts,
## the flood after the three in the streets, checkpoints on the way. Loot, tokens and leaving early come later.

## The order the F11 key takes you round in, and the street bosses that hold the dam.
const ORDER: Array[StringName] = [&"senan", &"morrigh", &"oran", &"brannoc", &"nine", &"dahan", &"hrafnkel"]
const STREET_BOSSES: Array[StringName] = [&"oran", &"brannoc", &"nine"]
const HAS_LOOT: Array[StringName] = [&"brannoc", &"morrigh", &"hrafnkel"]
## How close to a boss room's way in you must be to save there.
const SAVE_RANGE := 9.0
## Seconds into a fight in which a party member left outside is brought in.
const JOIN_FROM := 1.5
const JOIN_UNTIL := 6.0

## Boss id -> where the party stands when it comes in.
var entries: Dictionary[StringName, Vector3] = {}
## Boss id -> the boss.
var by_id: Dictionary[StringName, BossBase] = {}
var flooded: bool = false
## Set by the level: raises the sea. True = at once, for the testing key.
var raise_sea: Callable
## Set by the level: takes the sea out again at once (admin panel).
var lower_sea: Callable
## Set by the level: which part of the dungeon this place is in.
var area_of: Callable
## Set by the level: the water's height over the streets, and where you stand up once they are gone.
var sea_height: Callable
var high_ground: Vector3
## How far the sea wall is from the middle of the city.
var wall_at: float = 114.0
var _saved_at: StringName = &""
var _skipped_to: int = -1
var _drown: float = 0.0
var _rose_at_once: bool = false


func _init() -> void:
	dungeon_id = &"salt_court"
	title = "The Salt Court"
	level_path = Game.SALT_COURT
	loot_path = "res://data/dungeons/saltgrave/loot.tres"
	final_boss = &"hrafnkel"


## A named part of the dungeon. `checkpoint` is saved the first time you walk in.
func add_area(area: String, packs: Array, checkpoint_at: Vector3 = Vector3.INF) -> void:
	var s := add_section(area, 0.0, 0.0, packs)
	if checkpoint_at != Vector3.INF:
		s["checkpoint"] = checkpoint_at


func add_fight(b: BossBase, room_name: String, way_in: Vector3) -> void:
	add_section(room_name, 0.0, 0.0, [], b)
	by_id[b.data.id] = b
	entries[b.data.id] = way_in


func _update_section() -> void:
	var here: String = area_of.call(player.global_position)
	for i in sections.size():
		if sections[i]["name"] != here or i == current_section:
			continue
		if sections[i].has("checkpoint") and Net.is_authority():
			set_checkpoint(sections[i]["checkpoint"])
			sections[i].erase("checkpoint")
		current_section = i
		Game.announce(here, Color(0.85, 0.9, 1.0))
		return


func _run_tick(delta: float) -> void:
	# Save at a boss's door, so a lost fight starts there again.
	for id in entries:
		if id != _saved_at and not by_id[id].is_dead and not by_id[id].is_engaged and (id != &"dahan" or flooded) and player.global_position.distance_to(entries[id]) < SAVE_RANGE:
			_saved_at = id
			set_checkpoint(entries[id])
	if not flooded and STREET_BOSSES.all(func(id: StringName) -> bool: return by_id[id].is_dead):
		flood(false)


func _process(delta: float) -> void:
	super._process(delta)
	if player == null:
		return
	if flooded:
		_deep_water(delta)
	_join_the_fight()


## The doors shut when the first of you walks in. Whoever is still outside is brought in, on their own
## machine, wherever they are.
func _join_the_fight() -> void:
	if not Net.is_online() or player.is_dead or player.flying:
		return
	for b in bosses:
		if not b.is_engaged or b.is_dead or b.fight_time() < JOIN_FROM or b.fight_time() > JOIN_UNTIL:
			continue
		for s in sections:
			if s["boss"] == b and s["name"] != area_of.call(player.global_position):
				player.velocity = Vector3.ZERO
				player.global_position = entries[b.data.id] + Vector3(randf_range(-1.0, 1.0), 0.1, randf_range(-1.0, 1.0))
				Game.announce("The fight has begun. You are brought in.", Color(0.8, 0.9, 1.0))


## The streets under the sea: slow, wet, and you can't hold your breath for long.
func _deep_water(delta: float) -> void:
	var at := player.global_position
	var r := Vector2(at.x, at.z).length()
	if player.is_dead or at.y > float(sea_height.call()) - 1.2 or at.y < -20.0 or r < 26.0 or r > wall_at:
		_drown = 0.0
		return
	_drown += delta
	if _drown < 1.0:
		return
	_drown -= 1.0
	player.apply_soaked(15.0)
	player.auras.apply(&"wading", 1.5)
	player.lose_health(player.max_health * Game.dungeon_data().deep_water_share, "The sea")


## Again with `at_once` while the sea is still rising: it is in at once.
func flood(at_once: bool) -> void:
	flooded = true
	_rose_at_once = at_once
	for s in sections:
		if s["name"] == "The Streets":
			for pk: Pack in s["packs"]:
				pk.skip()
	raise_sea.call(at_once)
	Game.announce("THE DAM BREAKS! Get to higher ground!", Color(0.5, 0.85, 1.0))
	if checkpoint.y < -11.0 and checkpoint.y > -16.0:
		_saved_at = &""
		set_checkpoint(high_ground)
	Net.send_run_change(self)


## Admin panel: the sea goes out again. With all three street bosses beaten it would come straight back,
## so whoever asks for this brings one of them back first.
func drain() -> void:
	flooded = false
	lower_sea.call()
	if not Net.is_authority():
		return
	if STREET_BOSSES.all(func(id: StringName) -> bool: return by_id[id].is_dead):
		for id in STREET_BOSSES:
			by_id[id].rise_again()
	Net.send_run_change(self)


## A street boss who comes back needs dry streets.
func reset_boss(boss: BossBase) -> void:
	super.reset_boss(boss)
	if boss.data.id in STREET_BOSSES and flooded:
		drain()


func _boss_reward(boss: BossBase) -> void:
	set_checkpoint(entries[boss.data.id])
	if boss.data.id == final_boss:
		end_time = now()


func _roll_loot(boss: BossBase) -> void:
	if boss.data.id in HAS_LOOT:
		super._roll_loot(boss)
	else:
		var rewards := PackedStringArray()
		for item in Cosmetics.catalog.items:
			if item.source==CosmeticItem.Source.BOSS_KILL and item.slot==&"weapon" and item.source_id==String(boss.data.id) and Cosmetics.is_unlocked(item.id):
				var hero := ClassData.of(item.classes[0]).title if not item.classes.is_empty() else "All classes"
				rewards.append("%s  ·  %s" % [item.display_name,hero])
		var note := "No equipment dropped."
		if not rewards.is_empty():
			note = "In your Wardrobe (%s)\n%s" % [Settings.key_for(&"toggle_wardrobe"),"\n".join(rewards)]
		hud.show_loot("[b]%s is beaten![/b]\n%s" % [boss.display_name,note])


## The name of the boss room F11 took you to last.
func _skipped_name() -> String:
	for s in sections:
		if s["boss"] == by_id[ORDER[_skipped_to]]:
			return s["name"]
	return ""


## F5 opens the choice of starts instead of going to the next one.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_next_start"):
		StartWindow.show_in(get_tree())
	elif event.is_action_pressed(&"debug_skip"):
		skip_section()


## F11 goes round the bosses in order and takes the whole party along. Nobody is removed, so you can go
## round again.
func skip_section() -> void:
	if player == null:
		return
	if not Net.is_authority():
		Game.announce("Only the party leader can skip.", Color.ORANGE)
		return
	for k in ORDER.size():
		var next := (_skipped_to + 1 + k) % ORDER.size()
		if by_id[ORDER[next]].is_dead:
			continue
		_skipped_to = next
		break
	go_to_boss(by_id[ORDER[_skipped_to]])


## Dahan needs the sea in. The three street bosses need it out.
func go_to_boss(boss: BossBase) -> void:
	if not entries.has(boss.data.id):
		Game.announce("The tide gates are sealed. Read the posts on Ring Street.", Color.ORANGE)
		return
	_use_help()
	_leave_fights()
	var id := boss.data.id
	_skipped_to = ORDER.find(id)
	if id == &"dahan" and not sea_is_up():
		flood(true)
	elif id in STREET_BOSSES and flooded:
		drain()
	_saved_at = id
	set_checkpoint(entries[id])
	for m in Party.members(get_tree()):
		_stand_up(m)
	Game.announce("At %s's door" % boss.display_name, Color.ORANGE)


## In, or as good as in.
func sea_is_up() -> bool:
	return flooded and (_rose_at_once or float(sea_height.call()) > LayoutMixes.HIGH_WATER - 0.5)


func net_state() -> Dictionary:
	var s := super.net_state()
	s["flooded"] = flooded
	s["sea_up"] = sea_is_up()
	return s


func apply_net_state(s: Dictionary) -> void:
	super.apply_net_state(s)
	if s.get("flooded", false) and (not flooded or (s.get("sea_up", false) and not sea_is_up())):
		flood(s.get("sea_up", false))
	elif flooded and not s.get("flooded", false):
		drain()
