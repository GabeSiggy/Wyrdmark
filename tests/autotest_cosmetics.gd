extends Node
## Checks character creation, the wardrobe and the nameplate, and saves screenshots
## (cosmetics spec KT6). Never touches your saved character. Run with:
##   godot --path . res://scenes/character_creation.tscn -- --autotest=cosmetics
## Screenshots go to user://screenshots/cosmetics_*.png (skipped when headless).

var shots_dir := "user://screenshots"
var errors: Array[String] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	run.call_deferred()


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/cosmetics_%s.png" % [shots_dir, name])
	print("screenshot ", name)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		errors.append(what)


func run() -> void:
	await wait(0.5)
	var cc := get_tree().current_scene
	expect(cc != null and cc.has_method(&"randomize_look"), "creation screen is open")
	if cc == null or not cc.has_method(&"randomize_look"):
		get_tree().quit(1)
		return
	# K2: a bad name greys out Begin.
	cc.set_char_name("Thor2")
	expect(cc._begin.disabled and cc._name_error.text != "", "K2 a name with digits greys out Begin")
	await shot("name_error")
	cc.set_char_name("Sigrun")
	expect(not cc._begin.disabled, "K2 a good name enables Begin")
	# K3: every choice rebuilds the preview.
	var before: ClassModel = cc.preview
	cc.set_class(&"barrow_knight")
	cc.set_choice("hair_style", 2)
	expect(cc.preview != before and cc.preview.player_class == &"barrow_knight", "K3 a choice rebuilds the preview")
	await wait(0.3)
	await shot("knight")
	cc.set_class(&"ogham_seer")
	cc.set_choice("markings", 1)
	cc.set_choice("beard", 0)
	cc.set_choice("hair_style", 3)
	await wait(0.3)
	await shot("seer")
	# K4: random keeps the name and class.
	cc.set_class(&"stormcaller")
	for i in 3:
		cc.randomize_look()
		await wait(0.3)
		await shot("random_%d" % i)
	expect(cc.look.char_name == "Sigrun" and cc.player_class == &"stormcaller", "K4 random keeps the name and class")
	await lineup(cc)
	# K5: Begin enters the world (autotests don't save).
	cc.set_class(&"barrow_knight")
	cc.set_choice("hair_style", 1)
	cc.set_choice("beard", 2)
	cc.begin()
	await wait(1.5)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	expect(p != null and Game.player_class == &"barrow_knight", "K5 Begin enters the world as the chosen class")
	if p == null:
		get_tree().quit(1)
		return
	Game.debug_god_mode = true
	await wardrobe(p)
	print("\ncosmetics autotest: %d problem(s)" % errors.size())
	get_tree().quit(1 if not errors.is_empty() else 0)


## Every outfit on every class, with an earned head and weapon on some, in one picture.
func lineup(cc: Node3D) -> void:
	cc.preview.visible = false
	var ui := cc.find_children("*", "CanvasLayer", false, false)
	for l in ui:
		l.visible = false
	var root := Node3D.new()
	cc.add_child(root)
	var outfits := ["class", "traveller", "wreckwalker", "rune_mantle", "king_hauberk"]
	var heads := ["class", "bare", "circlet", "jarl_helm", "unwritten_crown"]
	var row := 0
	for c: StringName in ClassData.IDS:
		var weapons := ["class", "wreck_cleaver", "tide_greatsword"] if c == &"barrow_knight" else ["class", "witchbone_staff", "unwritten_staff"]
		for i in outfits.size():
			var look := CharacterLook.new()
			look.hair_style = (i + row) % 6
			look.beard = i % 4
			look.markings = (i + 1) % 5
			look.skin = (i * 2 + row) % 8
			var m := look.model_look(c, Game.base_class_look(c), Cosmetics.options, Cosmetics.catalog)
			m["outfit"] = StringName(outfits[i])
			m["head"] = StringName(heads[i])
			m["weapon"] = StringName(weapons[i % 3])
			var model := ClassModel.new().build(c, m)
			root.add_child(model)
			if c==&"wreck_captain" and m["head"]==&"class":
				expect(model.skeleton.find_child("body_head",true,false)!=null,"Tricorn keeps the human face")
				expect(model.skeleton.find_child("beard_2",true,false)!=null,"Default tricorn includes the full beard")
				expect(look.beard==0,"Captain beard leaves saved appearance unchanged")
				expect(model._face!=null and model._face.iris.get_shader_parameter("human")==true,"Captain uses natural eyes")
			if c in [&"stormcaller",&"ogham_seer",&"wreck_captain"] and model.skeleton.find_child("body_head",true,false):
				var eyes := model._face
				expect(eyes!=null and eyes.iris.shader!=null,"Visible eyes have lids on "+String(c))
				if eyes:
					eyes.timer = .01
					eyes.advance(.08)
					expect(eyes.iris.get_shader_parameter("lid")==1.0,"Blink closes "+String(c))
					eyes.advance(.16)
					expect(eyes.iris.get_shader_parameter("lid")==0.0,"Blink opens "+String(c))
					if c==&"ogham_seer":
						expect(eyes.focus!=null,"Seer retains casting glow")
			var fabrics := {&"wreck_captain":"OfficerCoat",&"stormcaller":"RainCape",&"ogham_seer":"LeafSkirt"}
			if fabrics.has(c):
				var cloth := model.find_child(fabrics[c],true,false) as MeshInstance3D
				expect((cloth!=null)==(outfits[i]=="class"),"Only default outfits use "+fabrics[c])
				if cloth:
					expect(cloth.skin!=null and cloth.get_node(cloth.skeleton)==model.skeleton,"Cloth follows "+String(c))
					expect(cloth.mesh.get_aabb().size.y>.25,"Garment has height "+String(c))
					if c==&"wreck_captain":
						var limbs := model.find_child("OfficerLimbs",true,false) as MeshInstance3D
						expect(limbs!=null and limbs.mesh.get_surface_count()>0,"Captain retains animated limbs")
			var kits := {&"barrow_knight":"BarrowCuirass",&"wreck_captain":"SalvageBaldric",&"stormcaller":"StormMantle",&"ogham_seer":"BriarMantle"}
			if kits.has(c):
				var armor := model.find_child(kits[c],true,false) as MeshInstance3D
				expect((armor!=null)==(outfits[i]=="class"),"%s armor follows outfit %s"%[c,outfits[i]])
				if armor:
					expect(armor.get_parent() is BoneAttachment3D and armor.mesh.get_surface_count()>0,"%s armor mounted"%c)
			if c==&"barrow_knight":
				var helm := model.find_child("head_barrow_knight",true,false) as MeshInstance3D
				expect((helm!=null and helm.visible)==(heads[i]=="class"),"Original Knight helm follows head slot")
				for side in ["l","r"]:
					var plate := model.find_child("BarrowShoulder_"+side,true,false)
					expect((plate!=null)==(outfits[i]=="class"),"Knight shoulder follows outfit "+side)
					if plate:
						expect(plate.get_parent().bone_name=="pauldron_"+side,"Knight shoulder follows bone "+side)
			model.position = Vector3(-4.0 + i * 2.0 + row * 0.5, 0, -3.0 * row)
			model.rotation_degrees.y = 180.0
		row += 1
	var cam := get_viewport().get_camera_3d()
	var old := cam.global_transform
	cam.global_position = Vector3(0.5, 5.5, 8.0)
	cam.look_at(Vector3(0.5, 0.4, -3.0))
	cam.fov = 50.0
	await wait(0.4)
	await shot("lineup")
	cam.global_transform = old
	cam.fov = 40.0
	root.queue_free()
	cc.preview.visible = true
	for l in ui:
		l.visible = true


