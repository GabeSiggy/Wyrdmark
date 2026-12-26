class_name HitTrial
extends Interactable
## The Hit Trial in the Training Yard (combat look spec CL23): seven straw figures that are hit by one
## kind of magic each, so the owner can compare the hit looks. Press the interact key to change the look.
## Goes away once a look has been picked.

const GAP := 2.7
const SECONDS_EACH := 0.75
## The row only plays while you are this close.
const WATCH_METRES := 14.0
const NAMES: Dictionary[StringName, String] = {
	&"lightning": "Lightning", &"water": "Water", &"grave": "Grave", &"healing": "Healing",
	&"nature": "Nature", &"stone": "Stone", &"weapon": "Weapon",
}

## How many hits it has shown (tests read this).
var shown: int = 0
var _next: int = 0
var _wait: float = 0.5
var _label: Label3D


func _ready() -> void:
	super._ready()
	use_radius = 3.5
	touch_radius = 0.0
	Scenery.block_round(self, 0.45, 1.0, Vector3.ZERO)
	var s := Sculpt.new(81)
	Props.standing_stone(s, Vector3.ZERO, 1.0, 0.8, Color(0.36, 0.38, 0.36))
	s.commit(self)
	_label = Greybox.label(self, "", Vector3(0, 1.5, 0), 26)
	for i in HitLook.KINDS.size():
		var figure := DummyModel.new().build(Color(0.62, 0.52, 0.36))
		add_child(figure)
		figure.position = _spot(i)
		# Models face -Z; the row looks at the post.
		figure.rotation.y = PI
		Scenery.block_round(self, 0.35, 1.9, _spot(i))
		Greybox.label(self, NAMES[HitLook.KINDS[i]], _spot(i) + Vector3(0, 2.5, 0), 30)
	Settings.changed.connect(_refresh)
	_refresh()


func _spot(i: int) -> Vector3:
	return Vector3((i - (HitLook.KINDS.size() - 1) * 0.5) * GAP, 0, -5.5)


func _refresh() -> void:
	_label.text = "Hit Trial\nSpell hits: %s" % SettingsData.HIT_LOOK_NAMES[Settings.data.hit_look]


func current_prompt(_player: Player) -> String:
	return "Change how spell hits look"


func interact(_player: Player) -> void:
	Settings.data.hit_look = (Settings.data.hit_look + 1) % SettingsData.HIT_LOOK_NAMES.size()
	Settings.apply(true)
	_next = 0
	_wait = 0.4
	Game.announce("Spell hits: %s. Now hit something!" % SettingsData.HIT_LOOK_NAMES[Settings.data.hit_look], Color(0.8, 0.9, 1.0))


func _process(delta: float) -> void:
	super._process(delta)
	var p := get_player()
	if p == null or flat_distance(p.global_position) > WATCH_METRES:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = SECONDS_EACH
	strike(_next)
	_next = (_next + 1) % HitLook.KINDS.size()


## Plays one kind on its figure, the way a real hit would. Only on this screen: friends start their own.
func strike(i: int) -> void:
	shown += 1
	var kind := HitLook.KINDS[i]
	var feet := to_global(_spot(i))
	var body := feet + Vector3(0, 1.15, 0)
	var from := to_global(Vector3(0, 1.4, -0.5))
	var parent := get_parent()
	if HitLook.style() != HitLook.Style.TODAY:
		if kind == &"lightning":
			HitLook.bolt(parent, from, body, Fx.LIGHTNING_COLOR, 0.12)
		elif kind == &"water":
			HitLook.bolt(parent, from, body, Fx.WATER_COLOR, 0.15)
		HitLook.land(parent, kind, body, feet.y, from, true, false)
		return
	# Today's hits, for comparison.
	Net.quietly(func() -> void:
		if kind == &"lightning":
			Fx.lightning(parent, from, body)
		elif kind == &"water":
			Fx.lightning(parent, from, body, Fx.WATER_COLOR, 0.15)
		Fx.burst(parent, body, {&"lightning": Fx.LIGHTNING_COLOR, &"water": Fx.WATER_COLOR, &"grave": Fx.GRAVE_COLOR, &"healing": Fx.NATURE_COLOR, &"nature": Fx.NATURE_COLOR, &"stone": Fx.STONE_COLOR}.get(kind, Color.WHITE), 1.2))
