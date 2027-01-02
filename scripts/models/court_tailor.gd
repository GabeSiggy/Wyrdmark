extends RefCounted
## Fit cloth to the imported rest pose. All instances share geometry, never dye overrides.
static var patterns := {}
var rig: Skeleton3D
var cloth := SurfaceTool.new()

func dress(skeleton: Skeleton3D, hero: StringName, look: Dictionary) -> MeshInstance3D:
	rig = skeleton
	var captain := hero==&"wreck_captain"
	var storm := hero==&"stormcaller"
	if captain:
		_keep_limbs()
	var garment := MeshInstance3D.new()
	garment.name = "OfficerCoat" if captain else ("RainCape" if storm else "LeafSkirt")
	if not patterns.has(hero):
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		if captain:
			# Neck down to the hip. Radius across, depth, height and fore/aft offset.
			_cut([Vector4(.119,.116,1.81,-.006),Vector4(.144,.131,1.732,0),
				Vector4(.259,.173,1.681,0),Vector4(.288,.197,1.586,-.003),
				Vector4(.256,.216,1.473,-.006),Vector4(.234,.207,1.356,-.005),
				Vector4(.213,.174,1.224,.005),Vector4(.225,.188,1.152,0),
				Vector4(.245,.193,1.042,0),Vector4(.217,.162,.947,0)],0,0,0)
			_cut([Vector4(.226,.19,1.161,0),Vector4(.269,.211,1.048,0),
				Vector4(.31,.235,.869,.028),Vector4(.345,.258,.681,.046),
				Vector4(.389,.334,.395,.052)],.09,.69,.068,true)
		elif storm:
			_cut([Vector4(.147,.148,1.77,0),Vector4(.259,.211,1.68,.01),
				Vector4(.305,.243,1.585,.012),Vector4(.348,.267,1.438,.025),
				Vector4(.399,.311,1.284,.039),Vector4(.437,.347,.90,.052)],.52,1.64,.076)
		else:
			_cut([Vector4(.228,.206,1.117,0),Vector4(.278,.225,.988,0),
				Vector4(.332,.245,.856,.012),Vector4(.374,.289,.714,.033),
				Vector4(.406,.321,.643,.039)],.36,.78,.126)
		cloth.generate_normals()
		cloth.generate_tangents()
		patterns[hero] = cloth.commit()
	garment.mesh = patterns[hero]
	var tint: Color = look["body"]
	var ground := Color("1d3940") if captain else (Color("283859") if storm else Color("514932"))
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://scripts/models/mantle.gdshader")
	var scan := "linen" if storm else "wool"
	fabric.set_shader_parameter("picture",RealSurfaces.scan_picture(scan,"color"))
	fabric.set_shader_parameter("bumps",RealSurfaces.scan_picture(scan,"normal"))
	fabric.set_shader_parameter("tint",ground.lerp(tint,.34))
	fabric.set_shader_parameter("braid",Color("b4cbe2") if storm else Color("b68c52"))
	fabric.set_shader_parameter("wind",.024 if storm else .014)
	garment.material_override = fabric
	garment.skin = rig.create_skin_from_rest_transforms()
	rig.add_child(garment)
	garment.skeleton = garment.get_path_to(rig)
	return garment

