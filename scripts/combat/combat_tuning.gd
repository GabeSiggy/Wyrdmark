class_name CombatTuning
extends Resource
## Shared combat numbers (res://data/tuning/combat_tuning.tres). All are first guesses to tune in playtests.

@export_group("Global")
@export var base_gcd: float = 1.5
@export var gcd_floor: float = 0.75
@export var haste: float = 0.0
@export var crit_chance: float = 0.10
@export var crit_multiplier: float = 1.5
@export var rune_fade_seconds: float = 10.0
@export var out_of_combat_seconds: float = 5.0

@export_group("Gear level (testing until real gear exists)")
## F7 cycles these. Player damage is multiplied by the power; max health by 0.5 + 0.5 x power.
## The boss kill times in the dungeon spec are aimed at BiS (power 1.0).
@export var gear_tier_names: Array[String] = ["White", "Green", "Blue", "Purple", "Best in slot"]
@export var gear_tier_power: Array[float] = [0.5, 0.6, 0.75, 0.9, 1.0]

@export_group("Admin panel")
## Free fly: metres a second at speed x1, and what the speed buttons multiply it by.
@export var fly_speed: float = 14.0
@export var fly_speeds: Array[float] = [1.0, 3.0, 8.0]
## How far "Kill everything near me" and "Bring back enemies near me" reach, in metres.
@export var admin_reach: float = 40.0

@export_group("Stormcaller")
@export var max_health: float = 10000.0
@export var max_mana: float = 200.0
@export var mana_regen_per_second: float = 5.0
## Out of combat the player slowly heals this fraction of max health per second.
@export var out_of_combat_heal_per_second: float = 0.02
## Resting (C, a stand-in for eating and drinking): health and mana per second, as a fraction of max.
@export var rest_heal_per_second: float = 0.10
@export var rest_mana_per_second: float = 0.10
## Press again within this window before a cast or GCD ends and the ability fires as soon as it can.
@export var spell_queue_window: float = 0.5
## Using an aimed ability turns on the action camera while it casts and for this long after. [Guess]
@export var aimed_camera_hold_seconds: float = 1.0

@export_group("Soaked")
@export var soaked_duration: float = 15.0
@export var soaked_lightning_bonus: float = 0.20
## Morrigh's Blood Scrawl: share of max health lost each second at full strength (the aura's value scales it).
@export var blood_scrawl_health_per_second: float = 0.012
## An enemy that walks but gets nowhere for this many seconds is lifted this many metres, to free it.
@export var unstick_patience: float = 0.5
@export var unstick_lift: float = 0.1
## In a level with a walk map, a chasing enemy looks for its way again after this many seconds, or
## when its target has moved this many metres. [Guess]
@export var repath_seconds: float = 0.4
@export var repath_metres: float = 1.5

@export_group("Noticing and chasing")
## An enemy notices you within its own `aggro_radius`, if it can see you, you are at most this far
## above or below it, and the walk to you is at most this many times that radius (D59). [Guess]
@export var notice_height: float = 4.0
@export var notice_walk: float = 3.0
## Seconds between two looks around.
@export var notice_seconds: float = 0.2
## A pack that can't see anyone, and isn't being hit, for this long gives up and goes home (D61). [Guess]
@export var lose_sight_seconds: float = 10.0
## A pack also gives up when it has chased this many metres from home (D61). [Guess]
@export var leash_metres: float = 50.0
## Going home: this much faster than chasing, and at most this many seconds. [Guess]
@export var go_home_speed: float = 1.8
@export var go_home_seconds: float = 20.0
## Arcs reach Soaked enemies this close to the target ("next to it"). [Guess]
@export var chain_radius: float = 6.0
## How lightning spreads. Arc to Soaked: any lightning hit may arc TO Soaked enemies near the target.
## Chain through Soaked: the first rule, where lightning on a Soaked enemy hops between Soaked enemies.
@export_enum("Arc to Soaked", "Chain through Soaked") var chain_rule: int = 0
## Arc to Soaked: chance for each arc. [Guess]
@export var arc_chance: float = 0.5
## Maelstrom: every arc succeeds and up to this many arcs leave each lightning hit. [Guess]
@export var maelstrom_max_arcs: int = 4
@export var water_seconds_to_soak: float = 2.0
## Water douses fire (dungeon spec D25): becoming Soaked removes these auras, and they can't be
## applied while Soaked. Both come from the Phoenix bargain; future fire debuffs go here too.
@export var fire_auras: Array[StringName] = [&"burning", &"phoenix_ember"]

@export_group("Call the Thunderhead (Slate spender)")
@export var spark_strike_damage: float = 1200.0
@export var spark_strike_chains: int = 2
@export var tide_spread_radius: float = 8.0

@export_group("Slate patterns")
@export var thunderstorm_damage: float = 1600.0
@export var thunderstorm_radius: float = 15.0
@export var whirlpool_radius: float = 10.0
@export var whirlpool_seconds: float = 3.0
@export var puddle_radius: float = 4.0
@export var puddle_damage_per_tick: float = 300.0
@export var puddle_tick_seconds: float = 1.0
@export var puddle_duration: float = 8.0

@export_group("Movement")
## How much you can steer while in the air (game feel spec G1). 0 = WoW: your sideways speed is
## locked when you jump or step off a ledge, until you land. 1 = full steering.
@export var air_control: float = 0.0

@export_group("Lone Path (solo bonus)")
## Stormcaller at party size 1: +20% damage reduction, +50% self-heal and absorb.
@export var lone_path_damage_reduction: Array[float] = [0.20, 0.10, 0.0]
@export var lone_path_heal_bonus: Array[float] = [0.50, 0.0, 0.0]

@export_group("Pull pressure (dungeon spec D27 to D31)")
## Bleed: damage per second per stack, stack cap, seconds (refreshed by every new stack). [Guess]
@export var bleed_damage_per_stack: float = 20.0
@export var bleed_max_stacks: int = 8
@export var bleed_seconds: float = 8.0
## Rot: healing taken reduced by this much per stack. [Guess]
@export var rot_per_stack: float = 0.04
@export var rot_max_stacks: int = 6
@export var rot_seconds: float = 8.0
## Sunder: damage taken raised by this much per stack. [Guess]
@export var sunder_per_stack: float = 0.04
@export var sunder_max_stacks: int = 5
@export var sunder_seconds: float = 10.0
## Frenzy: enemies below their data's frenzy_below fraction deal more damage and attack faster.
@export var frenzy_damage_bonus: float = 0.5
@export var frenzy_attack_speed_bonus: float = 0.3
## Silence from trash (Drowning Hush) lasts this long.
@export var trash_silence_seconds: float = 3.0
## After a trash stun, fear, root or silence ends, more trash CC does nothing for this long.
@export var cc_immunity_seconds: float = 6.0

@export_group("Enemy crits (dungeon spec D36)")
## Trash hits can crit, like players do. [Guess]
@export var enemy_crit_chance: float = 0.05
@export var enemy_crit_multiplier: float = 1.5
