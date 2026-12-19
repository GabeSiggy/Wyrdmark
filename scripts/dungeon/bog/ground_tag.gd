class_name GroundTag
extends Node3D
## A flat rectangle of floor tagged peat, bog pool or stone (Wispmire spec "Ground tag").
## The BogController looks these up to decide if something is Grounded. Draws a thin greybox slab
## so you can see the ground type. A bog pool tag does not Soak by itself: pair it with a WaterZone.

@export var kind: BogRules.Ground = BogRules.Ground.PEAT
@export var size: Vector3 = Vector3(10, 0, 10)
## Draw the slab. Turn off when the level already has its own floor mesh here.
@export var draw: bool = true

const COLORS := {
	BogRules.Ground.PEAT: Color(0.24, 0.17, 0.11),
	BogRules.Ground.POOL: Color(0.1, 0.12, 0.1),
	BogRules.Ground.STONE: Color(0.5, 0.5, 0.48),
}


func _ready() -> void:
	add_to_group(&"ground_tags")
	if draw:
		# Stone sits a little higher than peat so causeways read as raised paths.
		var h := 0.12 if kind == BogRules.Ground.STONE else 0.04
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(size.x, h, size.z)
		mesh.mesh = box
		mesh.position.y = h * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLORS.get(kind, Color.GRAY)
		mat.roughness = 1.0 if kind == BogRules.Ground.PEAT else 0.8
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)


## Flat check: is this point inside the rectangle? (Height is ignored.)
func contains(p: Vector3) -> bool:
	var local := p - global_position
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5
