extends RefCounted
## Per-player state. Only the offline gear trial installs one of these.
const DATA := preload("res://data/tuning/storm_gear.tres")
const Relics := preload("res://scripts/player/relic_armory.gd")
var weapons: Dictionary = DATA.get_meta("weapons")
var armor: Dictionary = DATA.get_meta("armor")
var weapon: Dictionary = {}
var weapon_id := ""
var guard := 0.0
var recovery := 0.0
var marked: EnemyBase
var expires := 0.0
const Arms := preload("res://scripts/player/storm_arms.gd")
var style := preload("res://scripts/combat/storm_style.gd").new()
var mesh_cache := {}


func weapon_name(profile: Dictionary) -> String:
	return profile.title if profile.has("title") else Relics.NAMES[profile.look]


func piece(slot: String, id: String) -> Dictionary:
	var staff := slot == "Weapon"
	var profile: Dictionary = weapons[id] if staff else armor[id]
	var title: String = weapon_name(profile) if staff else profile.name + " " + slot
	var note: String
	if staff:
		note = "Spark %d / %d / %d • %.2fs • %dm. " % [profile.spark[0], profile.spark[1], profile.spark[2], profile.interval, profile.reach]
		note = note.replace("Spark", profile.get("title", "Spark")) + profile.tip
	else:
		note = "%.1f%% protection • %.1f%% shorter spell cooldowns" % [100 * profile.guard, 100 * profile.recovery]
	return {"kind":"gear", "slot":slot, "name":title, "rarity":"Blue", "item_level":DATA.get_meta("level"),
		"rolls":profile.rolls.duplicate(), "storm_id":id, "storm_note":note}


func stock() -> void:
	Game.gear_tier = Game.WORN_GEAR
	for slot in Game.progression.slots:
		var choices := weapons.keys() if slot == "Weapon" else armor.keys()
		for i in choices.size():
			var item := piece(slot, choices[i])
			if i == 0:
				Game.equipment.wear(item)
			else:
				Game.bag.add(item)


func refresh(p: Player) -> void:
	var worn := Game.gear_tier == Game.WORN_GEAR
	var next := String(Game.equipment.item_in("Weapon").get("storm_id", "")) if worn else ""
	if next != weapon_id:
		marked = null
		style.reset()
		p.basic.stop()
		weapon_id = next
		weapon = weapons.get(next, {})
		if p.eye_weapon:
			bind_view(p.eye_weapon)
	guard = 0.0
	recovery = 0.0
	if worn:
		for slot in Game.progression.slots:
			var id: String = Game.equipment.item_in(slot).get("storm_id", "")
			if slot != "Weapon" and armor.has(id):
				guard += armor[id].guard
				recovery += armor[id].recovery


func bind_view(view: Node3D) -> void:
	if weapon_id != "" and not mesh_cache.has(weapon_id):
		mesh_cache[weapon_id] = Arms.new().build(weapon_id) if weapon.has("title") else Relics.new().forge(weapon.look)
	view.show_storm_staff(mesh_cache.get(weapon_id), weapon_id)


func active_mark() -> bool:
	return is_instance_valid(marked) and not marked.is_dead and Game.time < expires


func finish(p: Player, foe: EnemyBase) -> void:
	match weapon_id:
		"ash":
			marked = foe
			expires = Game.time + weapon.mark_seconds
		"light":
			p.receive_heal(p.max_health * weapon.heal)
			p.combat.cooldowns.reduce(&"tide_barrier", weapon.barrier)


func strike(foe: EnemyBase, base: float) -> float:
	if active_mark() and foe == marked:
		marked = null
		return base * weapon.marked_bolt
	return base


func status() -> String:
	if weapon.is_empty():
		return "Weapon inactive • F7 to Worn Gear"
	return "%s  •  %dm  •  %.2fs" % [weapon_name(weapon), weapon.reach, weapon.interval] + style.hint(weapon_id, weapon)


func _index(slot: String, id: String) -> int:
	for i in Game.bag.items.size():
		var item := Game.bag.items[i]
		if item.get("slot") == slot and item.get("storm_id") == id:
			return i
	return -1


func cycle(staff: bool) -> void:
	var choices := weapons.keys() if staff else armor.keys()
	var current: String = Game.equipment.item_in("Weapon" if staff else "Chest").get("storm_id", "")
	var next: String = choices[(choices.find(current) + 1) % choices.size()]
	var indices: Array[int] = []
	for slot in Game.progression.slots:
		if (slot == "Weapon") != staff or Game.equipment.item_in(slot).get("storm_id") == next:
			continue
		var i := _index(slot, next)
		if i < 0:
			return
		indices.append(i)
	indices.sort()
	indices.reverse()
	for i in indices:
		Game.equipment.equip_from_bag(Game.bag, i)
	Game.gear_tier = Game.WORN_GEAR
	Game.gear_changed.emit()
	Game.announce(weapon.tip if staff else armor[next].name + " equipped", Color.AQUAMARINE)
