class_name BarrowPieces
extends RefCounted
## Small helpers to make glowing rune objects for Hrafnkel's tomb.


static func rune_orb(parent: Node3D, color: Color, label_text: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.5, 0.8, 0.12)
	mi.mesh = m
	mi.material_override = Greybox.material(color, 3.0)
	mi.position.y = 1.2
	parent.add_child(mi)
	Greybox.label(parent, label_text, Vector3(0, 2.1, 0), 32, color)
	return mi
