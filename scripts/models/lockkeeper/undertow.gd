extends Node3D
## A local wake on the draining half. No collision, gameplay timer or screen read.
const SURF:=preload("undertow.gdshader")
const GRAIN:=preload("res://assets/scenery/grain.png")
var surface:=ShaderMaterial.new()
var zone:WaterZone
var drops:CPUParticles3D
var origin:Vector3
var along:Vector3

static func spray(parent:Node3D,at:Vector3,burst:bool) -> CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.emitting=false
	p.one_shot=burst
	p.amount=58 if burst else 38
	p.lifetime=.51
	p.local_coords=false
	p.explosiveness=.91 if burst else .12
	p.direction=Vector3.UP
	p.spread=69
	p.initial_velocity_min=1.4
	p.initial_velocity_max=5.6 if burst else 3.9
	p.gravity=Vector3.DOWN*14
	p.scale_amount_min=.34
	p.scale_amount_max=1.1
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var droplet:=SphereMesh.new()
	droplet.radial_segments=5
	droplet.rings=2
	droplet.radius=.023
	droplet.height=.085
	var glaze:=StandardMaterial3D.new()
	glaze.albedo_color=Color(.54,.76,.8,.76)
	glaze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glaze.roughness=.17
	glaze.emission_enabled=true
	glaze.emission=Color(.32,.42,.46)
	droplet.material=glaze
	p.mesh=droplet
	parent.add_child(p)
	p.global_position=at
	if burst:
		p.top_level=true
		p.finished.connect(p.queue_free)
	p.emitting=true
	return p

func begin(at:Vector3,sink:Vector3) -> void:
	top_level=true
	origin=at
	along=(sink-at).slide(Vector3.UP).normalized()
	if along.is_zero_approx(): along=Vector3.FORWARD
	global_transform=Transform3D(Basis.looking_at(along,Vector3.UP),at)
	for water in get_tree().get_nodes_in_group(&"water"):
		if water is WaterZone and water.contains(at):
			zone=water
			break
	var fan:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(3.85,6.0)
	plane.subdivide_width=17
	plane.subdivide_depth=26
	fan.mesh=plane
	fan.position.z=2.35
	surface.shader=SURF
	surface.set_shader_parameter("grain",GRAIN)
	fan.material_override=surface
	fan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fan)
	drops=spray(self,at,false)

var curved_travel:=-1.0

func turn(tangent:Vector3,distance:float) -> void:
	curved_travel=distance
	var heading:=tangent.slide(Vector3.UP)
	if heading.length_squared()>.0001:
		global_basis=Basis.looking_at(heading.normalized(),Vector3.UP)

func advance(t:float,point:Vector3,floor_y:float) -> float:
	var level:=floor_y+.035
	if is_instance_valid(zone): level=maxf(level,zone.global_position.y+zone.level)
	global_position=Vector3(point.x,level+.033,point.z)
	var travel:=curved_travel if curved_travel>=0 else maxf(0,(point-origin).dot(along))
	surface.set_shader_parameter("strength",smoothstep(0,.16,t)*(1-smoothstep(.69,1,t)))
	surface.set_shader_parameter("travel",travel)
	if t>.79: drops.emitting=false
	return level
