extends "res://tests/autotest_action.gd"

var filming := false
var frame := 0


func _process(_delta: float) -> void:
	if not filming:
		return
	var index := frame
	frame += 1
	if index % 2 == 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://.godot/staff-film/%04d.jpg" % (index / 2),0.96)


func run() -> void:
	await wait(1)
	p = Net.local_player()
	p.global_position = Vector3(-22,0.05,0)
	p.camera_yaw = 0
	p.camera_pitch = -0.055
	var wight: Enemy
	if "--relic-wight" in OS.get_cmdline_user_args():
		# Hold the actor stationary but let its real rig play the attack.
		wight = Enemy.from_data(preload("res://data/enemies/barrow_wight.tres"))
		wight.position = Vector3(-22,0,-4)
		get_tree().current_scene.add_child(wight)
		wight.set_process(false)
		wight.set_physics_process(false)
		wight.face_toward(p.global_position)
		p.camera_pitch = -0.12
	if "--relic-close" in OS.get_cmdline_user_args():
		p.global_position = Vector3(-24,0.05,-7)
		p.camera_yaw = atan2(-2.0,3.0)
		p.camera_pitch = -0.14
	await wait(0.5)
	filming = "--blade-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if filming:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/staff-film"))
		get_tree().current_scene.hud._help.hide()
	if "--spellbook" in OS.get_cmdline_user_args():
		if p.class_id!=&"stormcaller":
			await _class_reel()
			return
		await _spellbook()
		return
	await wait(0.55)
	var rest := p.eye_weapon.grip.position
	var grip := p.eye_weapon.grip
	var crown := Vector3.UP*0.72
	var before := p.camera.unproject_position(grip.to_global(crown))
	if p.class_id in [&"ogham_seer",&"grief_binder"]:
		var dummy := p.targeting.aimed_enemy()
		if dummy==null or dummy.model==null:
			check(false,"relic practice target in sight")
			get_tree().quit(1)
			return
		var planted := dummy.global_position
		var upright := dummy.model.basis
		if wight:
			check(dummy==wight,"aimed at the wight")
			wight.model.melee_swing()
		hold(true)
		await wait(0.08)
		if wight:
			var rig := wight.model as RiggedTrashModel
			check(rig.current_pose==&"swing" and rig.player.current_animation_position>0.04,"wight attack advances through impact")
		var lean := dummy.model.global_basis.y.normalized()
		check(lean.dot(p.global_position.direction_to(planted).slide(Vector3.UP))>0.025,"target leans away from caster")
		check(dummy.model.is_processing() and dummy.global_position==planted,"reaction keeps actor planted and processing")
		await wait(0.06)
		check(grip.position.y>rest.y+0.12,"relic rises during ranged attack")
		check(before.distance_to(p.camera.unproject_position(grip.to_global(crown)))>get_viewport().get_visible_rect().size.y*0.08,"relic crown moves with hand")
		await wait(1.48)
		hold(false)
		check(p.basic.beats==3,"three ranged attacks")
		if filming:
			check(p.eye_weapon.arcs.visible,"third hit leaves a short visual trail")
		await wait(0.85)
		check(dummy.model.basis.is_equal_approx(upright),"successive hits settle without drift")
		if filming:
			check(not p.eye_weapon.arcs.visible and p.eye_weapon.arcs.lines.get_surface_count()==0,"relic trail cleanup")
		check(grip.position.is_equal_approx(rest),"relic settles after release")
		filming = false
		# A second hit can arrive while the first is still on its way out.
		dummy.model.lean_from_hit(Vector3.RIGHT,true,0.06)
		await wait(0.05)
		check(dummy.model.global_basis.y.x>0.025,"rightward reaction")
		dummy.model.lean_from_hit(Vector3.LEFT,false,0.06)
		await wait(0.09)
		check(dummy.model.global_basis.y.x< -0.025,"overlapping reaction changes direction")
		await wait(0.35)
		check(dummy.model.basis.is_equal_approx(upright) and dummy.global_position==planted,"interrupted lean restores pose")
		print("Relic failures ",failed)
		get_tree().quit(1 if failed else 0)
		return
	var motion := p.eye_weapon.storm
	if p.eye_weapon.Relics.selection()>=0:
		var id := p.eye_weapon.Relics.selection()
		var equipped := p.eye_weapon.arm.socket.get_child(0) as MeshInstance3D
		check(equipped.mesh.resource_name==p.eye_weapon.Relics.NAMES[id],"equipped "+equipped.mesh.resource_name)
	check(not motion.focus.is_empty() and motion.focus[0] != motion.sources[0],"independent first-person staff glow")
	var slot := p.combat.slot_of(&"lightning_bolt")
	check(p.combat.try_use(slot),"start charge")
	await wait(1.1)
	check(motion.lift > 0.3 and p.eye_weapon.free_arm.position.y > -0.17,"lift casting hand")
	var travel := before.distance_to(p.camera.unproject_position(grip.to_global(crown)))/get_viewport().get_visible_rect().size.y
	print("Crown travel in screen heights ",travel)
	check(travel < 0.01 and p.eye_weapon.free_arm.visible,"crown steady while left hand gathers")
	p.combat.interrupt_own_cast("practice")
	await wait(0.35)
	check(motion.elapsed == 1 and p.eye_weapon.grip.position.is_equal_approx(rest),"cancel without throw")
	check(_ready_hand(),"free hand rests on cancel")
	if filming:
		check(not p.eye_weapon.arcs.visible and p.eye_weapon.arcs.flash.light_energy==0,"no impact after interruption")
	await wait(0.8)
	check(p.combat.try_use(slot),"cast again")
	await wait(p.combat.cast_total - 0.2)
	var screen := get_viewport().get_visible_rect().size
	var drawn := p.camera.unproject_position(grip.to_global(crown))
	check(drawn.distance_to(before)<screen.y*0.01,"crown stays at shoulder before release")
	await wait(0.32)
	check(motion.elapsed < 0.3 and grip.position.is_equal_approx(rest) and p.eye_weapon.free_arm.position.z < -0.7,"only left hand extends on release")
	var projected := p.camera.unproject_position(grip.to_global(crown))
	check(projected.x > screen.x*0.56 and projected.distance_to(before)<screen.y*0.01,"crown stays clear of aim at carry position on release")
	if filming:
		check(p.eye_weapon.arcs.strong_hit and p.eye_weapon.arcs.flash.light_energy>0,"charged hit lights contact")
		_check_palm("Lightning Bolt")
	await wait(1.1)
	check(p.eye_weapon.grip.position.is_equal_approx(rest),"return to rest")
	var initial_side := motion.side
	hold(true)
	await wait(0.12)
	if filming:
		_check_crown("Spark")
	check(motion.thrust>0.65 and grip.position.z<rest.z-0.10,"Spark drives forward during the arc")
	var spark := p.camera.unproject_position(grip.to_global(crown))
	print("Spark lateral travel in screen widths ",absf(spark.x-before.x)/screen.x)
	check(absf(grip.position.x-rest.x)<0.06 and absf(spark.x-before.x)<screen.x*0.15,"Spark stays near the shoulder line")
	await wait(0.11)
	check(motion.side == -initial_side and _ready_hand(),"free hand rests during opening Spark")
	await wait(0.62)
	check(motion.side == initial_side,"opposite Spark sweep")
	# Sample the third hit about 0.26 s after its scheduled release.
	await wait(0.65)
	if filming:
		var arcs := p.eye_weapon.arcs
		check(arcs.visible and arcs.strong_hit and arcs.remaining==0 and arcs.flash.light_energy==0,"finisher residue outlasts bolt and light")
	await wait(0.15)
	hold(false)
	check(motion.finisher,"third Spark has a heavier release")
	await wait(0.8)
	if filming:
		check(not p.eye_weapon.arcs.visible and p.eye_weapon.arcs.lines.get_surface_count()==0,"residue clears before Drench")
	check(p.combat.try_use(p.combat.slot_of(&"drench")),"cast Drench")
	await wait(0.22)
	check(p.eye_weapon.free_arm.visible and grip.position.is_equal_approx(rest),"independent Drench hand")
	await wait(1.0)
	var verify_overlap := filming
	filming = false
	if verify_overlap:
		_check_overlap()
	print("Storm cast failures ",failed)
	get_tree().quit(1 if failed else 0)


