extends "res://scripts/levels/salt_court.gd"
## Opt-in Salt Court variant. The campaign scene stays available for comparison.
const Lanes = preload("lanes.gd")
const TEMPO := preload("res://data/tuning/street_tempo.tres")
var tempo := false
var short_packs := false
var tide_lock := preload("tide_lock.gd").new()
var watchman := preload("watchman.gd").new()
var weather := preload("weather.gd").new()
var extra_packs := 0

func _houses() -> void:
	super._houses()
	var before := _pack_spots.size()
	Lanes.build(self)
	add_child(weather)
	preload("districts.gd").build(kit,Lanes.SEALS,weather)
	extra_packs = _pack_spots.size() - before

func _start_play() -> void:
	super._start_play()
	if tempo and player.combat is StormcallerCombat:
		(player.combat as StormcallerCombat).enable_street_trial(TEMPO)
		if "--storm-gear" in OS.get_cmdline_user_args():
			(player.combat as StormcallerCombat).enable_gear_trial()
	add_child(tide_lock)
	tide_lock.build(self, Lanes.SEALS)
	watchman.prepare()
	add_child(watchman)
	weather.start(watchman)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if SaveFile.is_test_run() and "--street-trial" in args and not Net.is_online() and Game.group_size() == 1:
		Game.level_seed = 29
		seed(Game.level_seed)
		Game.gear_tier = 2
		tempo = "--storm-tempo" in args
		short_packs = tempo or "--short-packs" in args
	super._ready()


func _packs() -> void:
	super._packs()
	if not short_packs:
		return
	for child in get_children():
		if child is Pack:
			for foe: EnemyBase in child.members():
				foe.max_health *= float(TEMPO.get_meta("health_share"))
				foe.health = foe.max_health


func _unhandled_key_input(event: InputEvent) -> void:
	if not tempo or not player or not player.combat is StormcallerCombat:
		return
	var caster := player.combat as StormcallerCombat
	if not caster.kit or Settings.is_menu_open() or GameWindow.open_count > 0:
		return
	if not event.is_pressed() or event.is_echo() or event.keycode not in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		return
	get_viewport().set_input_as_handled()
	if player.in_combat() or player.is_dead or caster.casting != null:
		Game.announce("Change equipment between fights.", Color.ORANGE)
		return
	caster.kit.cycle(event.keycode == KEY_BRACKETLEFT)
