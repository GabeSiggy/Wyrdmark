class_name CombatLookTuning
extends Resource
## Sizes, times and limits for zone marks and hit looks (combat look spec). Looks only: nothing here
## changes damage or range.

@export_group("Zone marks")
@export var edge_width: float = 0.07
## Size of the small signs along the edge, in metres.
@export var sign_size: float = 0.62
## About this many metres of edge for each sign.
@export var sign_spacing: float = 3.2
@export var live_strength: float = 0.85
@export var aim_strength: float = 1.0
## A friend's zone, next to your own (CL7).
@export var friend_strength: float = 0.5
## How long the mark of an instant ability stays.
@export var cast_mark_seconds: float = 0.55
## The cracked ground after a hidden boss attack (CL13).
@export var crack_seconds: float = 1.3

@export_group("Hits")
@export var hit_seconds_apart: float = 0.12
@export var most_hits: int = 24
@export var small_hit_size: float = 1.7
@export var big_hit_size: float = 2.7
## Own marks (C) are drawn this much bigger, because their pieces are small.
@export var own_mark_growth: float = 1.25
@export var crit_growth: float = 1.25
@export var flash_seconds: float = 0.13
@export var trace_seconds: float = 0.65
@export var ground_mark_seconds: float = 0.9
