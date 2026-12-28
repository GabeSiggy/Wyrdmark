extends RefCounted
## Offline EZ Tree geometry, dyed with the same scans and wind as Sculpt.
const TREES := [preload("res://assets/hawmoor_trees/ash.res"),
	preload("res://assets/hawmoor_trees/aspen.res"),
	preload("res://assets/hawmoor_trees/oak.res"),
	preload("res://assets/hawmoor_trees/wood.res")]

static func mesh(kind: int) -> ArrayMesh:
	var model: ArrayMesh = TREES[kind]
	if model.surface_get_material(0) == null:
		model.surface_set_material(0, Sculpt.solid_material(Sculpt.Stuff.BARK, 0.0))
		model.surface_set_material(1, Sculpt.material(Sculpt.Layer.LEAF))
	return model

static func plant(root: Node3D, at: Vector3, height: float, kind: int, angle: float) -> void:
	var tree := MeshInstance3D.new()
	tree.mesh = mesh(kind)
	tree.position = at - Vector3.UP * .08
	tree.scale = Vector3.ONE * height / tree.mesh.get_aabb().size.y
	tree.rotation.y = angle
	root.add_child(tree)
