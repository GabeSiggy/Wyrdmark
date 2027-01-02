class_name FeelTuning
extends Resource
## Numbers for game feel (game feel spec G2 to G4): hit reactions, screen shake and sound.
## Lives in res://data/tuning/feel_tuning.tres. All values are [Guess] until playtested.

@export_group("Hit reaction (G2)")
## How long an enemy's model freezes when your hit lands (a tiny "hit stop").
@export var hit_freeze_seconds: float = 0.05
## Longer freeze for crits and spenders.
@export var big_hit_freeze_seconds: float = 0.1
## How much the enemy's model swells for a moment when hit (0.06 = 6%).
@export var hit_pop: float = 0.06

@export_group("Screen shake (G2)")
## Shake when you land a crit or a spender, in metres of camera offset.
@export var big_hit_shake: float = 0.05
## Shake per 10% of your max health lost in one hit.
@export var hurt_shake_per_10_percent: float = 0.06
## The most the camera ever shakes.
@export var max_shake: float = 0.25
## How fast shake fades, per second.
@export var shake_decay: float = 4.0
## Turns all screen shake off (for players who get motion sick).
@export var shake_enabled: bool = true

@export_group("Sound (G3)")
@export var sound_enabled: bool = true
@export var hit_volume_db: float = -12.0
@export var cast_volume_db: float = -20.0
## The weapon moving through the air, and the weapon biting (weapons spec W6).
@export var swing_volume_db: float = -17.0
@export var weapon_hit_volume_db: float = -14.0
@export var hurt_volume_db: float = -4.0
@export var boss_volume_db: float = 0.0
## Clicks in the ability screen.
@export var ui_volume_db: float = -14.0
## Hurt sound only plays for hits above this share of your max health.
@export var hurt_sound_min_fraction: float = 0.03


@export_group("Health bars")
## Your own health bar turns red below this share of your health (health bars spec HB5). [Guess]
@export var low_health_share: float = 0.35
## An enemy's bar shows from this many metres away or closer (HB2). [Guess]
@export var enemy_bar_range: float = 40.0
## Metres wide: this many times the enemy's radius, within these two limits. [Guess]
@export var enemy_bar_per_radius: float = 2.8
@export var enemy_bar_width: Vector2 = Vector2(1.2, 3.2)
## Further away than this the bar stops looking smaller. [Guess]
@export var enemy_bar_full_size_until: float = 12.0

## How much to shake for a hit that took `fraction` of your max health.
func hurt_shake(fraction: float) -> float:
	return minf(fraction * 10.0 * hurt_shake_per_10_percent, max_shake)

@export_group("Stormhammer")
@export var slam_reaction: float = 1.6
@export var slam_seconds: float = 0.24
@export var slam_shake: float = 0.085
@export var slam_volume_db: float = -3.0
