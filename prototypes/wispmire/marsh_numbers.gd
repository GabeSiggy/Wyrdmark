class_name MarshNumbers
extends Resource
## The numbers of the open Wispmire you may want to change. They live in marsh_numbers.tres.

## How many great lamps raise the queen's hill (OM8).
@export var lights_needed: int = 3
## How long you can stand in the bog before it has you (OM7).
@export var sink_seconds: float = 1.4
## The part of your health it takes.
@export var sink_damage: float = 0.08
## How far a lamp you lit holds the fog back, in metres (OM6).
@export var lamp_clear: float = 9.0
## The same for a dead boss's lamp.
@export var great_lamp_clear: float = 14.0
## How long you lie there after a death.
@export var wake_seconds: float = 3.0
