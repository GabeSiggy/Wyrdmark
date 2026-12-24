class_name PartyBuffData
extends Resource
## One party buff or curse a class can bring (group roles spec G15 to G20): res://data/party_buffs/*.tres.
## Classes are not symmetric: each has its own short list (some only a curse), and a buff may only
## help some classes (a physical damage shout means nothing to a caster). Picked at your own class
## stone for now; later in a talent tree.
## A "party" buff helps every party member; a "curse" goes on enemies this member hits.
## Only the fields a buff uses are set; the rest stay 0. All numbers are [Guess] until playtested.

@export var id: StringName
@export var display_name: String = ""
@export var class_id: StringName
## What it boosts. Two buffs of the same family never stack: the strongest counts (class identity
## spec I4 to I8). [Guess] family names: physical_damage, resource_regen, health_regen,
## enemy_damage_dealt, enemy_damage_taken, enemy_slow.
@export var family: StringName = &""
## party or curse
@export var kind: StringName = &"party"
## One line for the class stone and the tooltip: what it does and when it shines.
@export_multiline var description: String = ""

@export_group("Party buff")
## Extra physical damage (weapon fighters only; casters get nothing).
@export var physical_damage: float = 0.0
## Faster Mana and Sap regeneration (casters only; Grit doesn't regenerate).
@export var mana_regen: float = 0.0
## Share of max health healed each second while in combat.
@export var regen_per_second: float = 0.0

@export_group("Curse (on enemies this member hits)")
@export var curse_seconds: float = 8.0
## Cursed enemy deals this much less damage.
@export var curse_damage_dealt_reduction: float = 0.0
## Cursed enemy takes this much more damage from everyone.
@export var curse_damage_taken: float = 0.0
## Cursed enemy moves and casts this much slower.
@export var curse_slow: float = 0.0
