class_name ShadowTwin
extends RefCounted
## Lets a light copy cast the shadow of a character (models spec V50) or of scenery (environment-art E30),
## instead of the full thing. The sun draws a shadow up to four times a frame, and every lamp draws the ones
## around it again whenever someone moves in its light.
## Characters' copies are made when Godot imports the model, by tools/shadow_twins.gd.

const META := &"shadow_twin"
## Scenery with fewer points than this casts its own shadow. A copy may be this far off, in metres.
const FEWEST_POINTS := 1200
const MOST_ERROR := 0.04
static var _plain: StandardMaterial3D = null


## Gives every part under `body` its copy. Parts whose model has none keep their own shadow.
static func give(body: Node) -> void:
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh == null or not piece.mesh.has_meta(META):
			continue
		var twin := MeshInstance3D.new()
		twin.name = "ShadowTwin"
		twin.mesh = piece.mesh.get_meta(META) as Mesh
		twin.skin = piece.skin
		twin.material_override = plain()
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(twin)
		twin.skeleton = twin.get_path_to(piece.get_node(piece.skeleton))


## Gives a piece of scenery made in code its copy: one plain shape instead of one per material.
## Materials whose shader is in `bright` cast no shadow.
static func simplify(of: MeshInstance3D, bright: Array[String] = []) -> void:
	var points := PackedVector3Array()
	for i in of.mesh.get_surface_count():
		var look := of.mesh.surface_get_material(i) as ShaderMaterial
		if look != null and look.shader.resource_path in bright:
			continue
		var from := of.mesh.surface_get_arrays(i)
		var order: Variant = from[Mesh.ARRAY_INDEX]
		if order == null:
			points.append_array(from[Mesh.ARRAY_VERTEX])
		else:
			for v in order as PackedInt32Array:
				points.append(from[Mesh.ARRAY_VERTEX][v])
	if points.size() < FEWEST_POINTS:
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	# Joins the points that lie on the same spot, so there is something to simplify.
	var joined := SurfaceTool.new()
	joined.create_from_arrays(arrays)
	joined.index()
	arrays = joined.commit_to_arrays()
	var simpler := ImporterMesh.new()
	simpler.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	simpler.generate_lods(60.0, 0.0, [])
	for i in simpler.get_surface_lod_count(0):
		if simpler.get_surface_lod_size(0, i) > MOST_ERROR:
			break
		arrays[Mesh.ARRAY_INDEX] = simpler.get_surface_lod_indices(0, i)
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var twin := MeshInstance3D.new()
	twin.name = "ShadowTwin"
	twin.mesh = shape
	twin.material_override = plain()
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	of.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	of.add_child(twin)


## What every shadow copy is made of. Only its shape counts.
static func plain() -> StandardMaterial3D:
	if _plain == null:
		_plain = StandardMaterial3D.new()
		_plain.cull_mode = BaseMaterial3D.CULL_DISABLED  # hair and cloth are open sheets
	return _plain