func _ready_hand() -> bool:
	var left := p.eye_weapon.free_arm
	var at := p.camera.unproject_position(left.global_position)
	return left.visible and get_viewport().get_visible_rect().has_point(at) and absf(left.position.z+0.54)<0.01


func _check_crown(label: String) -> void:
	var offset := p.eye_weapon.grip.to_local(p.eye_weapon.arcs.last_origin)
	check(offset.distance_to(Vector3.UP*0.72)<0.025,label+" originates at crown")


func _check_palm(label: String) -> void:
	var left := p.eye_weapon.free_arm
	var point := p.eye_weapon.arcs.last_origin
	var offset := left.to_local(point)
	check(left.visible and offset.length()<0.16 and p.camera.to_local(point).x<0,label+" originates at left hand")


func _class_reel() -> void:
	var ids := ["pebble_shot","seed_pebble","rootbind","blackthorn_staff","grind","dust_scatter","rowan_ward","raise_ogham_stone","thorn_sling","gravel_storm"]
	if p.class_id==&"barrow_knight":
		ids = ["barrow_cleave","marrow_rend","hollow_bash","bone_wall","barrow_chains","cairn_slam"]
	elif p.class_id==&"wreck_captain":
		ids = ["powder_run","chain_shot","dead_reckoning","press_gang","all_hands","black_broadside","batten_down","weigh_anchor","hold_fast","salt_ration"]
	var c := p.combat
	var eye := p.eye_weapon
	var overlay := CanvasLayer.new()
	overlay.layer = 110
	add_child(overlay)
	var label := Label.new()
	overlay.add_child(label)
	label.position = Vector2(38,85)
	label.add_theme_font_size_override("font_size",28)
	label.add_theme_constant_override("outline_size",8)
	var events := []
	c.ability_used.connect(func(a: AbilityData): events.append(a.id))
	var original := c.abilities[0]
	for id in ids:
		var a := c.ability(id)
		label.text = a.display_name
		p.global_position = Vector3(-22,0.05,-6.2 if a.range_style=="melee" else 0.0)
		p.camera_pitch = -0.13 if p.global_position.z<0 or a.targeting==AbilityData.Targeting.GROUND else -0.055
		c.abilities[0] = a
		c.cooldowns.reset_all()
		c._set_resource(c.resource_max())
		if c is OghamSeerCombat:
			c.pebbles = c.pebble_cap()
			c.dust = 1
		if c is WreckCaptainCombat and id=="hold_fast" and c.crew==0:
			# Seed the guard's resource independently of the preceding broadside.
			c._change_crew(1)
		await wait(0.31)
		var count := events.size()
		check(c.try_use(0),"start "+id)
		if c.casting!=null:
			await wait(c.cast_total)
		await wait(0.12)
		check(events.size()==count+1 and events.back()==a.id,"release "+id)
		if eye.flourish and eye.cast_light.visible:
			check(eye.flourish.spell==a.id and eye.flourish.visible,"active release accent "+id)
			check(eye.flourish.global_position.distance_to(eye.cast_light.global_position)<.002,"accent tracks light "+id)
		if id in ["powder_run","chain_shot","dead_reckoning"]:
			var muzzle := eye.free_arm.to_global(Vector3(0,0.127,-0.319))
			check(eye.cast_light and eye.cast_light.global_position.distance_to(muzzle)<.001,"muzzle light "+id)
			check(eye.kick>0 and eye.tracer.visible and eye.tracer.last_origin.distance_to(muzzle)<0.01,"pistol "+id)
			check(p.model.weapon.since_swing>0.54 and not eye.gesture.released,"no rapier swing "+id)
		if id in ["seed_pebble","pebble_shot","thorn_sling","rootbind","blackthorn_staff","gravel_storm"]:
			var point := eye.tracer.last_origin
			var right: bool = id in ["rootbind","blackthorn_staff","gravel_storm"]
			var expected := eye.grip.to_global(Vector3.UP*0.69) if right else eye.tracer.palm_point(eye.free_arm)
			check(eye.tracer.visible and point.distance_to(expected)<0.01,"source "+id)
			check(eye.cast_light and eye.cast_light.global_position.distance_to(expected)<.001,"cast light "+id)
		if p.class_id==&"wreck_captain" and a.id in eye.gesture.ORDERS:
			await wait(.24)
			check(eye.cast_light and eye.cast_light.visible and eye.cast_light.get_parent()==eye.grip,"rally light "+id)
			check(eye.grip.position.y>0 and eye.grip.basis.y.y>.93,"raised rapier "+id)
			await wait(.77)
			check(not eye.cast_light.visible,"rally light cleared "+id)
			check(not eye.flourish.visible and not eye.flourish.is_processing(),"accent stopped "+id)
			check(eye.grip.position.y<0 and not eye.gesture.released,"recovered rapier "+id)
		elif p.class_id==&"barrow_knight" and eye.knight.CUTS.has(a.id):
			await wait(0.19)
			check(eye.grip.basis.y.z< -0.45 and eye.grip.transform.is_finite(),"cut "+id)
			await wait(0.82)
		else:
			await wait(1.01)
	c.abilities[0] = original
	filming = false
	print("CLASS frames ",frame," releases ",events.size()," failures ",failed)
	await wait(2.5)
	get_tree().quit(1 if failed else 0)


