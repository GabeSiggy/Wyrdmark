extends Node
## FD1–FD3. Runs inside the real Forge, in the temporary verification folder.
const Props = preload("dressings.gd")
const Ossuary = preload("ossuary.gd")
const Eaves = preload("eaves.gd")
const Courses = preload("courses.gd")
const Plan = preload("layout.gd")
var failures:=0

func check(ok:bool,reason:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",reason)

func run(w) -> void:
	if not "/checks/" in w.folder:
		get_tree().quit(2)
		return
	if "--handle-photo" in OS.get_cmdline_user_args():
		await preload("handle_check.gd").photo(w)
		return
	check(w.forge.world==4 and w.actors.size()==99 and w.folder.ends_with("/dressings/"),"Independent gallery")
	var gallery:=[]
	for i in w.actors.size():
		var actor:MeshInstance3D=w.actors[i]
		gallery.append(w.layout.items[i][0])
		check(w.layout.conflict(actor.transform*w.footprint(actor)).is_empty(),"Gallery bounds")
	check(FileAccess.file_exists(w.folder+"copy_Starter.cfg"),"Starter copy")
	var rows:=[["Crate",Transform3D.IDENTITY]]
	var max_faces:=0
	var max_surfaces:=0
	for key:String in Props.GROUND+Props.WALL+Ossuary.GROUND+Ossuary.WALL+Eaves.KEYS+Courses.ROAD+Courses.WALL:
		var group:="Ground clutter" if key in Props.GROUND or key in Ossuary.GROUND or key in Courses.ROAD else "Wall hangings"
		check(gallery.count(key)==(0 if key in Eaves.KEYS+Courses.WALL+Courses.ROAD else 1),"Gallery "+key)
		check(w.groups.get(key)==group,"Missing "+key)
		for i in w.category.item_count:
			if w.category.get_item_text(i)==group:w.category.select(i)
		w.populate(key.to_lower())
		var found:=false
		for i in w.catalog.item_count:
			if w.catalog.get_item_text(i)==key:found=true
		check(found,"Search "+key)
		var obj:MeshInstance3D=w.make(key)
		var copy:MeshInstance3D=w.make(key)
		var bounds:AABB=w.footprint(obj)
		var faces:=obj.mesh.get_faces().size()/3
		var surfaces:=obj.mesh.get_surface_count()
		max_faces=maxi(faces,max_faces)
		max_surfaces=maxi(surfaces,max_surfaces)
		check(bounds.is_finite() and bounds.has_volume() and faces>0 and faces<=3000 and surfaces<=5,"Geometry "+key)
		check(obj.mesh==copy.mesh and obj.get_child_count()==0,"Prototype "+key)
		rows.append([key,Transform3D(Basis(Vector3.UP,.35),Vector3(rows.size(),1,0))])
		copy.free()
		obj.free()
	print("FD1 ",rows.size()-1," recipes. Peaks ",max_faces," triangles and ",max_surfaces," surfaces")
	var saved:=Plan.new()
	saved.items=rows
	var loaded:=Plan.new()
	check(saved.write(w.folder+"dressings.cfg") and loaded.load_items(w.folder+"dressings.cfg",w.library),"Save and load")
	check(loaded.items.size()==rows.size(),"Mixed draft size")
	for i in loaded.items.size():
		check(loaded.items[i][0]==rows[i][0] and loaded.items[i][1].is_equal_approx(rows[i][1]),"Transform "+str(i))
	w.test_cursor=w.get_viewport().get_visible_rect().size*.5
	w.category.select(0)
	w.populate("")
	w.snap=true
	var wall:=Transform3D(Basis(Vector3.UP,.47).scaled(Vector3.ONE*1.3),Vector3(0,0,-4))
	w.layout.items=[["Wall / Stone",wall]]
	w.redraw()
	for hanging:String in ["Book shelf","Fishmonger sign","Copper pan rack","Hooded coat","Ferry sign"]+Ossuary.WALL+Eaves.KEYS+Courses.WALL:
		for side:float in [-1,1]:
			w.cam.position=wall*Vector3(0,1.5,side*4)
			w.cam.look_at(wall*Vector3(0,1.5,0))
			w.choose(hanging)
			w.aim()
			check(w.allowed and w.ghost.visible,"Place on face "+str(side))
			var back:Vector3=w.footprint(w.ghost).get_center()
			back.z=w.footprint(w.ghost).position.z
			check((w.ghost.transform*back).distance_to(wall*Vector3(0,1.5,.29*side))<.002,"Flush and centered")
			check(w.ghost.basis.z.dot(wall.basis.z.normalized()*side)>.999,"Outward facing")
			w.commit_edit()
			w.cancel()
			check(w.actors.size()==2 and w.hit_index()==1,"Pick hanging before wall "+hanging+" "+str(side))
			w.history(true)
			check(w.actors.size()==1,"Undo")
			w.history(false)
			check(w.actors.size()==2,"Redo")
			w.history(true)
	w.layout.items=[["Low wall / Timber",wall]]
	w.redraw()
	w.cam.position=wall*Vector3(0,.5,4)
	w.cam.look_at(wall*Vector3(0,.5,0))
	w.choose("Torn tapestry")
	w.aim()
	check(not w.allowed,"Oversize hanging")
	w.size_factor=.55
	w.aim()
	check(w.allowed,"Scaled hanging")
	w.layout.zones["Test"]=Rect2(-4,-8,8,8)
	w.aim()
	check(not w.allowed,"Protected area")
	w.layout.zones.erase("Test")
	w.cancel()
	w.cam.position=Vector3(0,4,5)
	w.cam.look_at(Vector3.ZERO)
	w.choose("Oak barrel")
	w.aim()
	check(w.allowed and w.ghost.visible,"Ground barrel")
	preload("handle_check.gd").run(w,self)
	print("FD2 FD3 errors ",failures)
	get_tree().quit(1 if failures else 0)
