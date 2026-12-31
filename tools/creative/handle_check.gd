extends RefCounted
## Runs inside the isolated dressing suite, never on a live map.
static func press(w,key:Key,down:=true,reverse:=false,fine:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=down
	e.shift_pressed=reverse
	e.alt_pressed=fine
	w._input(e)

static func run(w,test)->void:
	w.cancel()
	var t=w.land_tools
	var edit=t.edit
	var cursor:Vector2=w.test_cursor
	w.layout.items=[["Oak barrel",Transform3D.IDENTITY],["Oak barrel",Transform3D(Basis.IDENTITY,Vector3(0,-.5,-1.))]]
	w.redraw()
	w.cam.position=Vector3(0,3,5)
	w.cam.look_at(Vector3(0,.5,0))
	test.check(w.hit_index()==0 and w.hit_index(1)==1 and w.hit_index(-1)==0,"Depth selection")
	w.pick()
	test.check(t.locked and w.ghost.visible and w.moving==0,"Select in place")
	press(w,KEY_F)
	for i in 60:edit.tick(w,1./60.,cursor)
	press(w,KEY_F,false)
	var h:float=w.ghost.position.y
	edit.tick(w,.25,cursor)
	test.check(h>1.5 and is_equal_approx(h,w.ghost.position.y),"Hold and release")
	press(w,KEY_V,true,false,true)
	press(w,KEY_V,false)
	test.check(is_equal_approx(w.ghost.position.y,h-.01),"Fine height")
	for k:Key in [KEY_RIGHT,KEY_UP,KEY_R]:
		press(w,k)
		press(w,k,false)
	test.check(w.ghost.position.x>0 and w.ghost.position.z<0 and is_equal_approx(w.spin,PI/12),"Three axes")
	press(w,KEY_R,true,true)
	press(w,KEY_R,false)
	test.check(is_zero_approx(w.spin),"Reverse turn")
	var mid:Vector2=w.cam.unproject_position(w.ghost.to_global(w.footprint(w.ghost).get_center()))
	t.press(mid+Vector2.RIGHT*121)
	t.tick(.016,mid+Vector2.DOWN*121)
	t.finish()
	test.check(absf(absf(w.spin)-PI/2)<.001,"Drag ring")
	var old:Vector3=w.ghost.position
	mid=w.cam.unproject_position(w.ghost.to_global(w.footprint(w.ghost).get_center()))
	t.press(mid)
	t.tick(.016,mid+Vector2(240,90))
	t.finish()
	test.check(not old.is_equal_approx(w.ghost.position) and is_equal_approx(old.y,w.ghost.position.y),"XZ pad")
	w.cancel()
	test.check(w.actors[0].visible and w.layout.items[0][1]==Transform3D.IDENTITY,"No commit on cancel")
	w.pick()
	press(w,KEY_F)
	press(w,KEY_F,false)
	press(w,KEY_ENTER)
	test.check(not w.ghost and is_equal_approx(w.layout.items[0][1].origin.y,.1),"Enter commits height")
	w.history(true)
	test.check(w.layout.items[0][1]==Transform3D.IDENTITY,"Single undo")
	w.history(false)
	test.check(is_equal_approx(w.layout.items[0][1].origin.y,.1),"Redo")
	w.pick()
	press(w,KEY_M)
	test.check(not t.locked,"Release to pointer")
	w.cancel()
	print("HANDLE CHECK errors ",test.failures)

static func photo(w)->void:
	w.cancel()
	w.layout.items=[
		["Wall / Stone",Transform3D(Basis.IDENTITY,Vector3(0,0,-1.9))],
		["Fishing net",Transform3D(Basis.IDENTITY,Vector3(1,1.92,-1.52))],
		["Oak barrel",Transform3D.IDENTITY],
		["Tackle chest",Transform3D(Basis(Vector3.UP,-.4),Vector3(1.32,0,.08))],
		["Flour bags",Transform3D(Basis.IDENTITY,Vector3(-1.1,0,-.1))]]
	w.redraw()
	w.cam.position=Vector3(2.1,2.3,4.5)
	w.cam.look_at(Vector3(0,.45,0))
	w.test_cursor=w.get_viewport().get_visible_rect().size*.5
	w.pick()
	if not w.land_tools.locked or w.asset!="Oak barrel":
		w.get_tree().quit(8)
		return
	for i in 4:await w.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var ok:Error=w.get_viewport().get_texture().get_image().save_png("/tmp/footage/Forge-Handles.png")
	w.get_tree().quit(0 if ok==OK else 9)
