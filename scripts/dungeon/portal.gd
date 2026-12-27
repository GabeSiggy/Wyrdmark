class_name Portal
extends Interactable
## A glowing ring that loads another scene when used.

## Names on the portals. The drowned city is the real dungeon. The straight barrow it replaces stays open
## until the city has loot and Marks, and says so, so nobody ends up in it by accident (H30).
const CITY := "The Salt Court: the drowned city"
const CITY_COLOR := Color(0.35, 0.9, 0.8)
const OLD_BARROW := "Old Saltgrave Barrow"

## &"saltgrave" (at the difficulty picked in Hawmoor), &"saltgrave_normal", &"saltgrave_mark" (the Mark picked at a MarkStone; &"saltgrave_hard" is the old name),
## &"bog_yard", &"wispmire", &"salt_court", &"cairnmoor", &"runewick" or &"training_yard"
@export var destination: StringName = &"training_yard"
@export var title: String = "Portal"
@export var color: Color = Color(0.4, 0.8, 1.0)

var _label: Label3D


func _ready() -> void:
	super._ready()
	use_radius = 4.0
	touch_radius = 0.0
	_build_arch()
	_label = Greybox.label(self, title, Vector3(0, _label_height(), 0), 48)


func _label_height() -> float:
	return 4.3


## A ring of carved stones on a step, with a swirl of light inside in the portal's colour.
func _build_arch() -> void:
	var s := Sculpt.new(hash(title) % 1000)
	var open_glow := color.lightened(0.15)
	s.box(Vector3(4.6, 0.12, 2.0), Vector3(0, 0.06, 0), Props.STONE.darkened(0.12), Vector3.ZERO, Vector2(0.94, 0.86))
	s.box(Vector3(3.4, 0.14, 1.4), Vector3(0, 0.17, 0), Props.STONE, Vector3.ZERO, Vector2(0.94, 0.86))
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var at := Vector3(cos(a) * 1.78, 2.05 + sin(a) * 1.78, 0)
		s.box(Vector3(0.78, 0.5, 0.62), at, s.vary(Props.STONE, 0.1), Vector3(0, 0, rad_to_deg(a) + 90.0), Vector2(0.86, 1.0))
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.7, 1.5, 0.8), Vector3(side * 1.75, 0.9, 0), Props.STONE.darkened(0.05), Vector3(0, 0, side * -4.0), Vector2(0.75, 0.8))
	s.layer = Sculpt.Layer.GLOW
	for face in 2:
		s.begin(Vector3(0, 2.05, 0), face * 180.0)
		for i in 14:
			var a := TAU * (i + 0.5) / 14.0
			s.begin(Vector3(cos(a) * 1.62, sin(a) * 1.62, 0.325), 0.0, 1.0, Vector2(0, rad_to_deg(a) - 90.0))
			VowMarks.mark(s, i + face * 5, Vector3.ZERO, 0.32, open_glow, 0.1)
			s.end()
		s.end()
	s.commit(self, 0.0, 1.6)
	var swirl := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 3.2)
	swirl.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = Scenery.PORTAL
	mat.set_shader_parameter("grain", load(Scenery.GRAIN))
	mat.set_shader_parameter("color", color)
	swirl.material_override = mat
	swirl.position.y = 2.05
	swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swirl)
	Scenery.motes(self, Vector3(0, 1.6, 0), Vector3(2.2, 1.8, 0.4), 12, {"color": color, "bright": 1.8, "travel": Vector3(0, 1.6, 0), "wander": 0.3, "life": 3.5, "size": Vector2(0.04, 0.09), "hard": 0.4, "far": 40.0})


func set_title(t: String) -> void:
	title = t
	if _label != null:
		_label.text = t


func current_prompt(_player: Player) -> String:
	return "Enter " + title


func interact(_player: Player) -> void:
	match destination:
		&"saltgrave":
			Game.go_to_dungeon(Game.shown_mark())
		&"saltgrave_normal":
			Game.go_to_dungeon(0)
		&"saltgrave_mark", &"saltgrave_hard":
			Game.go_to_dungeon(Game.portal_mark())
		&"bog_yard":
			Game.go_to_bog_yard()
		&"wispmire":
			Game.go_to_wispmire()
		&"salt_court":
			StartWindow.show_in(get_tree())
		&"cairnmoor":
			Game.go_to_zone()
		&"runewick":
			Game.go_to_hub()
		_:
			Game.go_to_training_yard()
