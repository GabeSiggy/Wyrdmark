extends Node3D
## Particle history stays in world space when the weapon turns.
const Forge := preload("res://scripts/models/marrow.gd")
var world_mount := false
var core_anchor := Forge.CORE+Vector3.BACK*.07
var tip_anchor := Vector3(.118,1.82,0)
var grave := false
var soul := false
var breath: MeshInstance3D
var solar := false
var sword := false
var impact := 0.0
var haze: CPUParticles3D
var sparks: CPUParticles3D
var edge: CPUParticles3D
var last := Vector3.ZERO
var lag := 0.0

func _plume(count: int, smoke: bool, life: float) -> CPUParticles3D:
	var fx := CPUParticles3D.new()
	fx.emitting = false
	fx.amount = count
	fx.lifetime = life
	fx.local_coords = false
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = .016
	fx.direction = Vector3.UP
	fx.spread = 38
	fx.gravity = Vector3(0,.065,0)
	fx.initial_velocity_min = .075 if smoke else .19
	fx.initial_velocity_max = .19 if smoke else .37
	fx.randomness = .54
	fx.scale_amount_min = .05 if smoke else .002
	fx.scale_amount_max = .105 if smoke else .006
	fx.color_ramp = Gradient.new()
	fx.color_ramp.colors = PackedColorArray([Color(.42,.38,.31,.14) if smoke else Color(1,.81,.39), Color(.15,.13,.12,0) if smoke else Color(.99,.17,.01,0)])
	var quad := QuadMesh.new()
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	surface.billboard_keep_scale = true
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.vertex_color_use_as_albedo = true
	var falloff := GradientTexture2D.new()
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(.99,.5)
	falloff.gradient = Gradient.new()
	falloff.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	surface.albedo_texture = falloff
	if not smoke:
		surface.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = surface
	fx.mesh = quad
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fx)
	return fx

func _ready() -> void:
	haze = _plume(9,true,.91)
	sparks = _plume(5,false,.68)
	edge = _plume(30,false,.32)
	if sword:
		haze.amount = 3
		haze.scale_amount_min = .013
		haze.scale_amount_max = .037
		sparks.scale_amount_min = .001
		sparks.scale_amount_max = .003
	if soul:
		for motes in [edge,sparks]:
			motes.color_ramp.colors = PackedColorArray([Color(.64,.94,1.),Color(.08,.24,1.,0.)])
		haze.amount = 4
		breath = MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(.22,.36)
		breath.mesh = sheet
		var fire := ShaderMaterial.new()
		fire.shader = preload("res://scripts/models/king_breath.gdshader")
		breath.material_override = fire
		breath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(breath)
	if grave:
		for motes in [edge,sparks]:
			motes.color_ramp.colors = PackedColorArray([Color(.72,1.,.78),Color(.06,.49,.19,0.)])
		haze.amount = 4
		edge.amount = 15
		edge.scale_amount_min = .006
		edge.scale_amount_max = .016
		edge.angular_velocity_min = -220.
		edge.angular_velocity_max = 220.
		var splinter := PrismMesh.new()
		splinter.size = Vector3(.54,2.2,.42)
		splinter.material = edge.mesh.material
		edge.mesh = splinter
	if solar:
		for motes in [edge,sparks]:
			motes.color_ramp.colors = PackedColorArray([Color(1.,.94,.62),Color(1.,.52,.045,0.)])
		sparks.gravity = Vector3(0,.16,0)

func step(dt: float, pose: Transform3D, active_cut: bool, flash: float, mat: ShaderMaterial) -> void:
	if soul:
		breath.transform = pose*Transform3D(Basis.IDENTITY,Vector3(0,.82,.12))
		(breath.material_override as ShaderMaterial).set_shader_parameter("flare",maxf(flash,float(mat.get_shader_parameter("charge"))))
	var core: Vector3 = pose*core_anchor
	var tip: Vector3 = pose*tip_anchor
	var offset := global_transform*tip if world_mount else tip
	lag = lerpf(lag,clampf((last.x-offset.x)/maxf(dt,.001)*.12,-1,1),1.0-exp(-9*dt))
	last = offset
	mat.set_shader_parameter("hit",flash*flash)
	mat.set_shader_parameter("drag",lag)
	for plume in [haze,sparks,edge]:
		var pos: Vector3 = tip if plume==edge else core
		plume.position = pos
		plume.emitting = (world_mount or pos.z<-.25) and (active_cut if plume==edge else not active_cut)
