class_name WeaponLook
extends Resource
## How one weapon looks and feels when it moves (weapons spec W1 to W8). One file per weapon in
## res://data/weapons/, named after its part in the Blender model ("weapon_<name>").
## Look and sound only: nothing here changes damage, speed or range.

## What flies off the weapon when it hits, and what drifts around it at rest.
enum Style { GHOST, SCRAP, WATER, LEAF, BONE, INK, STORM, BRINE, THREAD, LOCK, BALANCE, KNELL, GALE, WISP,
	THE_KEELBREAKER, WIDOWS_SOUND, THE_DROWNED_CHOIR, AMBERWAKE, ANTLER_CROWN, ORCHARD_OF_HOURS, THE_LAST_HARVEST, STILL_AUTUMN, GRAVETITHE, CINDER_MAW, THE_BLACK_BELFRY, PIKE_OF_THE_PYRE, SAINT_OF_ASH, BRIAR_CORSAIR, ASHEN_MUTINY, GLOAMING_BOUGH, WIDOW_LANTERN,
	MARROW_REAPER, EMBER_SENTENCE, SUNSHARD, TIDEWING, TWIN_REGENTS, JADE_WAKE, BLOOD_WAKE }

const FOLDER := "res://data/weapons/%s.tres"

@export var style: Style = Style.GHOST
## The colour of its glow, its trail and its sparks.
@export var glow: Color = Color.WHITE
## The bright front edge of the trail.
@export var edge: Color = Color.WHITE

@export_group("Trail (W3)")
## Which stretch of the weapon draws the trail, in metres from the hand.
@export var trail_from: float = 0.4
@export var trail_to: float = 1.4
## How long the trail hangs in the air, in seconds.
@export var trail_seconds: float = 0.22

@export_group("Weight (W4)")
## When the blow lands in the swing, in seconds. Hit effects wait for it.
@export var contact_seconds: float = 0.1
## How long the wielder's own swing sticks when a blow lands.
@export var hit_stop_seconds: float = 0.03
## Extra camera shake on a big hit, in metres.
@export var shake: float = 0.0

@export_group("Moving parts (W5)")
## Turns per second of the pieces that circle the weapon. Faster while casting.
@export var spin: float = 0.0
## How far the jaw drops while casting, in degrees.
@export var jaw_degrees: float = 0.0
## Size of a bud at rest. It opens to full size while casting.
@export var bud: float = 1.0
## Where the particles at rest drift from, in metres from the hand.
@export var motes_at: float = 1.0
@export var motes: int = 8

@export_group("Sound (W6)")
@export var swing_sound: String = ""
@export var hit_sound: String = ""


## The look of the weapon in the player's hands. "class" is the class's own weapon.
static func of(p_class: StringName, key: StringName) -> WeaponLook:
	return load(FOLDER % (p_class if key == &"class" else key)) as WeaponLook
