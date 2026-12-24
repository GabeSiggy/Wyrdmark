class_name OghamSeerTuning
extends Resource
## Ogham Seer numbers that aren't one ability's own (res://data/tuning/ogham_seer_tuning.tres).
## All are first guesses to tune in playtests. Ability numbers are in res://data/abilities/ogham_seer/.

@export_group("Sap and the Stone Pouch")
@export var max_sap: float = 100.0
@export var sap_regen_per_second: float = 2.0
## Rest (C) refills this share of Sap per second.
@export var rest_sap_per_second: float = 0.10
@export var max_pebbles: int = 8
## One Pebble regrows every this many seconds (spec [Guess] 1.5s).
@export var pebble_regrow_seconds: float = 1.5
@export var max_dust: int = 3
## Grind turns this many Pebbles into 1 Dust (spec C9: 2).
@export var grind_pebbles: int = 2

@export_group("Aimed shots")
## A Pebble hits the first ally or enemy within this many metres of its line. [Guess]
@export var shot_width: float = 1.0
## A Pebble that hits an enemy also heals you for this share of its heal (Gabriel, 2026-12-17). [Guess] 0.4
@export var pebble_self_heal_fraction: float = 0.4

@export_group("Living Stone (passive)")
## Share of damage you deal that heals the lowest-health ally (you, when solo), by party size 1, 2, 3.
## Solo is lower so a solo Seer can still die (bot test 2026-12-17: at 30% it never dropped below 97%; at 10% it ends pulls around 55 to 85%). [Guess]
@export var living_stone_fraction_by_party_size: Array[float] = [0.1, 0.3, 0.3]

@export_group("Ogham Stone (Slate spender)")
@export var stone_pulse_seconds: float = 2.0
@export var max_stones: int = 2
## Per Birch rune: healing on each pulse to every ally within the stone's radius.
@export var birch_heal_per_pulse: float = 300.0
## Per Rowan rune: damage reduction for allies inside.
@export var rowan_damage_reduction: float = 0.05
## Per Hawthorn rune: damage on each pulse to every enemy inside.
@export var hawthorn_damage_per_pulse: float = 55.0
## Triad of Birch: harmful effects one pulse can remove (one per pulse).
@export var cleansable_auras: Array[StringName] = [&"blood_scrawl", &"grave_chill", &"strangled", &"soaked"]
## Triad of Hawthorn: roots enemies near the stone when it is raised.
@export var triad_hawthorn_root_seconds: float = 2.0
## Weave (one of each): the stone lasts this long instead.
@export var weave_stone_seconds: float = 18.0

@export_group("Return from the Mound")
@export var resurrect_health_fraction: float = 0.5
@export var resurrect_range: float = 30.0

@export_group("Lone Path (solo bonus)")
## Damage dealt bonus by party size 1, 2, 3. In groups a healer deals about 20% of a DPS class's damage (Gabriel,
## 2026-12-17). Solo, a healer kills slowly but safely: this lifts solo damage to about half the
## Stormcaller's on one target (less in packs), so clears take about 2x as long. [Guess] duo value.
@export var lone_path_damage_bonus: Array[float] = [1.1, 0.5, 0.0]
