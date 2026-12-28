extends Node3D
## Visual only. One local origin at the lower grille on each side.
const WATER := preload("res://assets/scenery/sluice_flow.gdshader")
const LIP := 7.28
var bank: SluiceHalf
var impact := Node3D.new()
var mist: MultiMeshInstance3D
var spray: MultiMeshInstance3D
var sheet: ShaderMaterial
var pressure := 0.0
var reach := 0.0

func _surface(parent: Node3D, pool: bool) -> ShaderMaterial:
	var mesh := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("grain", load(Scenery.GRAIN))
	mat.set_shader_parameter("phase", 1.7 * bank.side)
	mat.set_shader_parameter("pool", pool)
	var mi := MeshInstance3D.new()
	if pool:
		mesh.size = Vector2(4.8, 1.0 if bank.side > 0 else 3.1)
		mi.rotation.x = -PI/2
		mi.position.y = 0.055
	else:
		mesh.subdivide_width = 22
		mesh.subdivide_depth = 32
		mi.custom_aabb = AABB(Vector3(-2, -8, -0.5), Vector3(4, 9, 4))
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mat

func build(half: SluiceHalf) -> void:
	bank = half
	name = "EastPour" if bank.side > 0 else "WestPour"
	position = Vector3(bank.side * 12, LIP, -16.11)
	pressure = 1.0 if bank.is_wet else 0.0
	sheet = _surface(self, false)
	add_child(impact)
	_surface(impact, true)
	mist = Scenery.motes(impact, Vector3(0, 0.22, 0), Vector3(2.5, 0.28, 0.55), 22, {
		"color": Color(0.69,0.87,0.94,0.31), "travel": Vector3(0,1.45,0.52),
		"wander": 0.52, "life": 1.85, "size": Vector2(0.9,1.8), "grow": 1.65})
	spray = Scenery.motes(impact, Vector3(0, 0.08, 0), Vector3(2.6, 0.14, 0.45), 48, {
		"color": Color(0.81,0.97,1.0,0.9), "travel": Vector3(0,0.88,0.25),
		"wander": 0.25, "life": 0.54, "size": Vector2(0.04,0.13), "hard": 0.45})
	_process(0.0)

func _process(delta: float) -> void:
	var height := maxf(0, bank.water.level)
	var next := move_toward(pressure, 1.0 if bank.is_wet else 0.0, delta * 0.85)
	if next == pressure and reach > 0 and is_equal_approx(impact.position.y, height - LIP):
		return
	pressure = next
	var drop := LIP - height
	reach = (0.61 if bank.side > 0 else 2.38) * lerpf(0.56, 1.0, pressure) * sqrt(drop / LIP)
	impact.position = Vector3(0, -drop, reach)
	impact.scale = Vector3.ONE * lerpf(0.36, 1.0, pressure)
	mist.multimesh.visible_instance_count = roundi(3 + 19 * pressure)
	spray.multimesh.visible_instance_count = roundi(7 + 41 * pressure)
	sheet.set_shader_parameter("pressure", pressure)
	sheet.set_shader_parameter("reach", reach)
	sheet.set_shader_parameter("drop", drop)
