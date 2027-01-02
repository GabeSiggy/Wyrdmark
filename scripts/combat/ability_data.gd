class_name AbilityData
extends Resource

const PISTOL_SHOTS := [&"powder_run", &"chain_shot", &"dead_reckoning"]
## One player ability, stored as a .tres file under res://data/abilities/<class>/.
## Change numbers here (or in the Inspector) to tune an ability with no code change (spec C15).
## Numbers only one class uses (Grit rules, Ogham Stone pulses) live in that class's tuning file.

## Do not reorder: the .tres files store the number. New types go at the end.
## TARGETED: your locked or reticle enemy. AIMED_CONE: a cone where you face.
## SELF: on you. SLATE_SPENDER: reads the Slate and hits your target.
## AIMED_LINE: a straight shot where you face; hits the first ally or enemy on the line (Pebbles).
## GROUND: placed on the ground at the reticle (Rot Field, Ogham Stone).
enum Targeting { TARGETED, AIMED_CONE, SELF, SLATE_SPENDER, AIMED_LINE, GROUND }


## Aimed (action combat) abilities go where you face.
func is_aimed() -> bool:
	return targeting == Targeting.AIMED_CONE or targeting == Targeting.AIMED_LINE


## True when this ability reads and clears the Rune Slate.
func is_spender() -> bool:
	return targeting == Targeting.SLATE_SPENDER or spends_slate


@export var id: StringName
@export var display_name: String = ""
@export_multiline var tooltip: String = ""
## Key shown on the action bar. The real binding lives in scripts/core/input_setup.gd.
@export var key_label: String = ""
@export var color: Color = Color.WHITE

@export_group("Loadout")
## Which loadout slot it fits (classes spec C16): core, flex, spender, ultimate, interrupt,
## movement, guard, role or passive. Core abilities also fit Flex slots.
@export_enum("core", "flex", "spender", "ultimate", "interrupt", "movement", "guard", "role", "passive") var slot_kind: String = "flex"
## melee, ranged or any. Shown as a tag in the loadout screen.
@export_enum("melee", "ranged", "any") var range_style: String = "any"
## Ability ids it combos with (C21). Shown as "Pairs with" in the tooltip.
@export var pairs_with: Array[StringName] = []
## Spenders only: what each full pattern is called. Key = the rune for its Triad, or &"weave".
## The tooltip explains each one; the Slate shows the name when that pattern is ready (SP3).
@export var pattern_names: Dictionary[StringName, String] = {}

@export_group("Cost and timing")
## Cost in the class's main resource: Mana (Stormcaller), Grit (Barrow Knight) or Sap (Ogham Seer).
@export var resource_cost: float = 0.0
## Main resource gained when it lands (Drench gives mana, Barrow Cleave gives Grit).
@export var resource_gain: float = 0.0
## Ogham Seer ammo: &"pebble" or &"dust", and how many it uses.
@export var ammo: StringName = &""
@export var ammo_cost: int = 0
@export var cooldown: float = 0.0
## 0 means instant.
@export var cast_time: float = 0.0
@export var on_gcd: bool = true
@export var castable_while_moving: bool = false
## Movement abilities still work while silenced.
@export var usable_while_silenced: bool = false

@export_group("Targeting")
@export var targeting: Targeting = Targeting.TARGETED
@export var max_range: float = 40.0
@export var cone_angle_degrees: float = 90.0
## Reads the Slate even though its targeting is not SLATE_SPENDER (the Seer's Ogham Stone is placed on the ground).
@export var spends_slate: bool = false
## Using it turns on the action camera for a moment. Off for melee swings, which already go where you face.
@export var snaps_action_camera: bool = true
## Most enemies one hit can strike (0 = no limit). Barrow Cleave hits up to 3.
@export var max_targets: int = 0
## Area size in metres for ground and burst effects.
@export var radius: float = 0.0

@export_group("Effect")
## "lightning", "water", "physical", "shadow", "nature" or "none". Lightning gets the Soaked bonus and arcs.
@export var school: StringName = &"none"
## What it looks like when that isn't its school: "stone", "healing" and so on (combat look spec CL6, CL22).
@export var magic: StringName = &""
@export var damage: float = 0.0
## Healing done to an ally (or you), in health points.
@export var heal: float = 0.0
@export var applies_soaked: bool = false
## How many extra Soaked enemies the hit can jump to.
@export var chain_targets: int = 0
## Rune carved on the Rune Slate: &"tide", &"spark", &"grave", &"bone", &"blood", &"birch", &"rowan", &"hawthorn" or empty.
@export var carves_rune: StringName = &""
## Interrupts the target's cast.
@export var interrupts: bool = false
## Self buffs: shield size as a fraction of max health, damage reduction, duration.
@export var absorb_fraction: float = 0.0
@export var damage_reduction: float = 0.0
@export var heal_per_second_fraction: float = 0.0
@export var buff_duration: float = 0.0
## Damage over time: damage per tick and seconds between ticks (Marrow Rend, Rot Field). Lasts buff_duration.
@export var tick_damage: float = 0.0
@export var tick_seconds: float = 1.0
## Dashes: distance in metres, covered in dash_seconds, then the dash stops dead (no sliding).
@export var dash_distance: float = 0.0
@export var dash_seconds: float = 0.25
## Cheap tag that tells Morrigh's Devour whether this was a small hit (builder or filler).
@export var is_builder_or_filler: bool = true


## The flat speed that covers `distance` in `seconds` (classes spec C25). Pure, for tests.
static func dash_velocity(dir: Vector3, distance: float, seconds: float) -> Vector3:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01 or seconds <= 0.0:
		return Vector3.ZERO
	return flat.normalized() * (distance / seconds)
