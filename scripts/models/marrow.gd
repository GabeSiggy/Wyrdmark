extends RefCounted
## Exported in Knight grip space. Keep the imported buffers shared between players.
const MODEL := preload("res://assets/models/marrow/marrow.glb")
const TIP := Vector3(.207,1.966,0)
const CORE := Vector3(-.043,.919,0)
static var source: ArrayMesh

static func forge() -> ArrayMesh:
	if source==null:
		var scene := MODEL.instantiate()
		var parts := scene.find_children("*","MeshInstance3D",true,false)
		source = parts[0].mesh if not parts.is_empty() else scene.mesh
		scene.free()
	var mesh := source.duplicate() as ArrayMesh
	var metal := ShaderMaterial.new()
	metal.shader = preload("res://scripts/models/marrow.gdshader")
	metal.set_shader_parameter("pigment",preload("res://assets/models/marrow/albedo.png"))
	metal.set_shader_parameter("relief",preload("res://assets/models/marrow/normal.png"))
	metal.set_shader_parameter("finish",preload("res://assets/models/marrow/orm.png"))
	metal.set_shader_parameter("heat",preload("res://assets/models/marrow/heat.png"))
	mesh.surface_set_material(0,metal)
	mesh.resource_name = "Marrow Reaper"
	return mesh
