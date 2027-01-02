class_name HangingCut
extends Node3D
## A blow that was struck and hasn't landed yet (specs/glassmere/orchardist.md LO2, LO3). It hangs in the
## air as a pale line. At the Chime it lands, all along its length.

const PALE := Color("cfeaf2")
const SOON := Color("ffd27a")

## The line on the ground, x and z.
var points := PackedVector2Array()
var width: float = 2.6
## Seconds until the line can't be seen any more. INF: it stays.
var shows: float = INF
var _ground: Callable
var _line := StandardMaterial3D.new()
var _band := StandardMaterial3D.new()
var _seen: float = 0.0


static func make(parent: Node, p_points: PackedVector2Array, p_width: float, p_shows: float, ground: Callable) -> HangingCut:
	var c := HangingCut.new()
	c.points = p_points
	c.width = p_width
	c.shows = p_shows
	c._ground = ground
	parent.add_child(c)
	c._build()
	return c


func _build() -> void:
	for m: StandardMaterial3D in [_line, _band]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(PALE, 0.0)
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := _finer()
	for i in fine.size() - 1:
		var a := fine[i]
		var b := fine[i + 1]
		# The edge of a bend belongs to both pieces, so the band has no gaps.
		var side_a := (b - fine[maxi(0, i - 1)]).normalized().orthogonal() * width * 0.5
		var side_b := (fine[mini(fine.size() - 1, i + 2)] - a).normalized().orthogonal() * width * 0.5
		var ends := 0.07 * minf(1.0, minf(i + 0.3, fine.size() - 1.3 - i) * 0.5)
		_quad(blade, _at(a, 1.2 - ends), _at(b, 1.2 - ends), _at(b, 1.2 + ends), _at(a, 1.2 + ends))
		_quad(band, _at(a - side_a, 0.07), _at(b - side_b, 0.07), _at(b + side_b, 0.07), _at(a + side_a, 0.07))
	_show(blade.commit(), _line)
	_show(band.commit(), _band)
	# Three leaves stopped where the blades went through. They stay when the line fades.
	var s := Sculpt.new(randi() % 999)
	s.stuff = Sculpt.Stuff.CLOTH
	s.floor_dark = 0.0
	for k in 3:
		var on := fine[clampi(int(fine.size() * (k + 0.5) / 3.0), 0, fine.size() - 1)]
		for j in 2:
			NessaModel._leaf(s, _at(on, 1.05 + j * 0.3) + Vector3(0.12 * j, 0, 0.1), Vector3.UP, Vector3(cos(k * 2.0 + j), 0.3, sin(k * 2.0 + j)).normalized(), 0.3, Color("e8dcc0"))
	s.commit(self)


func _finer() -> PackedVector2Array:
	var fine := PackedVector2Array()
	for i in points.size() - 1:
		var many := maxi(1, int(points[i].distance_to(points[i + 1]) / 1.5))
		for k in many:
			fine.append(points[i].lerp(points[i + 1], float(k) / many))
	fine.append(points[-1])
	return fine


func _at(p: Vector2, up: float) -> Vector3:
	return Vector3(p.x, float(_ground.call(p.x, p.y)) + up, p.y)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(p)


func _show(mesh: Mesh, look: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = look
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _process(delta: float) -> void:
	shows -= delta
	_seen = move_toward(_seen, 1.0 if shows > 0.0 else 0.0, delta * 2.5)
	_line.albedo_color.a = _seen
	_band.albedo_color.a = _seen * 0.24


func contains(at: Vector3) -> bool:
	return distance_to(at) < 0.0


## Below 0 you stand in it.
func distance_to(at: Vector3) -> float:
	var flat := Vector2(at.x, at.z)
	var near := INF
	for i in points.size() - 1:
		near = minf(near, flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, points[i], points[i + 1])))
	return near - width * 0.5


## The next one to land turns gold.
func warn() -> void:
	shows = INF
	_seen = 1.0
	_line.albedo_color = Color(SOON, 1.0)
	_band.albedo_color = Color(SOON, 0.4)


func land() -> void:
	set_process(false)
	_line.albedo_color = Color(4.0, 4.0, 3.6, 1.0)
	_band.albedo_color = Color(1.0, 1.0, 0.95, 0.75)
	var fine := _finer()
	for i in range(0, fine.size(), 4):
		Fx.spray(get_parent(), _at(fine[i], 0.2), Color("b87a3c"), 7, 6.0, true, 0.5)
	var middle := fine[fine.size() / 2]
	Fx.sound(get_parent(), "orchard_land", _at(middle, 1.0), 2.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_line, "albedo_color:a", 0.0, 0.4)
	tw.tween_property(_band, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(queue_free)
