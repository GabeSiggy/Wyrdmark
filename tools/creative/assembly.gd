extends RefCounted
## A temporary parent uses the existing transform handles. Only the child poses persist.
var indices:=[]
var copying:=false
var step:=.5
var seams:=CheckBox.new()
var guides:=CheckBox.new()
var joint:=Vector3.INF

func begin(w,copy:bool)->void:
	if w.forge.selected.is_empty() or w.ghost:return
	var ids:Array=w.forge.selected.duplicate()
	w.land_tools.change_tool(0)
	indices=ids
	copying=copy
	var box:AABB=w.actors[ids[0]].transform*w.footprint(w.actors[ids[0]])
	for i:int in ids:
		box=box.merge(w.actors[i].transform*w.footprint(w.actors[i]))
	var center:=box.get_center()
	w.ghost=MeshInstance3D.new()
	w.add_child(w.ghost)
	w.ghost.position=center
	w.ghost.set_meta("bounds",AABB(box.position-center,box.size))
	w.size_factor=1.
	w.spin=0.
	w.asset=("Copy" if copy else "Move")+" × "+str(ids.size())
	for i:int in ids:
		var obj:MeshInstance3D=w.spawn(w.layout.items[i][0],w.ghost)
		obj.transform=w.actors[i].transform
		obj.position-=center
		if not copy:w.actors[i].hide()
	w.land_tools.locked=true
	w.land_tools.hint.text="Group   •   Drag handles or hold R   •   Enter applies   •   Esc restores"
	w.land_tools.check_position()

func reset(w)->void:
	for i:int in indices:
		if i<w.actors.size():w.actors[i].show()
	indices.clear()
	joint=Vector3.INF

func issue(w)->String:
	for child in w.ghost.get_children():
		var why:String=w.layout.conflict(child.global_transform*w.footprint(child))
		if why!="":return why
	return ""

func apply(w)->void:
	w.refresh_zones()
	w.land_tools.check_position()
	if not w.allowed:return
	var rows:Array=w.layout.items.duplicate()
	for j in indices.size():
		var i:int=indices[j]
		var row:=[rows[i][0],w.ghost.get_child(j).global_transform]
		if copying:rows.append(row)
		else:rows[i]=row
	w.cancel()
	w.layout.change(rows)
	w.persist()

func sample(w,i:int)->void:
	if i<0:return
	var pose:Transform3D=w.layout.items[i][1]
	w.land_tools.change_tool(0)
	w.studio.stamp_mode.button_pressed=false
	w.choose(w.layout.items[i][0])
	w.size_factor=pose.basis.get_scale().x
	w.land_tools.tilt=pose.basis.get_euler()
	w.spin=w.land_tools.tilt.y

# Edge centres in kit coordinates. Steps descend towards local +Z.
func sockets(key:String)->Array:
	match key.get_slice(" / ",0):
		"Wall","Low wall":return [Vector3(-2,0,0),Vector3(2,0,0)]
		"Floor":return [Vector3(-2,.24,0),Vector3(2,.24,0),Vector3(0,.24,-2),Vector3(0,.24,2)]
		"Bridge":return [Vector3(0,.24,-2),Vector3(0,.24,2)]
		"Steps":return [Vector3(0,2,-2),Vector3(0,0,2)]
	return []

func join(w,pose:Transform3D)->Transform3D:
	joint=Vector3.INF
	var plugs:=sockets(w.asset)
	if plugs.is_empty():return pose
	var best:=.96*.96
	var offset:=Vector3.ZERO
	for i in w.layout.items.size():
		if i==w.moving:continue
		var target:Transform3D=w.layout.items[i][1]
		for pin:Vector3 in sockets(w.layout.items[i][0]):
			var p:=target*pin
			for plug:Vector3 in plugs:
				var delta:Vector3=p-pose*plug
				var score:=Vector2(delta.x,delta.z).length_squared()
				if score>=best or absf(delta.y)>2.6:continue
				if (pose.origin+delta-p).dot(target.origin-p)>.01:continue
				best=score
				offset=delta
				joint=p
	pose.origin+=offset
	return pose

func draw(t,w)->void:
	if not w.ghost or not w.ghost.visible:return
	var c:Vector3=w.ghost.position
	if w.snap and guides.button_pressed:
		c.y=(w.ghost.transform*w.footprint(w.ghost)).position.y+.025
		c=c.snapped(Vector3(step,0,step))
		for d:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			var side:=d.cross(Vector3.UP)
			for i in range(-6,7):
				var p:=c+side*i*step
				var a:=p-d*step*6
				var b:=p+d*step*6
				if w.cam.is_position_behind(a) or w.cam.is_position_behind(b):continue
				t.draw_line(w.cam.unproject_position(a),w.cam.unproject_position(b),Color(w.TEAL,.8 if i==0 else .32),2 if i==0 else 1)
	if joint.is_finite() and not w.cam.is_position_behind(joint):
		t.draw_circle(w.cam.unproject_position(joint),8,w.GOLD,false,3.)
