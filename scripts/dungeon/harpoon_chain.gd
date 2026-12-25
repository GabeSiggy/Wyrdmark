class_name HarpoonChain
extends Node3D
## Draws Brannoc's chain between the two party members who have the "chained" aura (dungeon spec D9).
## Auras already reach every machine, so each one draws the chain by itself. It glows from red to
## green as the pair gets far enough apart to snap it.

const LINKS := 56

## How far apart the pair must be, from the boss data.
var snap_distance: float = 15.0
var _links: MultiMesh
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = CharacterModel.mat(Color(0.16, 0.17, 0.2), 0.35, 0.4)
	_mat.metallic = 0.6
	var link := TorusMesh.new()
	link.inner_radius = 0.07
	link.outer_radius = 0.15
	link.rings = 8
	link.ring_segments = 5
	link.material = _mat
	_links = MultiMesh.new()
	_links.transform_format = MultiMesh.TRANSFORM_3D
	_links.mesh = link
	_links.instance_count = LINKS
	var show := MultiMeshInstance3D.new()
	show.multimesh = _links
	show.top_level = true
	show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(show)
	visible = false


## The chained pair, or an empty list.
static func pair(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	for p in Party.alive(tree):
		if p.auras.has(&"chained"):
			out.append(p)
	if out.size() != 2:
		out.clear()
	return out


func _process(_delta: float) -> void:
	var two := pair(get_tree())
	visible = not two.is_empty()
	if not visible:
		return
	var a := two[0].center()
	var b := two[1].center()
	var tight := clampf(a.distance_to(b) / snap_distance, 0.0, 1.0)
	_mat.emission = Color(1.0, 0.25, 0.1).lerp(Color(0.4, 1.0, 0.4), tight * tight)
	var sag := (1.0 - tight) * 0.8
	var last := a
	for i in LINKS:
		var t := (i + 1.0) / LINKS
		var at := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var along := at - last
		var turn := Basis.looking_at(along.normalized(), Vector3.UP) if along.length() > 0.001 and absf(along.normalized().y) < 0.98 else Basis.IDENTITY
		_links.set_instance_transform(i, Transform3D(turn * Basis(Vector3.BACK, PI * 0.5 * (i % 2)), (at + last) * 0.5) * Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 1.35))))
		last = at
