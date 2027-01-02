extends "res://tests/autotest_action.gd"
## Inspect the actual equipped models. Use --clay for the original silhouette comparison.
var due := "--gravekeepers-due" in OS.get_cmdline_user_args()
var axe := due or "--hollow-king" in OS.get_cmdline_user_args()
var key := "gravekeepers_due" if due else "hollow_king" if axe else "sunshard" if "--sun" in OS.get_cmdline_user_args() else "ember_sentence"
var clay_review := "--clay" in OS.get_cmdline_user_args()
var folder := ("res://.godot/sword_shapes/" if clay_review else "res://.godot/sword_finish/")+key+"/"
var movie := "--movie" in OS.get_cmdline_user_args()
var target := "--target" in OS.get_cmdline_user_args()

func study_mesh() -> Mesh:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var file := ProjectSettings.globalize_path("res://.godot/sword_shapes/"+key+".glb")
	if doc.append_from_file(file,state)!=OK: return null
	var root := doc.generate_scene(state)
	var items := root.find_children("*","MeshInstance3D",true,false)
	var result: Mesh = items[0].mesh if items.size()==1 else null
	root.free()
	return result

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	if id.is_valid_int():
		frame.save_jpg(folder+id+".jpg",.96)
	else:
		frame.save_png(folder+id+".png")

func run() -> void:
	Game.debug_god_mode = true
	Settings.eye_fov=80.0
	await wait(1.6)
	p = Net.local_player()
	Cosmetics.equip("weapon",StringName("weapon_twin_regents" if axe else "weapon_"+key))
	await wait(.8)
	var w := p.model.find_child("RelicWeapon",true,false) as MeshInstance3D
	var item := (p.eye_weapon.arm.socket.get_child(0) if axe else p.eye_weapon.held_item) as MeshInstance3D
	var mesh := study_mesh() if clay_review else w.mesh if w else null
	check(mesh!=null and w!=null and item!=null,"both weapon mounts and mesh")
	if failed:
		get_tree().quit(failed)
		return
	var bounds := mesh.get_aabb()
	print(key," bounds ",bounds," grip ",p.eye_weapon.heavy)
	if axe:
		check(p.eye_weapon.heavy=="axe","axe rig")
		check(bounds.size.y>1.9 and bounds.size.y<2.1 and bounds.size.x>(.72 if due else .85),"axe scale")
		if clay_review:
			# Preview only. Use the existing axe combat data and upright Knight pose.
			p.eye_weapon.knight.guard_axis = Vector3(.32,.76,-.63).normalized()
			if due:
				item.rotate_y(PI-.36)
				p.eye_weapon.knight.guard_axis = Vector3(.32,.86,-.49).normalized()
			var model := p.model as ClassModel
			model.sword_guard = ClassModel.SwordGuard.new()
			model.skeleton.add_child(model.sword_guard)
			w.rotate_y(PI)
			if not target: p.eye_weapon.effects.hide()
	else:
		check(bounds.size.y>2.2 and bounds.size.y<2.4 and bounds.size.z>.1,"centimetres to metres")
	if clay_review:
		var clay := StandardMaterial3D.new()
		clay.albedo_color=Color(.58,.58,.58)
		clay.roughness=.76
		for mount in [item,w]:
			mount.mesh=mesh
			mount.material_override=clay
	else:
		var count := (mesh as ArrayMesh).surface_get_array_index_len(0)/3
		print("Weapon triangles ",count)
		check(count>0 and count<75000 and mesh.get_surface_count()==1,"single surface under budget")
		check(item.mesh.get_aabb()==bounds and item.mesh.surface_get_material(0)!=mesh.surface_get_material(0),"same shape with independent charge")
		check(item.mesh.surface_get_material(0) is ShaderMaterial,"baked surface")
	if due and not clay_review:
		check(p.eye_weapon.wake.grave and p.eye_weapon.wake.edge.mesh is PrismMesh,"bone splinter trail")
		check(p.eye_weapon.effects.tint.g>p.eye_weapon.effects.tint.b,"grave light")
	elif axe and not clay_review:
		check(p.eye_weapon.wake.soul and p.eye_weapon.wake.breath.is_inside_tree(),"soul fire on the equipped axe")
		check(p.eye_weapon.effects.tint.b>p.eye_weapon.effects.tint.r,"cold trail")
	if target: folder+="target/"
	DirAccess.make_dir_recursive_absolute(folder)
	for layer in get_tree().root.find_children("*","CanvasLayer",true,false):
		layer.visible=false
	for label in get_tree().root.find_children("*","Label3D",true,false):
		label.hide()
	p.global_position=Vector3(-22,.1,-7.4) if target else Vector3(12,2.7,-2)
	p.camera_yaw=0 if target else 1.04
	p.camera_pitch=-.15 if target else -.04
	await wait(.7)
	print("Eye axis ",p.eye_weapon.grip.basis.y.normalized())
	check(p.eye_weapon.grip.basis.y.normalized().y>(.7 if axe else .92),"upright first person guard")
	await snap("eye")
	var peak := 0.0
	if movie or target:
		for i in 120:
			if i==32: hold(true)
			if i==39: hold(false)
			if not clay_review:
				var mat := item.mesh.surface_get_material(0) as ShaderMaterial
				peak = maxf(peak,float(mat.get_shader_parameter("hit")))
			await snap("%04d"%i)
	if target:
		check(p.eye_weapon.effects.hits>0,"connected with training target")
		if not clay_review:
			check(peak>.1 and p.eye_weapon.effects.flash<.05,"hit lights the blade then cools")
		get_tree().quit(failed)
		return
	p._set_perspective(false)
	for label in get_tree().root.find_children("*","Label3D",true,false):
		label.hide()
	await wait(.7)
	print("World axis ",w.global_basis.y.normalized()," grip ",w.global_position-p.global_position)
	check(w.global_basis.y.normalized().y>.92,"upright world guard")
	var cam := Camera3D.new()
	add_child(cam)
	cam.near=.02
	cam.fov=51
	cam.make_current()
	for id in ["front","side","guard","blade"]:
		var point := p.global_position+Vector3.UP*1.58
		var dir := p.facing()
		if id=="side": dir=dir.rotated(Vector3.UP,1.28)
		if id=="front": dir=dir.rotated(Vector3.UP,-.32)
		if axe and id in ["guard","blade"]:
			point=w.global_transform*(Vector3.UP*1.04)
			dir=w.global_basis.z.normalized()
			if dir.dot(p.facing())<0: dir=-dir
			dir*=1.05 if id=="guard" else 1.55
		elif id in ["guard","blade"]:
			point=w.global_transform*(Vector3.UP*(.34 if id=="guard" else 1.28))
			dir=(w.global_basis.z+.15*w.global_basis.x).normalized()
			if dir.dot(p.facing())<0: dir=-dir
			dir*=1.18 if id=="guard" else 1.57
		else:
			dir*=4.4
		cam.global_position=point+dir
		cam.look_at(point,Vector3.UP)
		await wait(.1)
		await snap(id)
	get_tree().quit(failed)
