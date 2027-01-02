extends "res://tests/autotest_action.gd"

const CASES := {
	&"wreck_captain": [&"senan", &"weapon_locksplitter", 15],
	&"ogham_seer": [&"oran", &"weapon_orans_scales", 18],
	&"barrow_knight": [&"nine", &"weapon_nine_knells", 2],
	&"stormcaller": [&"dahan", &"weapon_gale_eye", 4],
}

func run() -> void:
	await wait(1)
	p = Net.local_player()
	var row: Array = CASES[p.class_id]
	for item in Cosmetics.catalog.looks_for(&"weapon",p.class_id):
		var index: int = p.eye_weapon.Relics.LOOKS.get(item.model_key,-1)
		if index<0 or item.source!=CosmeticItem.Source.STARTER:
			continue
		check(Cosmetics.is_unlocked(item.id), "available in Wardrobe "+item.display_name)
		Cosmetics.equip("weapon",item.id)
		await wait(.18)
		check(p.model.relic_index==index and p.eye_weapon.relic_id==index and p.eye_weapon.effects!=null, "equipped "+item.display_name)
		if index>=p.eye_weapon.Relics.MARROW:
			if "--legend-photos" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
				await wait(.65)
				await RenderingServer.frame_post_draw
				check(get_viewport().get_texture().get_image().save_png("res://.godot/%s.png"%item.model_key)==OK, "captured "+item.display_name)
			check(p.model.weapon.look!=null, "world effects "+item.display_name)
			if p.class_id==&"barrow_knight":
				check(p.eye_weapon.heavy==p.eye_weapon.Relics.FAMILIES[p.eye_weapon.Relics.family_of(index)], "heavy rig "+item.display_name)
			else:
				check(p.model.find_child("RelicPistol",true,false)!=null, "ghost pistol "+item.display_name)
	if "--lanthorn" in OS.get_cmdline_user_args():
		row = [&"lanthorn", &"weapon_last_light", 21]
	Cosmetics.record_boss_kill(&"morrigh")
	check(not Cosmetics.is_unlocked(row[1]), "unrelated kill leaves trophy locked")
	Cosmetics.run_unlocks.clear()
	Cosmetics.record_boss_kill(row[0])
	Cosmetics.record_boss_kill(row[0])
	check(Cosmetics.run_unlocks.size()==1, "first kill unlocks once")
	check(CosmeticCollection.from_save(Cosmetics.collection.to_save()).is_unlocked(row[1]), "save retains trophy")
	Cosmetics.equip("weapon", row[1])
	await wait(.5)
	check(p.model.relic_index==row[2] and p.model.find_child("RelicWeapon",true,false)!=null, "world rig has trophy")
	if p.class_id==&"wreck_captain":
		check(p.model.find_child("RelicPistol",true,false)!=null, "matching pistol mounted")
	check(p.eye_weapon.relic_id==row[2], "first person matches world rig")
	p.global_position = Vector3(-22,.1,-7.4 if p.class_id in [&"barrow_knight",&"wreck_captain"] else 0.0)
	p.camera_yaw = 0
	p.camera_pitch = -.15
	await wait(1)
	hold(true)
	await wait(.28)
	hold(false)
	var fx := p.eye_weapon.effects
	var visible_hit := false
	for i in 90:
		await get_tree().physics_frame
		if fx!=null and fx.hits>0 and fx.lines.get_surface_count()>0:
			visible_hit = true
			break
	check(visible_hit, "real attack produces an impact mesh")
	await wait(1.4)
	check(fx!=null and fx.strikes.is_empty(), "impact expires")
	Cosmetics.equip("weapon", &"weapon_class")
	await wait(.5)
	check(p.eye_weapon.relic_id==-1 and p.model.relic_index==-1, "normal equipment restored")
	get_tree().quit(1 if failed else 0)
