class_name ChainLine
extends Node3D
## A chain between two moving points, redrawn whenever stretch() is called. It glows the colour you give.

const LINKS := 56

var _links: MultiMesh
var _mat: StandardMaterial3D


func _init(thickness: float = 1.0) -> void:
	_mat = CharacterModel.mat(Color(0.16, 0.17, 0.2), 0.35, 0.4)
	_mat.metallic = 0.6
	var link := TorusMesh.new()
	link.inner_radius = 0.07 * thickness
	link.outer_radius = 0.15 * thickness
	link.rings = 8
	link.ring_segments = 5
	link.material = _mat
	_links = MultiMesh.new()
	_links.transform_format = MultiMesh.TRANSFORM_3D
	_links.mesh = link
	_links.instance_count = LINKS
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = _links
	drawn.top_level = true
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	visible = false


## Draws it from a to b, hanging `sag` metres in the middle.
func stretch(a: Vector3, b: Vector3, sag: float, glow: Color) -> void:
	visible = true
	_mat.emission = glow
	var last := a
	for i in LINKS:
		var t := (i + 1.0) / LINKS
		var at := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var along := at - last
		var turn := Basis.looking_at(along.normalized(), Vector3.UP) if along.length() > 0.001 and absf(along.normalized().y) < 0.98 else Basis.IDENTITY
		_links.set_instance_transform(i, Transform3D(turn * Basis(Vector3.BACK, PI * 0.5 * (i % 2)), (at + last) * 0.5) * Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 1.35))))
		last = at
