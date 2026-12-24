class_name ZoneShelter
extends Node3D
## A place that keeps the squall's rain off (zone spec Z7): a rune cairn or the Shieling's roof.
## Cairns are also stone: ground effects placed in their ring last longer (Z8).

@export var is_cairn: bool = true


func _ready() -> void:
	add_to_group(&"zone_shelters")
