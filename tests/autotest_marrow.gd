extends "res://tests/autotest_action.gd"
const Forge := preload("res://scripts/models/marrow.gd")
var folder := "res://.godot/marrow/"
var movie := "--marrow-movie" in OS.get_cmdline_user_args()

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	if id.is_valid_int():
		frame.save_jpg(folder+id+".jpg",.96)
	else:
		frame.save_png(folder+id+".png")

func run() -> void:
	Game.debug_god_mode = true
	await wait(1.6)
	p = Net.local_player()
	Cosmetics.equip("weapon",&"weapon_marrow_reaper")
	await wait(.8)
	var w := p.model.find_child("RelicWeapon",true,false) as MeshInstance3D
	var bounds := w.mesh.get_aabb()
	print("Reaper ",bounds," pose ",w.global_transform," player ",p.global_position)
	check(bounds.size.y>2.6 and bounds.size.y<2.9 and bounds.size.z>.13,"grip scale")
	check(p.eye_weapon.heavy=="glaive" and p.eye_weapon.relic_id==22,"first person mount")
	if "--edge-test" in OS.get_cmdline_user_args():
		p.global_position=Vector3(-22,.1,-7.4)
		p.camera_yaw=0
		p.camera_pitch=-.15
		await wait(1.)
		var eye := p.eye_weapon
		var peaks := [0.,0.,0.]
		var alignment := [0.,0.,0.]
		hold(true)
		for frame in 180:
			await get_tree().process_frame
			var k := eye.knight
			if k.drive>peaks[k.move]:
				peaks[k.move]=k.drive
				var edge := eye.grip.basis*Vector3.RIGHT.rotated(Vector3.UP,eye.marrow_roll)
				alignment[k.move]=edge.dot([Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN][k.move])
			if peaks[2]>.99: break
		hold(false)
		print("Edge projections ",alignment," drive ",peaks)
		for i in 3: check(peaks[i]>.9 and alignment[i]>.75,"leading edge %s"%i)
		get_tree().quit(failed)
		return
	if "--marrow-hit" in OS.get_cmdline_user_args():
		p.global_position=Vector3(-22,.1,-7.4)
		p.camera_yaw=0
		p.camera_pitch=-.15
		await wait(1.0)
		var fx := p.eye_weapon.effects
		var peak := 0.0
		if movie:
			folder += "target/"
			DirAccess.make_dir_recursive_absolute(folder)
			for layer in get_tree().root.find_children("*","CanvasLayer",true,false):
				layer.visible=false
		for i in 120:
			if i==32: hold(true)
			if i==39: hold(false)
			peak=maxf(peak,fx.flash)
			if movie: await snap("%04d"%i)
			else: await get_tree().physics_frame
		check(fx.hits>0 and peak>.3,"real impact charges ember")
		check(fx.flash<.05,"ember cools")
		get_tree().quit(failed)
		return
	if DisplayServer.get_name()=="headless":
		get_tree().quit(failed)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	for layer in get_tree().root.find_children("*","CanvasLayer",true,false):
		layer.visible=false
	for label in get_tree().root.find_children("*","Label3D",true,false):
		label.hide()
	p.global_position=Vector3(12,2.7,-2)
	p.camera_yaw=1.04
	p.camera_pitch=-.04
	await wait(.4)
	await snap("eye")
	if movie:
		for i in 180:
			if i==86: hold(true)
			if i==96: hold(false)
			await snap("%04d"%i)
	p._set_perspective(false)
	for label in get_tree().root.find_children("*","Label3D",true,false):
		label.hide()
	await wait(.4)
	var cam := Camera3D.new()
	add_child(cam)
	cam.near=.02
	cam.fov=51
	cam.make_current()
	for id in ["front","side","skull","blade"]:
		var point := p.global_position+Vector3.UP*1.23
		var dir := p.facing()
		if id=="side": dir=dir.rotated(Vector3.UP,1.28)
		if id=="front": dir=dir.rotated(Vector3.UP,-.32)
		if id in ["skull","blade"]:
			point=w.global_transform*(Forge.CORE+Vector3.UP*(.15 if id=="skull" else .57))
			dir=(w.global_basis.z+.15*w.global_basis.x).normalized()
			if dir.y<0: dir=-dir
			dir*=.65 if id=="skull" else 1.13
		else:
			dir*=3.36
		cam.global_position=point+dir
		cam.look_at(point,Vector3.UP)
		await wait(.1)
		await snap(id)
	get_tree().quit(failed)
