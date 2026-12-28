extends RefCounted
## First-pass rig attachments and non-colliding orders.
const FOG := Color("368e91a0")
const LIGHT := Color("74ffe4")
const DEEP := Color("15394b")
const BRASS := Color("d9a754")

static func piece(root: Node3D, p: Vector3, size: Vector3, color: Color, sides := 0, taper := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if sides > 0:
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = sides
		cylinder.height = 1.0
		cylinder.top_radius = 0.5*taper
		n.mesh = cylinder
	else:
		n.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if color == LIGHT or color == FOG:
		mat.emission_enabled = true
		mat.emission = color * 0.55
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	n.position = p
	n.scale = size
	return n

static func hat(root: Node3D, y: float) -> void:
	piece(root,Vector3.UP*y,Vector3(.98,.13,.89),DEEP,3,1.15)
	piece(root,Vector3.UP*(y+.075),Vector3(1.14,.024,1.04),BRASS,3)
	piece(root,Vector3.UP*(y+.13),Vector3(.46,.21,.42),DEEP,12,.85)
	piece(root,Vector3(.22,y+.24,.04),Vector3(.085,.42,.08),LIGHT,6,.24).rotation.z = -.55

static func sailor() -> Node3D:
	var n := Node3D.new()
	piece(n,Vector3(0,.85,0),Vector3(.16,1.06,.14),FOG,8,3.5)
	piece(n,Vector3(0,1.47,0),Vector3(.32,.36,.31),FOG,10,.9)
	hat(n,1.64)
	for sign_x in [-1,1]:
		piece(n,Vector3(.065*sign_x,1.48,-.155),Vector3(.06,.032,.03),LIGHT)
		piece(n,Vector3(.295*sign_x,1.14,0),Vector3(.145,.5,.17),FOG,8).rotation.z = sign_x*.25
	piece(n,Vector3(.43,1.19,-.26),Vector3(.075,.92,.06),LIGHT,5,.28).rotation.x = -.74
	return n

static func broadside(world: Node, at: Vector3, dir: Vector3, side: int) -> void:
	var battery := Node3D.new()
	world.add_child(battery)
	var flank := dir.cross(Vector3.UP).normalized()*side
	battery.global_position = at + flank*8.0 + Vector3.UP*3.4
	battery.look_at(at)
	piece(battery,Vector3.ZERO,Vector3(11,1.9,1.2),FOG)
	for y in [-.78,.8]:
		piece(battery,Vector3.UP*y,Vector3(11.4,.09,1.45),LIGHT)
	for i in range(-2,3):
		var gun := piece(battery,Vector3(i*2,0,-1.1),Vector3(.95,2.9,.95),DEEP,12,.74)
		gun.rotation.x = -PI/2
		piece(battery,Vector3(i*2,0,-2.54),Vector3(.86,.22,.86),LIGHT,12).rotation.x = -PI/2
		Fx.streak(world, battery.to_global(Vector3(i*2,0,-2.7)), at + dir*i, LIGHT, .18, .4)
	var fade := battery.create_tween()
	fade.tween_interval(.42)
	fade.tween_property(battery,"scale",Vector3(.98,.01,.1),.28)
	fade.tween_callback(battery.queue_free)
