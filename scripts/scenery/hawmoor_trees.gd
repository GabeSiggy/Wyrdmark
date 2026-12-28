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

## Far bank only. Keep the harbour foreground and sightline to the tower open.
static func marsh(root: Node3D) -> void:
	var bank := Sculpt.new(977)
	var rng := RandomNumberGenerator.new()
	rng.seed = 914
	var wood := mesh(3)
	var places: Array[Transform3D] = []
	for i in 67:
		var x := -63.0 + i*2.9
		var z := 206.0 + sin(i*.26)*9.0 + cos(i*.5)*3.0
		var depth := rng.randf_range(12,20)
		Props.boulder(bank, Vector3(x,-2,z), Vector3(8,3,depth), 0, Color("323922"))
		Props.reeds(bank, Vector3(x,-.85,z-depth*.65), 3.8, 16, 3.2, Color("6b692e"))
		for row in 3:
			var at := Vector3(x+rng.randf_range(-3,3),-.75,z+row*10)
			var height := (rng.randf_range(12,22)+row*9)*(1+.19*sin(i*.33))
			var turn := Basis(Vector3.UP, rng.randf()*TAU)
			places.append(Transform3D(turn.scaled(Vector3.ONE*height/wood.get_aabb().size.y),at))
	Scenery.scatter(root,wood,places,[],70.0,0.0,false,false)
	bank.commit(root,.65)
	Scenery.motes(root,Vector3(26,3,190),Vector3(91,4,12),86,{
		"color":Color(.24,.48,.43,.29), "end":Color(.3,.5,.47,.19),
		"travel":Vector3(7,.5,0), "life":23.0, "size":Vector2(25,49),
		"grow":1.25, "far":360.0, "ground_fade":2.0})
	for x in [-32,-8,11,39,66,98]:
		Scenery.motes(root,Vector3(x,4,185),Vector3(10,3,6),6,{
			"color":Color(1,.52,.12), "through_fog":true, "bright":4.8,
			"travel":Vector3(4,1,0), "wander":3.4, "life":6.3,
			"size":Vector2(.87,1.42), "hard":.4, "far":340.0})
