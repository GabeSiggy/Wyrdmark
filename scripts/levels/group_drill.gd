class_name GroupDrill
extends Interactable
## Group Drill stone in the Training Yard (group roles spec, "Party bots", G12). E starts a drill:
## party bots fill the roles your class doesn't, party size becomes 3 and a pack of 3 Saltgrave
## trash spawns, coming back 5s after it dies. E again ends it and puts party size back to 1.

const BOT_FILES := {
	&"tank": "res://data/party/shieldbearer.tres",
	&"healer": "res://data/party/mender.tres",
	&"dps": "res://data/party/striker.tres",
}
## The drill pack: one of each kind of hit (a melee elite, a ranged harpooner, a swarm skeleton).
const PACK_FILES: Array[String] = [
	"res://data/enemies/drowned_huscarl.tres",
	"res://data/enemies/ebbwalker_harpooner.tres",
	"res://data/enemies/barrow_skeleton.tres",
]
## Where the pack stands, relative to the stone.
const PACK_OFFSETS: Array[Vector3] = [Vector3(0, 0, -12), Vector3(-3, 0, -15), Vector3(3, 0, -14)]
const RESPAWN_SECONDS := 5.0

var active: bool = false
var bots: Array[PartyBot] = []
var enemies: Array[Enemy] = []
var _respawn_timer: float = -1.0


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Scenery.block_round(self, 0.8, 3.2, Vector3.ZERO)
	var s := Sculpt.new(33)
	var gold := Color(1.0, 0.78, 0.36)
	Props.standing_stone(s, Vector3.ZERO, 3.6, 1.5, Props.STONE, "runes", gold)
	# Three shields for the three roles.
	for i in 3:
		var c: Color = [Color(0.25, 0.4, 0.6), Color(0.35, 0.55, 0.3), Color(0.65, 0.25, 0.2)][i]
		Props.shield(s, Vector3(-0.75 + i * 0.75, 0.42, 0.85 + (0.15 if i == 1 else 0.0)), 0.36, c, Color(0.85, 0.8, 0.66), Vector3(-20, 0, 0))
	s.commit(self)
	Greybox.label(self, "GROUP DRILL\nPractise your role with stand-in allies", Vector3(0, 4.3, 0), 30)


func current_prompt(_player: Player) -> String:
	return "End the group drill" if active else "Start a group drill (party of 3)"


func interact(player: Player) -> void:
	if active:
		stop()
	else:
		start(player)


## Starts the drill: bots for the two roles the player's class doesn't fill, party of 3.
func start(player: Player) -> void:
	if active:
		return
	active = true
	Game.party_size = 3
	var mine: StringName = ClassData.of(player.party_class_id()).role_id()
	var i := 0
	for role: StringName in [&"tank", &"healer", &"dps"]:
		if role == mine:
			continue
		var bot := PartyBot.from_data(load(BOT_FILES[role]) as PartyBotData)
		get_parent().add_child(bot)
		bot.global_position = player.global_position + Vector3(-2.5 + 5.0 * i, 0, 2.0)
		bots.append(bot)
		i += 1
	_spawn_pack()
	Game.announce("Group drill: you, %s and %s. Party size 3. Pull the pack when ready." % [bots[0].display_name, bots[1].display_name], Color(1.0, 0.85, 0.5))


func stop() -> void:
	if not active:
		return
	active = false
	for b in bots:
		if is_instance_valid(b):
			b.queue_free()
	bots.clear()
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	_respawn_timer = -1.0
	Game.party_size = 1
	Game.announce("Group drill over. Party size 1.", Color(1.0, 0.85, 0.5))


## Leaving the Training Yard mid-drill puts party size back to solo.
func _exit_tree() -> void:
	if active:
		Game.party_size = 1


func _spawn_pack() -> void:
	enemies.clear()
	for k in PACK_FILES.size():
		var e := Enemy.from_data(load(PACK_FILES[k]) as EnemyData)
		get_parent().add_child(e)
		e.global_position = global_position + PACK_OFFSETS[k]
		e.spawn_position = e.global_position
		e.face_toward(global_position)
		enemies.append(e)


func _process(delta: float) -> void:
	super._process(delta)
	if not active:
		return
	var alive := 0
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead:
			alive += 1
	if alive == 0:
		if _respawn_timer < 0.0:
			_respawn_timer = RESPAWN_SECONDS
			Game.log_text("Drill pack down. Another in %ds." % int(RESPAWN_SECONDS))
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn_timer = -1.0
			for e in enemies:
				if is_instance_valid(e):
					e.queue_free()
			for b in bots:
				b.reset_bot()
			_spawn_pack()
