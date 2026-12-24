class_name Portal
extends Interactable
## A glowing ring that loads another scene when used.

## &"saltgrave_normal", &"saltgrave_mark" (the Mark picked at a MarkStone; &"saltgrave_hard" is the old name),
## &"bog_yard", &"cairnmoor", &"runewick" or &"training_yard"
@export var destination: StringName = &"training_yard"
@export var title: String = "Portal"
@export var color: Color = Color(0.4, 0.8, 1.0)

var _label: Label3D


func _ready() -> void:
	super._ready()
	use_radius = 4.0
	touch_radius = 0.0
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.4
	torus.outer_radius = 1.8
	ring.mesh = torus
	ring.rotation_degrees.x = 90
	ring.position.y = 2.0
	ring.material_override = Greybox.material(color, 2.0)
	add_child(ring)
	var fill := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.4
	cyl.bottom_radius = 1.4
	cyl.height = 0.05
	fill.mesh = cyl
	fill.rotation_degrees.x = 90
	fill.position.y = 2.0
	var mat := Greybox.material(color, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, 0.35)
	fill.material_override = mat
	add_child(fill)
	_label = Greybox.label(self, title, Vector3(0, 4.3, 0), 48)


func set_title(t: String) -> void:
	title = t
	if _label != null:
		_label.text = t


func current_prompt(_player: Player) -> String:
	return "Enter " + title


func interact(_player: Player) -> void:
	match destination:
		&"saltgrave_normal":
			Game.go_to_dungeon(0)
		&"saltgrave_mark", &"saltgrave_hard":
			Game.go_to_dungeon(Game.picked_mark)
		&"bog_yard":
			Game.go_to_bog_yard()
		&"cairnmoor":
			Game.go_to_zone()
		&"runewick":
			Game.go_to_hub()
		_:
			Game.go_to_training_yard()
