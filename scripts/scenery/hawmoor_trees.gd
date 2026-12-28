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

	for i in 67:
		var x := -63.0 + i*2.9
		var z := 206.0 + sin(i*.26)*9.0 + cos(i*.5)*3.0
		var depth := rng.randf_range(12,20)
		bank.ball(Vector3(5,1.9,depth*.6), Vector3(x,-1.4,z),Color("323922"),.09,1)
		Props.reeds(bank, Vector3(x,-.85,z-depth*.65), 3.8, 16, 3.2, Color("6b692e"))
	# Separate fixed planes give real lateral parallax. Face south-bank viewers on the quay.
	for layer in 3:
		var card := QuadMesh.new()
		card.size = Vector2(224,56)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/hawmoor_trees/bank%d.png" % layer)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = .28
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(.68,.78,.74)
		card.material = mat
		var strip := MeshInstance3D.new()
		strip.mesh = card
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.rotation.y = PI
		strip.position = Vector3(30,26.4,202+layer*17)
		root.add_child(strip)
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
	_lanthorns(root)

## Old Lanthorn and two False Lights. The bank strips hide their feet.
static func _lanthorns(root: Node3D) -> void:
	var positions := [Vector3(87,34,226), Vector3(30,36,212), Vector3(-25,34,244)]
	for i in 3:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/scenery/marsh_lanthorn.gdshader")
		mat.set_shader_parameter("pose",load("res://assets/hawmoor_trees/lanthorn%d.png" % i))
		mat.set_shader_parameter("wick",[Vector2(.39,.22),Vector2(.44,.215),Vector2(.54,.24)][i])
		mat.set_shader_parameter("echo", i != 1)
		mat.set_shader_parameter("phase", [0.0,3.0,10.0][i])
		var card := QuadMesh.new()
		card.size = Vector2(.5,1.) * [79.,92.,86.][i]
		card.material = mat
		var figure := MeshInstance3D.new()
		figure.mesh = card
		figure.add_to_group("forge_lanthorns")
		figure.position = positions[i]
		figure.rotation.y = PI
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(figure)
