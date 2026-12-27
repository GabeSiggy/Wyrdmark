class_name GateSizes
extends Resource
## The sizes the town needs to know about a dungeon's entrance: the hole in the ground, where you can
## walk and what stops you. When the entrance's model changes size, change these and nothing else.
## Everything is in metres from the middle of the entrance, whose front looks to +z.

const FOLDER := "res://data/hub/gates/"

## The stairwell or the pond, as x and z on the ground.
@export var way_in: Rect2 = Rect2()
## How far down the stairs go.
@export var depth: float = 3.0
## The boardwalk over the pond: how wide, and how far it reaches in from the shore.
@export var boards: Vector2 = Vector2.ZERO
## Solid parts beside the way in, such as the piers under the bell.
@export var solid: Array[AABB] = []
## The height of the entrance's name.
@export var label_height: float = 5.0
## How far the bell swings or the boat rocks in each look, in degrees.
@export var swing: Array[float] = [0.35, 1.3, 2.8, 5.0]


static func of(dungeon_id: StringName) -> GateSizes:
	return load(FOLDER + dungeon_id + ".tres") as GateSizes
