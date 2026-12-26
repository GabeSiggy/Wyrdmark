class_name HawthornGate
extends RefCounted
## The place where your character stands on the select and creation screens (character-select CH10
## to CH12): a damp stone threshold between two leaning stones, under a hawthorn, at dusk.
## ChatGPT's model and far view take over by themselves once their files are in the project.

const MODEL := "res://assets/models/stage/hawthorn_gate.glb"
const FAR_VIEW := "res://assets/ui/stage_far.jpg"
const MOOD := "character_stage"

const STONE := Color(0.42, 0.43, 0.42)
const EARTH := Color(0.22, 0.2, 0.15)
const GRASS := Color(0.24, 0.3, 0.17)
const BARK := Color(0.2, 0.16, 0.13)
const LEAF := Color(0.24, 0.32, 0.15)
const HILL := Color(0.13, 0.16, 0.12)
const BLOSSOM := Color(0.5, 0.43, 0.42)
const LANTERN_AT := Vector3(-1.5, 1.95, -0.75)
const LANTERN_LIGHT := Color(1.0, 0.68, 0.36)
## Cool light from behind on the other side, so dark hair and dark cloth stand out (CH11).
const RIM_LIGHT := Color(0.62, 0.72, 1.0)
## Soft light from beside the camera, so a face under a hood or hat can be seen.
const FACE_LIGHT := Color(1.0, 0.9, 0.8)


static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "HawthornGate"
	parent.add_child(root)
	Scenery.stage(root, Scenery.mood(MOOD))
	_ground(root)
	if ResourceLoader.exists(MODEL):
		root.add_child((load(MODEL) as PackedScene).instantiate())
	else:
		_threshold(root)
		_tree(root)
	if ResourceLoader.exists(FAR_VIEW):
		_painted_view(root, load(FAR_VIEW) as Texture2D)
	else:
		_hills(root)
	_lights(root)
	return root


static func _land_height(x: float, z: float) -> float:
	var out := smoothstep(4.0, 26.0, Vector2(x, z).length())
	return -0.14 - out * 3.0 + 0.12 * sin(x * 1.3) * sin(z * 0.9)


static func _ground(root: Node3D) -> void:
	var s := Sculpt.new(61)
	s.floor_dark = 0.0
	s.ground(Rect2(-30, -44, 60, 52), 1.0, _land_height,
		func(x: float, z: float) -> Color: return EARTH.lerp(GRASS, smoothstep(1.4, 3.2, Vector2(x, z).length() + Scenery.blotch(x, z, 1.5))))
	s.commit(root, 0.35, 1.8, false)
	Scenery.grass(root, Rect2(-7, -9, 14, 11), 26.0,
		func(x: float, z: float) -> float: return smoothstep(1.7, 3.0, Vector2(x, z).length()),
		GRASS.lightened(0.08), 62, 0.34, _land_height)


## The slabs you stand on, and the two stones that lean toward each other behind you.
static func _threshold(root: Node3D) -> void:
	var s := Sculpt.new(63)
	s.floor_dark = 0.0
	s.box(Vector3(3.0, 0.34, 1.5), Vector3(0, -0.17, -0.25), STONE, Vector3.ZERO, Vector2(0.97, 0.95))
	s.box(Vector3(3.5, 0.3, 0.8), Vector3(0.05, -0.27, 0.8), STONE.darkened(0.12), Vector3(0, 1.5, 0), Vector2(0.97, 0.93))
	s.box(Vector3(2.7, 0.3, 0.9), Vector3(-0.05, -0.23, -1.35), STONE.darkened(0.08), Vector3(0, -2.0, 0), Vector2(0.97, 0.93))
	Props.standing_stone(s, Vector3(-1.75, -0.25, -1.35), 2.9, 0.75, STONE, "", Color(0, 0, 0, 0), 12.0, Vector2(0, -7))
	Props.standing_stone(s, Vector3(1.75, -0.25, -1.35), 2.6, 0.85, STONE.darkened(0.06), "", Color(0, 0, 0, 0), -14.0, Vector2(0, 8))
	for side: float in [-1.0, 1.0]:
		Props.rocks(s, Vector3(side * 2.6, -0.15, -1.5), 0.42, 6, STONE.darkened(0.1))
		Props.boulder(s, Vector3(side * 3.6, -0.3, -2.0), Vector3(1.5, 1.0, 1.0), side * 20.0, STONE.darkened(0.12))
		Props.fern(s, Vector3(side * 2.2, -0.12, -0.75), 0.6)
		Props.fern(s, Vector3(side * 3.0, -0.12, -1.1), 0.75)
	s.commit(root, 0.55)


