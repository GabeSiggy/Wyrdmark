# Reproduce the Great Sluice visual comparison

Temporary review script from the tree-studio checkout, captured with Godot 4.8 Forward+. Use a disposable checkout of f461db7. Save the fenced block as tests/autotest_sizing.gd and run the following after the Godot import. It writes five JPEGs to the Godot user folder. The original capture wrote to the parent directory. Close other game instances first and use an isolated profile.

    godot --path . --windowed --resolution 960x540 --quit-after 600 -- --autotest=sizing --room=senan

This freezes gameplay, scales the hall, keeps the boss at the original size, and draws two high galleries with stairs and elevated gear wheels. This is a camera comparison only. Lights, floor texture scale, prompt range, fog, and warning geometry have not been retuned. No collision, navmesh or new mechanics. See the [handoff](CHATGPT.md).

~~~gdscript
extends Node
func _ready():
	call_deferred("run")
func run():
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/salt_court_trial.tscn")
	await get_tree().scene_changed
	await get_tree().create_timer(.65).timeout
	var scene=get_tree().current_scene

	for ui in scene.find_children("*","CanvasLayer",true,false):ui.visible=false
	var viewport=SubViewport.new()
	viewport.size=Vector2i(3840,2160)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.world_3d=get_viewport().world_3d
	add_child(viewport)
	var cam=Camera3D.new()
	viewport.add_child(cam)
	cam.current=true
	for label in scene.find_children("*","Label3D",true,false): label.hide()
	cam.far=700
	cam.fov=65
	scene.player.visible=false
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	var room=scene.room
	var boss=room.boss
	var original=boss.global_transform
	for mult in [1.0,2.0,2.5,1.3]:
		var sy=2.0 if mult==1.3 else mult
		room.scale=Vector3(mult,sy,mult)
		boss.global_transform=Transform3D(original.basis,original.origin*mult)
		var gallery=Node3D.new()
		scene.add_child(gallery)
		if mult>1:
			build_gallery(gallery,mult)
		cam.position=Vector3(0,2.4,16*mult)
		cam.look_at(Vector3(0,5,-9*mult))
		await snap(viewport,str(mult))
		if mult==1.3:
			cam.position=Vector3(14,6.4,6)
			cam.look_at(Vector3(0,3,-9*mult))
			await snap(viewport,"high")
		gallery.queue_free()
	get_tree().quit()

func snap(viewport,name_tag):
	for i in 7: await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_jpg("user://sluice-"+name_tag+".jpg",.96)

func build_gallery(root,m):
	var s=Sculpt.new(54)
	var iron=Color("4a5050")
	var bronze=Color("916138")
	var stone=Color("626561")
	for side in [-1,1]:
		var x=side*(7+4*m)
		var depth=12*m
		var y=4.2
		s.stuff=Sculpt.Stuff.FLAGS
		s.box(Vector3(5,.56,depth*2),Vector3(x,y-.28,0),stone)
		for j in 16:
			var step=(j+1)*y/16
			s.box(Vector3(2.9,step,.52),Vector3(x-side*3.9,step*.5,depth-j*.5),stone)
		for j in 9:
			var z=-depth+j*depth*.25
			s.stuff=Sculpt.Stuff.STONE
			s.cyl(.61,.52,y,Vector3(x,0,z),stone,10)
			s.stuff=Sculpt.Stuff.IRON
			var p=Vector3(x-side*2.35,y,z)
			s.cyl(.09,.09,1.1,p,iron,8)
			if j<7:
				s.box(Vector3(.12,.13,depth*.25),p+Vector3(0,1,depth*.125),iron)
			if j%2==0:
				Props._lantern_body(s,p+Vector3.UP*1.5,Props.LANTERN,.95)
				Scenery.lamp(root,p+Vector3.UP*1.6,Color(1,.55,.26),2,7)
		# Monumental fixed hoist wheels, above head height and behind the walking line.
		var hub=Vector3(x+side*2,10,-depth*.64)
		var r=4.5
		s.stuff=Sculpt.Stuff.BRONZE
		for j in 40:
			var a=TAU*j/40
			var b=TAU*(j+1)/40
			var u=Vector3(cos(a),sin(a),0)
			var v=Vector3(cos(b),sin(b),0)
			s.tube([hub+u*r,hub+v*r],.34,.34,bronze,8)
			if j%4==0: s.tube([hub,hub+u*r],.2,.19,bronze,8)
			s.box(Vector3(.52,.6,.57),hub+u*(r+.36),iron,Vector3(0,0,rad_to_deg(a)))
		s.tube([hub+Vector3.BACK,hub+Vector3.FORWARD*6],.69,.7,iron,12)
		for dx in [-1,1]:
			s.tube([hub+Vector3(dx*1.5,-6,0),hub+Vector3(0,0,-1)],.4,.4,iron,8)
		Scenery.lamp(root,hub+Vector3(0,0,3),Color(1,.63,.35),5,12)
	s.commit(root)

~~~
