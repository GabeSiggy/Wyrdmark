class_name GuestList
extends Resource
## Who may pass by behind the mountains, and when (title-screen spec T11).

## Seconds without a key, click or mouse move before the first one comes.
@export var first_wait: float = 40.0
## Seconds of empty mountains between two guests, at least and at most.
@export var gap := Vector2(35.0, 75.0)
@export var guests: Array[MountainGuest] = []
