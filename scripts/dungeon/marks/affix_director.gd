class_name AffixDirector
extends Node
## Runs this run's live affixes (mark ladder spec L11 to L14). A child of DungeonRun.
## Hardened and Crowned are plain number changes and live in Game.affix_scale() instead.
## Every number comes from data/difficulty/marks.tres.

## Fires for each affix effect, so autotests can count them: &"rallying", &"runeburst", &"wyrdfall", &"downpour".
signal triggered(affix: StringName)

var run: DungeonRun
var ladder: MarkLadder
var _wyrdfall_timer: float = 0.0
var _downpour_timer: float = 0.0


func _ready() -> void:
	ladder = Game.ladder
	_wyrdfall_timer = ladder.affix_value(&"wyrdfall", "interval", 12.0)
	_downpour_timer = ladder.affix_value(&"downpour", "interval", 6.0)
	if Game.has_affix(&"rallying") or Game.has_affix(&"runeburst"):
		get_tree().node_added.connect(_on_node_added)
		for n in get_tree().get_nodes_in_group(&"enemies"):
			_on_node_added(n)


func _level() -> Node:
	return run.get_parent() if run != null else get_parent()


## Someone in the party is alive and fighting.
func _party_fighting() -> bool:
	for p in Party.alive(get_tree()):
		if p.in_combat():
			return true
	return false


func _on_node_added(n: Node) -> void:
	var e := n as Enemy
	if e != null and not e.died.is_connected(_on_enemy_died):
		e.died.connect(_on_enemy_died)


## Only pack trash sets off death affixes, not summoned adds (Hunt ghosts, skeletons), so a boss
## fight never turns into a chain of bursts.
func _on_enemy_died(e: EnemyBase) -> void:
	var trash := e as Enemy
	if not Net.is_authority() or trash == null or trash.pack == null:
		return
	if Game.has_affix(&"rallying"):
		_rally(trash)
	if Game.has_affix(&"runeburst"):
		_runeburst(trash.global_position)


func _rally(dead: Enemy) -> void:
	var radius := ladder.affix_value(&"rallying", "radius", 10.0)
	var share := ladder.affix_value(&"rallying", "heal_share", 0.15)
	var healed := 0
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or e == dead or e.is_dead or not e.visible:
			continue
		if e.global_position.distance_to(dead.global_position) <= radius:
			e.heal(e.max_health * share)
			Fx.disc(_level(), e.global_position, 1.2, Color(1.0, 0.75, 0.3), 0.4)
			healed += 1
	if healed > 0:
		triggered.emit(&"rallying")


func _runeburst(at: Vector3) -> void:
	var radius := ladder.affix_value(&"runeburst", "radius", 4.0)
	var delay := ladder.affix_value(&"runeburst", "delay", 2.5)
	Telegraph.circle(_level(), at, radius, delay, _runeburst_hit, Color(0.95, 0.4, 1.0))
	triggered.emit(&"runeburst")


func _runeburst_hit(tg: Telegraph) -> void:
	Fx.disc(_level(), tg.global_position, ladder.affix_value(&"runeburst", "radius", 4.0), Color(0.95, 0.4, 1.0), 0.5)
	_hit_if_inside(tg, ladder.affix_value(&"runeburst", "damage", 600.0), "Runeburst")


func _hit_if_inside(tg: Telegraph, damage: float, source: String) -> void:
	for p in Party.in_telegraph(get_tree(), tg):
		p.take_damage(damage * Game.enemy_damage_scale(), &"arcane", source)


func _process(delta: float) -> void:
	# Online, the host runs the affixes for everyone.
	if not Net.is_authority() or not _party_fighting():
		return
	if Game.has_affix(&"wyrdfall"):
		_wyrdfall_timer -= delta
		if _wyrdfall_timer <= 0.0:
			_wyrdfall_timer = ladder.affix_value(&"wyrdfall", "interval", 12.0)
			for p in Party.alive(get_tree()):
				_wyrdfall(p)
			triggered.emit(&"wyrdfall")
	if Game.has_affix(&"downpour"):
		_downpour_timer -= delta
		if _downpour_timer <= 0.0:
			_downpour_timer = ladder.affix_value(&"downpour", "interval", 6.0)
			_downpour()


func _wyrdfall(p: Player) -> void:
	var radius := ladder.affix_value(&"wyrdfall", "radius", 3.0)
	var delay := ladder.affix_value(&"wyrdfall", "delay", 2.0)
	Telegraph.circle(_level(), p.global_position, radius, delay, _wyrdfall_hit, Color(1.0, 0.85, 0.3))


func _wyrdfall_hit(tg: Telegraph) -> void:
	Fx.disc(_level(), tg.global_position, ladder.affix_value(&"wyrdfall", "radius", 3.0), Color(1.0, 0.85, 0.3), 0.5)
	_hit_if_inside(tg, ladder.affix_value(&"wyrdfall", "damage", 800.0), "Wyrdfall")


func _downpour() -> void:
	var radius := ladder.affix_value(&"downpour", "radius", 30.0)
	var seconds := ladder.affix_value(&"downpour", "soak_seconds", 8.0)
	var members := Party.alive(get_tree())
	for p in members:
		p.apply_soaked(seconds)
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead or not e.visible or e is TrainingDummy:
			continue
		if members.any(func(p: Player) -> bool: return e.global_position.distance_to(p.global_position) <= radius):
			e.apply_soaked(seconds)
	Game.log_text("Downpour: everyone is Soaked.")
	triggered.emit(&"downpour")
