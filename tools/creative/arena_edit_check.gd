extends Node
var bad:=0
func check(ok:bool,why:String):
	print("PASS " if ok else "FAIL ",why)
	if not ok:bad+=1
func send(k:Key,down:=true):
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
func run(w)->void:
	if not "/checks/" in w.folder or w.forge.world!=1:
		get_tree().quit(12)
		return
	await get_tree().create_timer(.7).timeout
	var initial:String=w.revision()
	var count:int=w.actors.size()
	print("Starter rows ",count)
	w.test_cursor=w.get_viewport().get_visible_rect().size*.5
	var c:=Vector3(23,w.ground.height(23.,-5.)+6.,-5)
	var pose:=Transform3D(Basis.IDENTITY,c)
	var rows:Array=w.layout.items.duplicate()
	rows.append(["Oak barrel",pose])
	w.layout.change(rows)
	w.persist()
	w.cam.position=c+Vector3(0,2,4)
	w.cam.look_at(c+Vector3.UP*.5)
	var saved:String=w.revision()
	# Several canopy bounds cross this ray. The barrel is in front of the wood.
	check(w.hit_index()==count and w.hit_count>1,"Glassmere pick")
	w.pick()
	var t=w.land_tools
	check(t.locked and w.asset=="Oak barrel","Default handles")
	send(KEY_F)
	await get_tree().create_timer(.85).timeout
	send(KEY_F,false)
	await get_tree().create_timer(.1).timeout
	if w.ghost==null:
		get_tree().quit(2)
		return
	var h:float=w.ghost.position.y
	check(h>c.y+1.,"Real held F")
	send(KEY_R)
	await get_tree().create_timer(.73).timeout
	send(KEY_R,false)
	await get_tree().create_timer(.1).timeout
	check(w.spin>.65 and is_equal_approx(w.ghost.position.y,h),"Spin and release")
	check(saved==w.revision(),"Preview does not write")
	send(KEY_ENTER)
	await get_tree().create_timer(.2).timeout
	send(KEY_ENTER,false)
	check(w.ghost==null and w.revision()!=saved,"Commit changed draft")
	var loaded=w.Layout.new()
	loaded.field=true
	check(loaded.load_items(w.autosave,w.library) and loaded.items.size()==count+1 and absf(loaded.items[-1][1].origin.y-h)<.001 and absf(loaded.items[-1][1].basis.get_euler().y)>.65,"Height reload")
	w.history(true)
	check(w.revision()==saved,"One undo restores all transforms")
	w.history(true)
	check(w.revision()==initial,"Second undo restores starter bytes")
	w.choose("Oak barrel")
	w.filter.grab_focus()
	send(KEY_F)
	await get_tree().create_timer(.38).timeout
	send(KEY_F,false)
	check(w.lift==0.,"Search captures keys")
	w.filter.release_focus()
	w.cancel()
	w.forge.walk()
	await get_tree().create_timer(.1).timeout
	check(w.forge.walking and not t.locked,"Walk hides handles")
	w.forge.walk()
	check(w.revision()==initial,"Return to build preserves draft")
	print("END GLASSMERE ",bad)
	get_tree().quit(bad)
