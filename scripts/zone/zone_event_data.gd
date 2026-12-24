class_name ZoneEventData
extends Resource
## One dynamic event in an open zone (zone spec Z9 to Z18). Kinds:
##   defend   - waves attack a structure; beat every wave while it stands (Z11)
##   capture  - stand in rings to carve them; all carved before the timer (Z12)
##   champion - kill the champion before the timer (Z13)
##   kill     - kill every event enemy before the timer (Z14)

@export var id: StringName
@export var title: String = ""
## One line shown under the title on the event banner.
@export var objective: String = ""
@export var kind: StringName = &"kill"
## Name of the EventSite node in the zone scene where this happens.
@export var site: StringName
## Players inside this many metres of the site take part (Z9).
@export var radius: float = 30.0
## Seconds to finish. 0 = no timer (defend ends on its waves).
@export var time_limit: float = 0.0
## How it starts: &"timer" (after start_delay, then after each cooldown), &"squall" (when a squall
## begins and it is ready) or &"chain" (only as another event's follow-up).
@export var starts_on: StringName = &"timer"
@export var start_delay: float = 10.0
@export var cooldown: float = 60.0
## Follow-ups (Z10). Empty = none.
@export var success_next: StringName = &""
@export var fail_next: StringName = &""

@export_group("Enemies")
@export var waves: int = 1
## Seconds before the next wave comes even if the last one still lives.
@export var wave_interval: float = 20.0
@export var wave_enemies: Array[StringName] = []
## One extra enemy per extra participant, taken from this list in order (Z15).
@export var extras: Array[StringName] = []
@export var champion: StringName = &""

@export_group("Objective")
## Defend: the structure's health. Enemies that reach it hit it with their auto-attack.
@export var structure_health: float = 0.0
## Capture: seconds for one player to carve one ring. Each extra player adds carve_bonus_per_player.
@export var carve_seconds: float = 12.0
@export var carve_bonus_per_player: float = 0.5
@export var rings: int = 0
## Contribution that counts as 100% for rewards. A player's share is measured against this or
## the top score, whichever is higher, so a solo player still has to pull their weight (Z16).
@export var full_score: float = 30000.0
## Grants Waystone Stride to participants on success (Z18).
@export var stride_on_success: bool = false
