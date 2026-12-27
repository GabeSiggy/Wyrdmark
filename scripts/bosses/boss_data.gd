class_name BossData
extends Resource
## Numbers for one boss (res://data/dungeons/saltgrave/bosses/*.tres).
## `values` holds the base numbers; `variants` overrides some of them by party size,
## for example {2: {"devour_rebound": 0.5}} (dungeon spec "How variants stay simple").

@export var id: StringName
@export var display_name: String = ""
@export var max_health: float = 200000.0
@export var body_color: Color = Color(0.5, 0.5, 0.5)
@export var body_height: float = 4.0
@export var body_radius: float = 1.2
@export var values: Dictionary = {}
@export var variants: Dictionary = {}
## Attacks that show no shape on the ground, because the boss's own movement and cast bar tell you
## (combat look spec CL10, CL12). Each needs a `<name>_cast` time in `values`.
@export var hidden_warnings: Array[StringName] = []


func shows_warning(attack: StringName) -> bool:
	return not hidden_warnings.has(attack)


## A number that may change every pull (salt-court NB2): [12.0, 18.0] in the file gives a random number
## between the two, a plain number gives itself.
func roll(key: String, party_size: int) -> float:
	var value: Variant = v(key, party_size)
	if value is Array:
		return randf_range(float(value[0]), float(value[1]))
	return float(value)


func v(key: String, party_size: int) -> Variant:
	var over: Dictionary = variants.get(party_size, {})
	if over.has(key):
		return over[key]
	assert(values.has(key), "Boss %s has no value '%s'" % [id, key])
	return values.get(key, 0.0)


## A number that may differ every time: [least, most] in the file gives a random one between them, a plain
## number gives itself. For when an attack starts, never for how long its cast takes.
func roll(key: String, party_size: int) -> float:
	var x: Variant = v(key, party_size)
	return randf_range(float(x[0]), float(x[1])) if x is Array else float(x)
