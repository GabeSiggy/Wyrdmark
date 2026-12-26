class_name TutorialData
extends Resource
## The Training Yard tutorial steps (settings spec S16 to S20), in res://data/ui/tutorial.tres.
## Each step is a dictionary:
##   "id": short name, "goal": what finishes it (see TrainingTutorial), "text": what to tell the player,
##   "marker": optional Vector3 for the beacon, "seconds": optional, finishes the step by itself after
##   this long (for "read this" steps, so controller players never get stuck).
## Text can use {key:action} for the bound key, {slot:N} / {slotkey:N} for the class's ability in bar
## slot N (0 to 9) and its key, {kind:K} / {kindkey:K} for the slotted ability of kind K (interrupt,
## movement), and {spender} / {spenderkey} for the class's Rune Slate spender.

@export var steps: Array[Dictionary] = []
## How close (metres) counts as reaching a beacon.
@export var reach_radius: float = 2.5
## Camera turn (radians) that counts as "looked around".
@export var look_radians: float = 1.5
## Practice telegraphs: radius, fill time and gap between them. They never deal damage (S18).
@export var practice_radius: float = 3.0
@export var practice_seconds: float = 2.0
@export var practice_gap: float = 1.5
## The casting dummy's practice cast length (seconds) and where it stands.
@export var cast_seconds: float = 4.0
@export var casting_dummy_position: Vector3 = Vector3(9, 0, 2)
## Seconds the "well done" line shows between steps.
@export var done_flash_seconds: float = 1.2
