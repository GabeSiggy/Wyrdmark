class_name Mirror
extends Interactable
## A standing mirror of polished bronze: press E to change your look for free (cosmetics spec K6).


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	Greybox.pillar(self, 0.12, 2.6, Vector3(-0.75, 0, 0), Color(0.4, 0.3, 0.2))
	Greybox.pillar(self, 0.12, 2.6, Vector3(0.75, 0, 0), Color(0.4, 0.3, 0.2))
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
