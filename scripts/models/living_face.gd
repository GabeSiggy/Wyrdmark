extends RefCounted
## Author in the imported head's rest coordinates. One shared mesh per source,
## with eyelid motion on the instance so party members blink independently.
static var heads := {}
static var officer: ArrayMesh
var iris := ShaderMaterial.new()
var focus: StandardMaterial3D
var last_energy := -1.0
var timer := 0.0
var rng := RandomNumberGenerator.new()

func fit(piece: MeshInstance3D, storm: bool, captain := false) -> void:
	rng.seed = piece.get_instance_id()
	timer = rng.randf_range(1.2,4.5)
	var source := piece.mesh as ArrayMesh
	var finishes := {}
	if captain:
		for j in source.get_surface_count():
			finishes[source.surface_get_material(j).resource_name] = piece.get_active_material(j)
	if captain and officer:
		piece.mesh = officer
		_set_eyes(piece,true,true,finishes)
		return
	var bind := -1
	if captain:
		# Keep the sword rig. Transfer only the human head, without magical scars.
		for i in piece.skin.get_bind_count():
			if piece.skin.get_bind_name(i)==&"head" or piece.skin.get_bind_bone(i)==(piece.get_node(piece.skeleton) as Skeleton3D).find_bone("head"):
				bind = i
				break
		if bind<0: return
		var body := (load(ClassData.of(&"stormcaller").model) as PackedScene).instantiate()
		source = (body.find_child("body_head",true,false) as MeshInstance3D).mesh
		body.free()
	if captain or not heads.has(source):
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
			if captain:
				_fit_officer(data,bind,eyes,mat.resource_name)
			var flags := source.surface_get_format(j) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
			result.surface_set_material(j,mat)
		if captain:
			officer = result
		else:
			heads[source] = result
	piece.mesh = officer if captain else heads[source]
	_set_eyes(piece,storm,captain,finishes)

func _set_eyes(piece: MeshInstance3D,storm: bool,captain: bool,finishes: Dictionary) -> void:
	for j in piece.mesh.get_surface_count():
		var id := piece.mesh.surface_get_material(j).resource_name
		if finishes.has(id):
			piece.set_surface_override_material(j,finishes[id])
		if id == ("GlowStorm" if storm else "FocusLeaf"):
			if not storm:
				focus = piece.get_active_material(j) as StandardMaterial3D
			iris.shader = preload("res://scripts/models/iris.gdshader")
			iris.set_shader_parameter("storm",storm)
			iris.set_shader_parameter("human",captain)
			piece.set_surface_override_material(j,iris)

func _fit_officer(data: Array,bind: int,eyes: bool,id: String) -> void:
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	bones.fill(bind)
	data[Mesh.ARRAY_BONES] = bones
	if eyes:
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0,indices.size(),3):
			var p := pts[indices[i]]
			if absf(p.y-1.885)<.019 and absf(absf(p.x)-.032)<.018:
				keep.append_array(indices.slice(i,i+3))
		data[Mesh.ARRAY_INDEX] = keep
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	for i in pts.size():
		var p := pts[i]
		if id=="Skin":
			var x := absf(p.x)
			var jaw := (1.-smoothstep(1.795+x*.7,1.812+x*.7,p.y))*smoothstep(.065,.11,-p.z)
			var whiskers := _oval(x,p.y,.018,1.815,.018,.006)
			var stubble := maxf(whiskers,jaw)*(1.-_oval(x,p.y,0.,1.804,.026,.007))
			colors[i] *= Color.WHITE.lerp(Color(.54,.56,.59),stubble)
			# Wind-burn across the nose and cheekbones, shadow under the eyes.
			var weather := _oval(x,p.y,.046,1.857,.032,.018)
			var tired := _oval(x,p.y,.033,1.874,.019,.006)
			colors[i] *= Color(1.-tired*.26,1.-weather*.21-tired*.34,1.-weather*.18-tired*.22)
			# A healed cut below the left eye.
			var cut := _oval(p.x,p.y,-.047+(p.y-1.854)*.43,1.854,.0035,.023)
			colors[i] = colors[i].lerp(Color(1.,.61,.5),cut*.85)
			p.z += .002*cut
			p.z += .008*_oval(x,p.y,0.,1.84,.014,.024)
		if id=="Hair":
			p.z += .004
			p.y -= .006+.004*(1.-smoothstep(.012,.05,absf(p.x)))
		p.y = 1.91+(p.y-1.885)*.91
		p.x *= .89+.065*(1.-smoothstep(1.81,1.90,p.y))
		p.z = p.z*.93-.009
		pts[i] = p
	data[Mesh.ARRAY_VERTEX] = pts
	data[Mesh.ARRAY_COLOR] = colors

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
