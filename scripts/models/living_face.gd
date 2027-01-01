extends RefCounted
## Author in the imported head's rest coordinates. One shared mesh per source,
## with eyelid motion on the instance so party members blink independently.
static var heads := {}
var iris := ShaderMaterial.new()
var focus: StandardMaterial3D
var last_energy := -1.0
var timer := 0.0
var rng := RandomNumberGenerator.new()

func fit(piece: MeshInstance3D, storm: bool) -> void:
	rng.seed = piece.get_instance_id()
	timer = rng.randf_range(1.2,4.5)
	var source := piece.mesh as ArrayMesh
	if not heads.has(source):
		var result := ArrayMesh.new()
		for j in source.get_surface_count():
			var data := source.surface_get_arrays(j)
			var mat := source.surface_get_material(j)
			var eyes := mat.resource_name == ("GlowStorm" if storm else "FocusLeaf")
			if eyes:
				var coords := PackedVector2Array()
				for pt: Vector3 in data[Mesh.ARRAY_VERTEX]:
					coords.append(Vector2(pt.x if storm else -pt.z,pt.y-1.9)*100.)
				data[Mesh.ARRAY_TEX_UV] = coords
			elif storm and mat.resource_name=="Skin":
				_sculpt(data)
			var flags := source.surface_get_format(j) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
			result.surface_set_material(j,mat)
		heads[source] = result
	piece.mesh = heads[source]
	for j in piece.mesh.get_surface_count():
		if piece.mesh.surface_get_material(j).resource_name == ("GlowStorm" if storm else "FocusLeaf"):
			if not storm:
				focus = piece.get_active_material(j) as StandardMaterial3D
			iris.shader = preload("res://scripts/models/iris.gdshader")
			iris.set_shader_parameter("storm",storm)
			piece.set_surface_override_material(j,iris)

func _sculpt(data: Array) -> void:
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	for i in vertices.size():
		var p := vertices[i]
		if p.z > -.09 or p.y < 1.74: continue
		var x := absf(p.x)
		var cheek := _oval(x,p.y,.048,1.851,.022,.017)
		var socket := _oval(x,p.y,.033,1.877,.023,.009)
		var hollow := _oval(x,p.y,.051,1.818,.017,.024)
		var lip := _oval(x,p.y,0,1.803,.028,.006)
		var fold := _oval(x,p.y,.022+(1.833-p.y)*.35,1.819,.004,.018)
		vertices[i].z += .003*hollow-.004*cheek-.001*lip
		var shade := 1.0-.38*socket-.22*hollow-.32*fold
		colors[i] *= Color(shade+.08*cheek,shade-.32*lip,shade-.24*lip)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_COLOR] = colors

func _oval(x: float,y: float,cx: float,cy: float,w: float,h: float) -> float:
	return exp(-Vector2((x-cx)/w,(y-cy)/h).length_squared())

func shut(closed: bool) -> void:
	iris.set_shader_parameter("lid",1.0 if closed else 0.0)
	timer = rng.randf_range(1.2,4.5)

func advance(delta: float) -> void:
	if focus and last_energy != focus.emission_energy_multiplier:
		last_energy = focus.emission_energy_multiplier
		iris.set_shader_parameter("focus_energy",last_energy)
	timer -= delta
	if timer>0: return
	var t := -timer
	var close := smoothstep(0.,.065,t)*(1.-smoothstep(.085,.205,t))
	iris.set_shader_parameter("lid",close)
	if t>=.205:
		timer = rng.randf_range(2.4,5.8)
