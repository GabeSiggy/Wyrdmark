extends Node3D
## Test room for one Salt Court boss at a time, with the same rooms the dungeon uses.
##   godot --path . res://scenes/salt_court_trial.tscn -- --room=oran
## Rooms: senan, nine, oran, dahan. When everyone is dead the fight resets after 3 seconds and you stand up again.

const ROOMS: Dictionary[String, Script] = {
	"senan": preload("res://scripts/dungeon/salt_court/senan_room.gd"),
	"nine": preload("res://scripts/dungeon/salt_court/nine_room.gd"),
	"oran": preload("res://scripts/dungeon/salt_court/oran_room.gd"),
	"dahan": preload("res://scripts/dungeon/salt_court/dahan_room.gd"),
}
const STAND_UP_AFTER := 3.0

var room: BossRoom
var player: Player
var _down: float = 0.0


func _ready() -> void:
	var which := "oran"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--room="):
			which = a.trim_prefix("--room=")
	if Game.forced_start == &"party_sluice":
		which = "senan"
	Scenery.stage(self, Scenery.mood("saltgrave_cove"))
	if which == "dahan":
		Scenery.sea(self, Vector3(0, -5, 0), Vector2(160, 160), Color(0.03, 0.12, 0.18), Color(0.1, 0.3, 0.36), false)
	Game.set_meta(&"raftman_saved", true)
	room = ROOMS[which].new()
	if room is SenanRoom and (Game.forced_start == &"party_sluice" or ("--lockkeeper" in OS.get_cmdline_user_args() and SaveFile.is_test_run())):
		(room as SenanRoom).trial = true
	add_child(room)
	room.build()
	player = Player.new()
	player.name = "Player"
	player.rescue_below = -30.0
	add_child(player)
	var starts: Array[Vector3] = [room.to_global(room.entry)]
	if Game.forced_start == &"party_sluice":
		for z in [-2,2,-4,4]:
			starts.append(starts[0] + Vector3(0,0,z))
	Net.setup_level(self, player, starts)
	if room is SenanRoom and (room as SenanRoom).trial:
		player.camera_yaw = PI*.5
		player.camera_pitch = .045
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)
	if Game.forced_start == &"party_sluice":
		Game.announce("Great Sluice    •    F6 returns the party to the Yard.", Color.WHITE)


func _input(event: InputEvent) -> void:
	if Game.forced_start == &"party_sluice" and Net.is_authority() and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F6,KEY_F12]:
		get_viewport().set_input_as_handled()
		Game.change_level(Game.TRAINING_YARD,0)


func _process(delta: float) -> void:
	if not Net.is_authority() or not Party.all_dead(Party.members(get_tree())):
		_down = 0.0
		return
	_down += delta
	if _down < STAND_UP_AFTER:
		return
	_down = 0.0
	room.boss.reset_boss()
	for m in Party.members(get_tree()):
		if m is RemotePlayer:
			Net.send_respawn(m.peer_id, room.to_global(room.entry), &"")
		else:
			Net.respawn_local(room.to_global(room.entry), &"")
