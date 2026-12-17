class_name AbilityData
extends Resource
## One player ability, stored as a .tres file under res://data/abilities/.
## Change numbers here (or in the Inspector) to tune an ability with no code change (spec C15).

enum Targeting { TARGETED, AIMED_CONE, SELF, SLATE_SPENDER }


## Aimed (action combat) abilities go where you face, so using one snaps on the action camera.
func is_aimed() -> bool:
	return targeting == Targeting.AIMED_CONE

@export var id: StringName
@export var display_name: String = ""
@export_multiline var tooltip: String = ""
## Key shown on the action bar. The real binding lives in scripts/core/input_setup.gd.
@export var key_label: String = ""
@export var color: Color = Color.WHITE

@export_group("Cost and timing")
@export var mana_cost: float = 0.0
@export var mana_gain: float = 0.0
@export var cooldown: float = 0.0
## 0 means instant.
@export var cast_time: float = 0.0
@export var on_gcd: bool = true
@export var castable_while_moving: bool = false

@export_group("Targeting")
@export var targeting: Targeting = Targeting.TARGETED
@export var max_range: float = 40.0
@export var cone_angle_degrees: float = 90.0

@export_group("Effect")
## "lightning", "water" or "none". Lightning gets the Soaked bonus and chains.
@export var school: StringName = &"none"
@export var damage: float = 0.0
@export var applies_soaked: bool = false
## How many extra Soaked enemies the hit can jump to.
@export var chain_targets: int = 0
## Rune carved on the Rune Slate: &"tide", &"spark" or empty.
@export var carves_rune: StringName = &""
## Interrupts the target's cast (Thunderclap).
@export var interrupts: bool = false
## Self buffs: shield size as a fraction of max health, damage reduction, duration.
@export var absorb_fraction: float = 0.0
@export var damage_reduction: float = 0.0
@export var heal_per_second_fraction: float = 0.0
@export var buff_duration: float = 0.0
## Riptide: dash distance in metres.
@export var dash_distance: float = 0.0
## Cheap tag that tells Morrigh's Devour whether this was a small hit (builder or filler).
@export var is_builder_or_filler: bool = true
