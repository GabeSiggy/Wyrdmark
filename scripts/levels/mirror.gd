class_name Mirror
extends Interactable
## A standing mirror of polished bronze: press E to change your look for free (cosmetics spec K6).


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	for x: float in [-0.75, 0.75]:
		Scenery.block_round(self, 0.12, 2.6, Vector3(x, 0, 0))
	var s := Sculpt.new(77)
	for x: float in [-0.78, 0.78]:
		s.box(Vector3(0.2, 2.7, 0.2), Vector3(x, 1.35, 0), Props.DARK_WOOD, Vector3.ZERO, Vector2(0.8, 0.8))
		s.box(Vector3(0.24, 0.14, 1.0), Vector3(x, 0.07, 0), Props.DARK_WOOD)
		Props.dragon_head(s, Vector3(x, 2.7, 0), signf(x), 0.42, Props.DARK_WOOD.lightened(0.1))
	for y: float in [0.3, 2.5]:
		s.box(Vector3(1.7, 0.16, 0.16), Vector3(0, y, 0), Props.WOOD)
	for i in 12:
		var a := TAU * i / 12.0
		s.ball(Vector3.ONE * 0.06, Vector3(cos(a) * 0.62, 1.4 + sin(a) * 0.95, 0.05), Props.BRONZE.lightened(0.15), 0.0, 0)
	s.commit(self)
	var glass := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.3, 2.0, 0.06)
	glass.mesh = box
	glass.position.y = 1.4
	var m := Greybox.material(Color(0.75, 0.62, 0.38), 0.4)
	m.metallic = 0.9
	m.roughness = 0.15
	glass.material_override = m
	add_child(glass)
	Greybox.label(self, "Mirror", Vector3(0, 2.9, 0), 30)


func current_prompt(_player: Player) -> String:
	return "Change your look"


func interact(_player: Player) -> void:
	Cosmetics.open_mirror()
