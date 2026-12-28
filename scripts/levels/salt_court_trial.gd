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
	Scenery.stage(self, Scenery.mood("saltgrave_cove"))
	if which == "dahan":
		Scenery.sea(self, Vector3(0, -5, 0), Vector2(160, 160), Color(0.03, 0.12, 0.18), Color(0.1, 0.3, 0.36), false)
	Game.set_meta(&"raftman_saved", true)
	room = ROOMS[which].new()
	if room is SenanRoom and "--lockkeeper" in OS.get_cmdline_user_args() and SaveFile.is_test_run():
		(room as SenanRoom).trial = true
	add_child(room)
	room.build()
	player = Player.new()
	player.name = "Player"
	player.rescue_below = -30.0
	add_child(player)
	Net.setup_level(self, player, [room.to_global(room.entry)] as Array[Vector3])
	if room is SenanRoom and (room as SenanRoom).trial:
		player.camera_yaw = PI*.5
		player.camera_pitch = .045
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)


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
