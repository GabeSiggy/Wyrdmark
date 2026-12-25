class_name CarvingBench
extends Interactable
## A rune-carver's workbench (build-discovery B12): press E to carve runes into gear.
## One stands by the Carver's Workshop in Runewick and one in the Training Yard.


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	prompt = "Carve runes into your gear"
	var top := Greybox.box(self, Vector3(2.4, 0.25, 1.2), Vector3(0, 1.0, 0), Color(0.42, 0.32, 0.22))
	top.name = "BenchTop"
	for x: float in [-1.0, 1.0]:
		Greybox.box(self, Vector3(0.2, 1.0, 1.0), Vector3(x, 0.5, 0), Color(0.3, 0.22, 0.15))
	var stone := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.18, 0.4)
	stone.mesh = box
	stone.position = Vector3(0.4, 1.22, 0)
	stone.material_override = Greybox.material(Color(0.45, 0.8, 1.0), 2.0)
	add_child(stone)
	Greybox.label(self, "CARVING BENCH (%s)" % Settings.key_for(&"interact"), Vector3(0, 2.4, 0), 30)


func interact(_player: Player) -> void:
	get_tree().call_group(&"hud", &"open_carving_bench")
