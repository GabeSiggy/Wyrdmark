extends Node3D
## An empty level for the boss room tests: light, a player and the screen. Loads much faster than the
## training yard. The test itself adds the room.


func _ready() -> void:
	Scenery.stage(self, Scenery.mood("saltgrave_stair"))
	Scenery.block(self, Vector3(10, 1, 10), Vector3(0, -0.5, 0))
	var player := Player.new()
	player.name = "Player"
	add_child(player)
	Net.setup_level(self, player, [Vector3(0, 0.3, 0)] as Array[Vector3])
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)