## A hawthorn on each side. Their crowns meet above the stones, well over the tallest hat.
static func _tree(root: Node3D) -> void:
	var s := Sculpt.new(66)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 2.75, -0.2, -2.5)
		Props.gnarled_tree(s, foot, 5.4 if side < 0.0 else 4.8, BARK, LEAF, 1.25)
		s.sway(0.25, 2.0, 3.0)
		for i in 9:
			var a := TAU * i / 9.0
			var at := foot + Vector3(cos(a) * 1.5 - side * 0.7, 3.6 + 0.5 * sin(a * 2.0), sin(a) * 0.9)
			Props.leaves(s, at, 0.42, BLOSSOM if i % 3 == 0 else LEAF.lightened(0.05), foot + Vector3(0, 2.6, 0), 5)
		s.sway(0.0)
	# The branch and the cord that carry the lantern.
	s.tube([Vector3(-2.7, 2.2, -2.3), Vector3(-2.1, 2.75, -1.5), LANTERN_AT + Vector3(0, 0.85, 0)], 0.07, 0.03, Color(BARK, 2.0 + Sculpt.Stuff.BARK), 5)
	s.tube([LANTERN_AT + Vector3(0, 0.85, 0), LANTERN_AT + Vector3(0, 0.45, 0)], 0.012, 0.012, BARK, 3)
	Props._lantern_body(s, LANTERN_AT, LANTERN_LIGHT, 1.0)
	s.commit(root)


## Low hills in the dusk, with a few lit windows of the town at their foot.
static func _hills(root: Node3D) -> void:
	var s := Sculpt.new(67)
	s.floor_dark = 0.0
	s.ground(Rect2(-130, -170, 260, 130), 5.0, _hill_height,
		func(x: float, z: float) -> Color: return HILL.lerp(HILL.darkened(0.3), Scenery.blotch(x, z, 24.0)))
	s.layer = Sculpt.Layer.GLOW
	for i in 16:
		var x := s.rng.randf_range(-34.0, 26.0)
		var z := s.rng.randf_range(-78.0, -62.0)
		s.box(Vector3(0.3, 0.42, 0.1), Vector3(x, _hill_height(x, z) + s.rng.randf_range(0.8, 2.0), z), LANTERN_LIGHT)
	s.commit(root, 0.0, 1.8, false)
	Scenery.mist(root, Vector3(0, -1.6, -20), Vector3(30, 1.2, 12), 14, Color(0.5, 0.5, 0.64, 0.14))


static func _hill_height(x: float, z: float) -> float:
	var rise := smoothstep(-55.0, -140.0, z)
	return -3.6 + rise * (13.0 + 6.0 * sin(x * 0.045 + 1.0) + 3.0 * sin(x * 0.11 + z * 0.03))


## The painted far view: twice as wide as high, behind everything, not touched by light or fog.
static func _painted_view(root: Node3D, picture: Texture2D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(76, 38)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.albedo_texture = picture
	var view := MeshInstance3D.new()
	view.name = "FarView"
	view.mesh = quad
	view.material_override = mat
	root.add_child(view)
	view.position = Vector3(-0.9, 5.0, -40)


static func _lights(root: Node3D) -> void:
	Scenery.lamp(root, LANTERN_AT + Vector3(0, 0.15, 0.1), LANTERN_LIGHT, 2.6, 8.0, 0.7)
	_spot(root, "RimLight", RIM_LIGHT, 3.0, Vector3(2.4, 3.2, -3.0))
	_spot(root, "FaceLight", FACE_LIGHT, 1.6, Vector3(-1.6, 2.0, 5.0))


## A light without shadows, aimed at the character's chest.
static func _spot(root: Node3D, light_name: String, color: Color, energy: float, from: Vector3) -> void:
	var l := SpotLight3D.new()
	l.name = light_name
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 9.0
	l.spot_angle = 22.0
	root.add_child(l)
	l.look_at_from_position(from, Vector3(0, 1.2, 0))