func _spellbook() -> void:
	var c := p.combat
	var motion := p.eye_weapon.storm
	var ids := ["drench","brine_lance","tidal_surge","static_arc","lightning_bolt","thunder_fist","hammerfall","breaker","rain_ward","tide_barrier","fog_bank","storm_mantle","undertow","waterspout","skyspear","thunderclap","call_the_thunderhead","riptide","squall_step","ball_lightning","hanging_storm","downpour","maelstrom","thunderbird_form"]
	var label := Label.new()
	var overlay := CanvasLayer.new()
	overlay.layer = 110
	add_child(overlay)
	overlay.add_child(label)
	label.position = Vector2(38,85)
	label.add_theme_font_size_override("font_size",28)
	label.add_theme_constant_override("outline_size",8)
	var events := []
	c.ability_used.connect(func(a: AbilityData): events.append(a.id))
	var original := c.abilities[0]
	var dummy := p.targeting.aimed_enemy()
	if dummy==null:
		check(false,"spellbook target")
		get_tree().quit(1)
		return
	for id in ids:
		var a := c.ability(id)
		check(a!=null and (id=="lightning_bolt" or motion.RELEASES.has(StringName(id))),"profile "+id)
		if a==null:
			continue
		label.text = a.display_name
		p.global_position = Vector3(-22,0.05,-6.2 if id in ["hammerfall","breaker","thunder_fist"] else 0.0)
		p.camera_yaw = 0.0
		p.rotation.y = 0.0
		p.camera_pitch = -0.13 if id=="downpour" or p.global_position.z<0 else -0.055
		dummy.global_position = dummy.spawn_position
		p.auras.clear()
		c.abilities[0] = a
		c.cooldowns.reset_all()
		c._set_resource(c.resource_max())
		c.slate.clear()
		if a.is_spender():
			for i in 3:
				c.slate.carve(&"spark")
		await wait(0.25)
		var count := events.size()
		check(c.try_use(0),"start "+id)
		if c.casting!=null:
			await wait(c.cast_total)
		await wait(0.12)
		if filming and id in ["drench","brine_lance","static_arc","lightning_bolt","thunder_fist","thunderclap","skyspear"]:
			if id in ["skyspear","brine_lance"]:
				_check_crown(id)
			else:
				_check_palm(id)
		await wait(0.06)
		check(events.size()==count+1 and events.back()==a.id,"release "+id)
		if id!="lightning_bolt":
			check(motion.spell==a.id and p.eye_weapon.free_arm.visible,"hand "+id)
			if filming:
				check(p.eye_weapon.arcs.visible and p.eye_weapon.arcs.lines.get_surface_count()==1,"effect "+id)
		await wait(0.89)
		check(_ready_hand(),"settled "+id)
	c.abilities[0] = original
	filming = false
	print("BOOK frames ",frame," releases ",events.size()," failures ",failed)
	get_tree().quit(1 if failed else 0)


func _check_overlap() -> void:
	# Isolate five local renderers from combat. Remove one during the flash.
	var eye := p.camera.global_position
	var hit := eye-p.camera.global_basis.z*9.0
	var effects := []
	for i in 5:
		var fx := preload("res://scripts/player/hand_arcs.gd").new()
		p.eye_weapon.add_child(fx)
		fx.strike(hit,true)
		effects.append(fx)
	for tick in 24:
		if tick==4:
			effects[1].clear_strike()
			effects.reverse()
		for fx in effects:
			fx.draw(p.eye_weapon.free_arm,p.eye_weapon.grip,eye,0.0,1.0/60.0)
		if tick==5:
			check(not effects[3].visible and effects[3].flash.light_energy==0 and effects[0].flash.light_energy>0,"independent overlapping lights")
		if tick==14:
			check(effects[0].visible and effects[0].target==hit and effects[0].flash.light_energy==0,"overlap preserves residue without light")
	var clean := true
	for fx in effects:
		if fx.visible or fx.lines.get_surface_count()!=0 or fx.flash.light_energy!=0:
			clean = false
		fx.queue_free()
	check(clean,"all five effects clear")