# Use the animated hands and limbs from the shared rig. Remove the Knight's
# breastplate, cloak, hip tassets and shoulders from the Captain instance only.
func _keep_limbs() -> void:
	var source := rig.find_child("outfit_barrow_knight",true,false) as MeshInstance3D
	if not source or not source.skin: return
	var key := &"officer_limbs"
	var surfaces: Array = []
	if not patterns.has(key):
		var keep := {}
		for i in source.skin.get_bind_count():
			var joint := source.skin.get_bind_name(i)
			if joint==&"" and source.skin.get_bind_bone(i)>=0:
				joint = rig.get_bone_name(source.skin.get_bind_bone(i))
			keep[i] = String(joint).get_slice("_",0) in ["upper","fore","hand","thigh","shin","foot"]
		var result := ArrayMesh.new()
		for j in source.mesh.get_surface_count():
			var data := source.mesh.surface_get_arrays(j)
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
			var stride: int = bones.size()/data[Mesh.ARRAY_VERTEX].size()
			var chosen := PackedInt32Array()
			for t in range(0,indices.size(),3):
				var first: int = indices[t]*stride
				var amount := 0.0
				for n in range(first,first+stride):
					if keep.get(bones[n],false): amount += weights[n]
				if amount>=.45:
					chosen.append(indices[t])
					chosen.append(indices[t+1])
					chosen.append(indices[t+2])
			if chosen.is_empty(): continue
			surfaces.append(j)
			data[Mesh.ARRAY_INDEX] = chosen
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
		patterns[key] = [result,surfaces]
	var item := MeshInstance3D.new()
	item.name = "OfficerLimbs"
	item.mesh = patterns[key][0]
	item.skin = source.skin
	item.transform = source.transform
	source.get_parent().add_child(item)
	item.skeleton = item.get_path_to(rig)
	for j in item.mesh.get_surface_count():
		item.set_surface_override_material(j,source.get_active_material(patterns[key][1][j]))
	source.hide()

func _cut(rows: Array, opening: float, hem: float, torn: float, split := false) -> void:
	var cols := 72
	var last := []
	for i in rows.size():
		var row: Vector4 = rows[i]
		var current := []
		var t := i/float(rows.size()-1)
		for j in (cols+2 if split else cols+1):
			var right := split and j>cols/2
			var u := (j-1 if right else j)/float(cols)
			var gap := lerpf(opening,hem,t*t)
			var a := lerpf(gap,TAU-gap,u)
			if split:
				# Duplicate the back seam and part the two tails below the belt.
				var panel := minf(u,1.-u)*2.
				var slit := .21*smoothstep(.18,1.,t)
				a = lerpf(gap,PI-slit,panel)
				if right: a = TAU-a
			var fold := (.008*sin(13*a+t*2)+.004*cos(26*a-t*4)+.003*sin(7*a+t))*(1+t*1.2 if torn else 1.0)
			var height := row.z+torn*pow(t,5)*(.46*sin(a*9)+.27*cos(a*17)+.22*sin(a*32)+1.25*absf(2*u-1))
			var p := Vector3(sin(a)*(row.x+fold),height,row.w-cos(a)*(row.y+fold))
			var bones := ["hips","spine","chest"]
			var k := smoothstep(1.155,1.31,height)
			var l := smoothstep(1.31,1.50,height)
			var weights := PackedFloat32Array([1-k,k-l,l,0])
			if torn>0:
				var trail := smoothstep(.09,.62,-cos(a))
				var leg := smoothstep(.05,.81,cos(a))
				var fall := smoothstep(.0,.48,t)
				var wind := smoothstep(.05,.94,t)
				if rows[0].z>1.5:
					bones = ["chest","cape_2","cape_1"]
					weights = PackedFloat32Array([1-wind,wind*.68,wind*.32,0])
				else:
					bones = ["hips","cape_3","thigh_r" if p.x>0 else "thigh_l"]
					weights = PackedFloat32Array([1-fall*(trail*.54+leg*.57),fall*trail*.54,fall*leg*.57,0])
			var ids := PackedInt32Array([rig.find_bone(bones[0]),rig.find_bone(bones[1]),rig.find_bone(bones[2]),0])
			current.append([p,Vector2((u*2.-(1. if right else 0.)) if split else u,t),ids,weights,Color(.8+fold*12,.8+fold*12,.8+fold*12,1 if torn else 0)])
			if i==0 or j==0 or (right and j==cols/2+1): continue
			for v in [last[j-1],current[j-1],current[j],last[j-1],current[j],last[j]]:
				cloth.set_uv(v[1])
				cloth.set_bones(v[2])
				cloth.set_weights(v[3])
				cloth.set_color(v[4])
				cloth.add_vertex(v[0])
		last = current
