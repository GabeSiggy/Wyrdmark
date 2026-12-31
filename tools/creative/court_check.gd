extends Node
## Staged Forge build through ordinary placement and history, on a throwaway profile.
var w
var frame:=0
var bad:=0
var film:="--court-film" in OS.get_cmdline_user_args()

func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAIL ",label)
		bad+=1

func shot(note:String)->void:
	await get_tree().process_frame
	await get_tree().process_frame
	print("CUT ",frame," ",note)
	if film:
		RenderingServer.force_draw(false,.125)
		var image:=get_viewport().get_texture().get_image()
		check(image!=null and image.save_jpg("/tmp/footage/court-%03d.jpg"%frame,.94)==OK,"capture")
	frame+=1

func place(key:String,x:float,z:float,y:=0.,turn:=0.)->void:
	var count:int=w.actors.size()
	w.choose(key)
	w.test_cursor=w.cam.unproject_position(Vector3(x,0,z))
	w.lift=y
	w.spin=turn
	w.aim()
	await shot("Place  /  "+key)
	w.commit_edit()
	check(w.actors.size()==count+1,key+" at "+str(w.test_cursor))
	w.cancel()

func run(host)->void:
	w=host
	if not "/checks/" in w.folder or w.forge.world!=1:
		get_tree().quit(12)
		return
	w.layout.change([],{})
	w.persist()
	w.cam.position=Vector3(0,17,17)
	w.cam.look_at(Vector3(0,0,1))
	var a=w.assembly
	var t=w.land_tools
	a.seams.button_pressed=true
	a.guides.button_pressed=true
	w.category.select(w.category.item_count-2)
	w.populate("")
	await shot("A blank Glassmere draft")
	for z in [-4,0,4]:
		for x in [0,-4,4]:
			await place("Floor / Stone",x+.5 if x!=0 else x,z,1.76 if z==-4 and x==0 else 0.)
	if w.actors.size()!=9:
		get_tree().quit(3)
		return
	for i in 9:
		check(absf(w.actors[i].position.y-1.76)<.01 and absf(w.actors[i].position.x-[0,-4,4][i%3])<.01,"floor socket "+str(i))
	await place("Steps / Stone",0,8)
	check(absf(w.actors[9].position.y)<.01,"upper stair joint")
	a.seams.button_pressed=false
	for x in [-4,0,4]:await place("Low wall / Bronze",x,-5.5,2.)
	await place("Thorn arch",0,-5.,2.)
	await place("Column / Stone",-5,4,2.)
	await place("Brazier",-4,3,2.)
	if w.actors.size()!=16:
		get_tree().quit(4)
		return
	w.forge.mark(14)
	w.forge.mark(15)
	a.begin(w,true)
	var center:Vector3=w.ghost.position
	for j in range(13):
		w.spin=j*PI/12.
		w.ghost.basis=t.basis()
		w.ghost.position=center+Vector3.RIGHT*9.*j/12.
		await shot("Copy and turn two pieces together")
	t.apply()
	check(w.actors.size()==18,"pair copy")
	check(w.actors[14].visible and w.actors[15].visible,"copy retains sources")
	if w.actors.size()!=18:
		get_tree().quit(5)
		return
	w.forge.mark(16)
	w.forge.mark(17)
	a.begin(w,false)
	w.ghost.position.x+=60.
	t.apply()
	check(t.locked and not w.allowed,"reject entire invalid group")
	w.cancel()
	check(w.actors[16].visible,"restore hidden original")
	w.forge.mark(16)
	w.forge.mark(17)
	a.begin(w,false)
	var before_move:Vector3=w.ghost.position
	a.step=.25
	var tap:=InputEventKey.new()
	tap.keycode=KEY_DOWN
	tap.pressed=true
	w._input(tap)
	for j in 36:t.edit.tick(w,1./60.,Vector2.ZERO)
	tap.pressed=false
	w._input(tap)
	var delta:float=w.ghost.position.z-before_move.z
	check(delta>.25 and is_equal_approx(delta,snappedf(delta,.25)),"held arrow keeps quarter grid")
	a.step=.5
	t.apply()
	w.history(true)
	check(w.actors.size()==18 and w.actors[16].position.distance_to(w.actors[17].position)>1.4,"group undo")
	a.sample(w,16)
	check(w.asset=="Column / Stone" and absf(w.spin)>3.,"sample turned column")
	w.test_cursor=w.cam.unproject_position(Vector3(5,0,-4))
	w.lift=2
	await shot("Sample the turned column")
	w.commit_edit()
	w.cancel()
	await place("Column / Stone",-5,-4,2.)
	a.guides.button_pressed=false
	w.cam.position=Vector3(0,17,20)
	w.cam.look_at(Vector3(0,0,1))
	t.change_tool(8)
	t.seed_rng.seed=61422
	t.radius.value=2.5
	t.strength.value=9
	for key in ["Hedge","Gorse","Wild daisies"]:t.mix.sliders[key].value=24
	var count:int=w.actors.size()
	for side in [-1,1]:
		for z in [-4,-1,2,5,8]:
			t.brush=Vector3(side*7.8,0,z)
			t.press(Vector2.ZERO)
			t.finish()
			await shot("Brush tall grass, hedges and flowers")
	check(w.actors.size()>count,"mixed paint")
	for bar in t.mix.sliders.values():bar.value=0
	var key:String=w.layout.items[-1][0]
	t.mix.sliders[key].value=75
	t.mix.erase.button_pressed=true
	var untouched:=0
	for row in w.layout.items:
		if row[0]!=key:untouched+=1
	var before:int=w.actors.size()
	t.brush=w.actors[-1].position
	t.press(Vector2.ZERO)
	t.finish()
	check(w.actors.size()<before,"species erase")
	for row in w.layout.items:
		if row[0]!=key:untouched-=1
	check(untouched==0,"protect other types")
	w.history(true)
	check(w.actors.size()==before,"undo erase")
	t.change_tool(0)
	for i in w.category.item_count:
		if w.category.get_item_text(i)=="Arena":w.category.select(i)
	w.populate("")
	await place("Boss spawn",0,-3,2.)
	await place("Wave one",-3,0,2.)
	await place("Wave two",3,0,2.)
	for side in [-1,1]:
		for z in [-4,0,4]:await place("Arena edge",5.5*side,z,2.,PI/2)
	var doc:=preload("layout.gd").new()
	check(doc.load_items(w.autosave,w.library) and doc.items.size()==w.actors.size(),"reload arena")
	var saved:String=w.revision()
	w.ui.hide()
	for j in 12:
		w.cam.position=Vector3(6.-j*.5,8.-.31*j,16.-.4*j)
		w.cam.look_at(Vector3(0,3,0))
		await shot("Inspect the approach")
	w.ui.show()
	w.cam.position=Vector3(0,4,4)
	w.cam.look_at(Vector3(0,3,-3))
	var e:=InputEventKey.new()
	e.keycode=KEY_F7
	e.pressed=true
	w._input(e)
	var p=w.practice
	if not p:
		get_tree().quit(8)
		return
	check(p.pending.size()==2 and p.flags.size()==3,"boss and staged waves")
	await get_tree().create_timer(.35).timeout
	await shot("F7  /  Drowned Brute rehearsal")
	p.release_wave(3.)
	check(p.pending.size()==1,"first wave")
	p.release_wave(7.)
	check(p.pending.is_empty() and get_tree().get_nodes_in_group("enemies").size()==3,"second wave")
	await shot("Both waves  /  timer advanced")
	e.keycode=KEY_F9
	w._input(e)
	check(w.practice==null and w.revision()==saved and w.cam.current,"exit without writes")
	print("COURT END ",frame," failures ",bad)
	get_tree().quit(0 if bad==0 else 1)
