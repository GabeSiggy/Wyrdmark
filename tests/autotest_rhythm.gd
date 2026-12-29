extends Node
## Read-only report. Run from the source tree, with isolated user data.
const RULES = preload("res://data/tuning/combat_tuning.tres")

func _ready() -> void:
	await get_tree().process_frame
	var seen:Dictionary = {}
	var classes:=DirAccess.get_directories_at("res://data/abilities")
	classes.sort()
	for who in classes:
		var model:=ClassModel.new().build(who, Game.class_look(who))
		add_child(model)
		var path:="res://data/abilities/"+who+"/"
		var files:=DirAccess.get_files_at(path)
		files.sort()
		print("REPORT ## ",who.capitalize(),"\nREPORT ")
		print("REPORT | Ability | Slot | GCD | CD | Cast | Earliest repeat | Motion and seconds |")
		print("REPORT |---|---|---|---|---|---|---|")
		for file in files:
			if not file.ends_with(".tres"): continue
			var a:=load(path+file) as AbilityData
			if not a or a.id.is_empty() or seen.has([who,a.id]):
				push_error(path+file)
				get_tree().quit(1)
				return
			seen[[who,a.id]]=true
			if a.slot_kind=="passive":
				print("REPORT | ",a.display_name," | passive | — | — | — | — | proc |")
				continue
			if a.id==&"unquiet_rest":
				print("REPORT | Unquiet Rest | ultimate | automatic | %.2f | — | lethal only | proc |"%a.cooldown)
				continue
			var clips:=PackedStringArray()
			for i in 3:
				var motion:=model.action_for(a)
				var name_id:=model._clip(motion)
				if not model.player.has_animation(name_id):
					push_error(str(name_id))
					get_tree().quit(1)
					return
				var entry:="%s %.3f"%[motion,model.player.get_animation(name_id).length]
				if not clips.has(entry): clips.append(entry)
			clips.sort()
			var gcd:=PackedStringArray()
			var cast:=PackedStringArray()
			var repeat:=PackedStringArray()
			for haste in [0.0,0.20]:
				var g:=CooldownTracker.gcd_length(RULES.base_gcd,haste,RULES.gcd_floor) if a.on_gcd else 0.0
				var c:float=a.cast_time/(1.0+haste)
				gcd.append("%.2f"%g)
				cast.append("%.2f"%c)
				repeat.append("%.2f"%maxf(g,c+a.cooldown))
			print("REPORT | %s | %s | %s | %.2f | %s | %s | %s |"%[a.display_name,a.slot_kind,"/".join(gcd) if a.on_gcd else "off",a.cooldown,"/".join(cast),"/".join(repeat),", ".join(clips)])
		model.free()
		print("REPORT")
	print("AUDITED ",seen.size())
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if seen.size()>0 else 1)
