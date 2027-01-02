class_name MountainGuest
extends Resource
## One boss that may pass by behind the mountains on the title screen (title-screen spec T11).
## The files are in data/stage/guests/, and data/stage/guests.tres says who may come and when.

@export var id: StringName = &""
## The boss's model. A guest whose file is not in the project stays away.
@export_file("*.glb") var model: String = ""
## How tall the model is in its own file, and how tall it stands behind the mountains, in metres.
@export var model_height: float = 2.5
@export var height: float = 130.0
## Where it comes from and goes to, in degrees to the right of the Great Hawthorn's north, and how far away.
## The same place twice means that it rises, stays and sinks again.
@export var from_degrees: float = 10.0
@export var to_degrees: float = 26.0
@export var distance: float = 640.0
## How deep its feet are below the water, behind the hills.
@export var sunk: float = 12.0
@export var seconds: float = 26.0
## What it does all the way, and once halfway ("" for nothing). Giants move slowly.
@export var move: StringName = &"walk"
@export var move_speed: float = 0.3
@export var halfway: StringName = &""
@export var halfway_speed: float = 0.35
## Share of the time it stands still and looks out over the lake.
@export_range(0.0, 0.6) var pause: float = 0.0
## The parts that glow, by the name of their material, and their colour.
@export var lit: PackedStringArray = ["Eyes"]
@export var eyes := Color(0.75, 0.95, 1.0)
