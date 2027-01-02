class_name MarshLamp
extends Interactable
## One of the marsh's dead lamps. Light it and it burns for the rest of the run: it holds the fog
## back, you see it from anywhere, and you wake up beside it after a death (OM6).

signal lit(lamp: MarshLamp)

const WARM := Color(1.0, 0.72, 0.34)

var id: String = ""
var place_name: String = ""
var burning: bool = false
## A dead boss's lamp is bigger, and only his death lights it.
var great: bool = false
var tall: float = 5.0
var _patch: ClearPatch


static func put(parent: Node, id_: String, name_: String, at: Vector3, great_: bool) -> MarshLamp:
	var l := MarshLamp.new()
	l.id = id_
	l.place_name = name_
	l.great = great_
	l.tall = 11.0 if great_ else 5.0
	l.position = at
	parent.add_child(l)
	return l


func _ready() -> void:
	super._ready()
	touch_radius = 0.0
	prompt = "Light the lamp"
	var s := Sculpt.new(7)
	var w := 1.9 if great else 1.0
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.9 * w, -1.5, 0), Vector3(side * 0.5 * w, tall * 0.5, 0), Vector3(side * 0.12, tall + 0.7, 0)], 0.16 * w, 0.1 * w, WispmireScenery.BARK, 7)
	s.tube([Vector3(0, -1.5, -1.0 * w), Vector3(0, tall * 0.5, -0.5 * w), Vector3(0, tall + 0.7, -0.1)], 0.14 * w, 0.1 * w, WispmireScenery.BARK, 7)
	Props._lantern_body(s, Vector3(0, tall - 1.1 * w, 0.0), Color(0.1, 0.09, 0.07), 2.6 * w)
	s.commit(self)


func current_prompt(_p: Player) -> String:
	return "" if burning or great else prompt


func interact(_p: Player) -> void:
	if not great:
		burn()


func burn() -> void:
	if burning:
		return
	burning = true
	var at := Vector3(0, tall - 0.6, 0)
	glow(self, at, WARM, 13.0 if great else 6.5)
	glow(self, at, Color(1.0, 0.93, 0.75), 3.0 if great else 1.5)
	Scenery.lamp(self, at, WARM, 7.0 if great else 4.0, 26.0 if great else 15.0, 0.0)
	_patch = ClearPatch.new()
	_patch.radius = Marsh.NUMBERS.great_lamp_clear if great else Marsh.NUMBERS.lamp_clear
	_patch.draw_ring = false
	add_child(_patch)
	lit.emit(self)


## A glow the fog can't swallow.
static func glow(parent: Node3D, at: Vector3, color: Color, size: float) -> MeshInstance3D:
	var g := Fx.puff(parent, at, size, Color(color, 0.85))
	var m := g.material_override as BaseMaterial3D
	m.disable_fog = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return g
