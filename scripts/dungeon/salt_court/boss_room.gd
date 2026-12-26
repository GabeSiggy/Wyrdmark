class_name BossRoom
extends Node3D
## One boss room of the Salt Court, built round its own middle: the fight floor is at y = 0 and the party
## comes in at +Z. The run places it (it may be turned), adds it to the level and then calls build().

var boss: BossBase
## Where the party arrives and leaves, seen from the room.
var entry: Vector3 = Vector3(0, 0.2, 10)
var exit: Vector3 = Vector3(0, 0, -10)
## How much ground the room takes up, in metres.
var size: Vector2 = Vector2(40, 40)


func build() -> void:
	pass