func wardrobe(p: Player) -> void:
	var hud := get_tree().current_scene.get_node_or_null(^"Hud")
	var panel: WardrobePanel = null
	for n in get_tree().root.find_children("*", "WardrobePanel", true, false):
		panel = n
	expect(panel != null, "the HUD has a Wardrobe panel")
	if panel == null:
		return
	var plate := p.find_children("*", "Nameplate", true, false)
	expect(plate.size() == 1 and (plate[0] as Label3D).text.begins_with("Sigrun"), "K19 the nameplate shows the name")
	# K17: locked looks can't be worn.
	expect(not panel.pick("head", &"head_crown"), "K17 a locked look can't be worn")
	var health := p.max_health
	var speed := Player.SPEED
	# Unlock everything through the real events: loot, feats, boss kills.
	Cosmetics.record_boss_kill(&"lanthorn")
	for b in SaltCourtRun.ORDER:
		Cosmetics.record_boss_kill(StringName(b))
	for f in SaltgraveFeats.FEATS:
		Cosmetics.record_feat(f)
	for it in Cosmetics.catalog.items:
		if it.source == CosmeticItem.Source.LOOT:
			Cosmetics.record_loot(it.source_id)
	Game.marked_clears = 100
	Cosmetics.refresh()
	Game.marked_clears = 0
	var all := true
	for it in Cosmetics.catalog.items:
		all = all and Cosmetics.is_unlocked(it.id)
	expect(all, "K14 every cosmetic can be earned through game events")
	panel.toggle()
	expect(panel.is_open(), "U opens the Wardrobe")
	var old_model := p.model
	expect(panel.pick("head", &"head_crown") and panel.pick("outfit", &"outfit_hauberk") and panel.pick("weapon", &"weapon_tideforged"), "K7 unlocked looks can be worn")
	panel.pick("dye_main", &"dye_drowned_teal")
	panel.pick("dye_trim", &"dye_barrow_gold")
	panel.pick("title", &"title_shipshape")
	await wait(0.2)
	expect(p.model != old_model and is_instance_valid(p.model), "K7 the model rebuilds at once")
	expect((plate[0] as Label3D).text.contains("Wreck-Breaker"), "K13 the title shows under the name")
	expect(p.max_health == health and Player.SPEED == speed, "K15 wearing cosmetics changes no stats")
	expect(not panel.pick("weapon", &"weapon_witchbone") and Game.class_look(&"barrow_knight")["weapon"] == &"tide_greatsword", "K9 a staff can't be worn by the Knight")
	panel.refresh()
	# Look at the player from the front with a camera of our own.
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var fwd := -p.global_transform.basis.z
	fwd.y = 0.0
	cam.global_position = p.global_position + fwd.normalized() * 4.0 + Vector3(1.6, 1.6, 0)
	cam.look_at(p.global_position + Vector3(0, 1.1, 0))
	cam.current = true
	await wait(0.4)
	await shot("wardrobe")
	panel.toggle()
	# K11: another class keeps its own wardrobe.
	expect(Cosmetics.look.get_slot(&"ogham_seer", "outfit") == &"outfit_class", "K11 other classes keep their own looks")
	panel.pick("head", &"head_bare")
	await wait(0.3)
	await shot("bare_head")
