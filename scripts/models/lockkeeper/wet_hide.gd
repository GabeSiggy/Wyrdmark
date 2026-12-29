extends Node
## Attached to the model, so it follows the same skin into the drain.
var actor:RealTrashModel
var wet:=false

func dress(model:RealTrashModel,materials:Dictionary) -> void:
	actor=model
	process_priority=model.process_priority+1
	var mesh:=model._body
	for i in mesh.mesh.get_surface_count():
		var source:=mesh.get_surface_override_material(i) as ShaderMaterial
		if not source or source.shader!=RealSurfaces.SHADER: continue
		if not materials.has(source):
			# Share the textures, never mutate the material worn elsewhere.
			var finish:=source.duplicate() as ShaderMaterial
			var rough:Vector2=source.get_shader_parameter(&"rough")
			finish.set_shader_parameter(&"rough",rough*Vector2(.68,.79))
			materials[source]=finish
		mesh.set_surface_override_material(i,materials[source])
	model.add_child(self)

func _process(_delta:float) -> void:
	var e:=actor.host as Enemy
	if e:
		wet=e.is_soaked()
		if e.auras.has(&"warded"):
			actor._body.set_instance_shader_parameter(&"aura",Vector3(.083,.036,.009))
			return
		if e.auras.has(&"shelled"): return
	if wet:
		# The shared worn shader adds aura as emission in linear space.
		actor._body.set_instance_shader_parameter(&"aura",Vector3(.009,.017,.019))
