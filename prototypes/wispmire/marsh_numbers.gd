class_name MarshNumbers
extends Resource
## The numbers of the open Wispmire you may want to change. They live in marsh_numbers.tres.

## How far you see through the fog, in metres (OM2).
@export var sight: float = 19.0
## The queen's extra health for every boss still alive: 0.2 is a fifth more (OM8).
@export var vow_health: float = 0.2
## How far a lamp you lit holds the fog back, in metres (OM6).
@export var lamp_clear: float = 9.0
## The same for a dead boss's lamp.
@export var great_lamp_clear: float = 14.0
## How long you lie there after a death.
@export var wake_seconds: float = 3.0
