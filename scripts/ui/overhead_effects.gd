extends Node3D
## Two short rows above a nameplate. Read snapshots without mutating their timers.
const PRIORITY := [&"curse_cord",&"curse_blow",&"curse_drowning",&"bindrune_seal",&"judgment",&"dragged_under",&"chained",&"stunned",&"silenced",&"rooted",&"charmed",&"strangled",&"unquiet_rest"]
const BENEFITS := [&"rune_shield",&"bone_wall",&"bone_shield",&"bone_ward",&"tide_barrier",&"rain_ward",&"rowan_ward",&"barkskin_ward",&"cc_immune",&"blood_mend",&"storm_mantle",&"seers_blessing",&"warded",&"shelled",&"briar_ward",&"frenzy",&"lanternlight",&"lantern_leash",&"wisp_lantern",&"fair_bargain",&"walking_grove",&"maelstrom",&"bonewhirl",&"mourning_veil",&"hold_fast",&"batten_down",&"overload"]
const HARM := [&"soaked",&"mire_grip",&"grave_chill",&"blood_scrawl",&"bleed",&"rot",&"sunder",&"locked_out",&"taunted",&"rended",&"curse_of_the_grave",&"hawthorn_hex",&"squall_hex",&"weakened",&"slowed",&"grave_mark",&"dazzled",&"shriek",&"burning",&"poisoned"]
const SHORT := {&"bindrune_seal":"Oath",&"curse_cord":"Cord",&"curse_blow":"Blow",&"curse_drowning":"Drowning",&"rune_shield":"Ward",&"unquiet_rest":"Shade",&"curse_of_the_grave":"Grave curse",&"mourning_veil":"Shroud",&"lantern_leash":"Carrier"}
var anchor: Label3D
var next_update := 0.
var rows: Array[Label3D] = [null,null]

func _init(label: Label3D) -> void:
	name = "OverheadEffects"
	anchor = label

static func summary(effects: AuraSet, good: bool, decorated := false) -> String:
	var parts := PackedStringArray()
	var list := BENEFITS if good else PRIORITY + HARM
	for id in list:
		if not effects.has(id): continue
		if decorated and id in [&"soaked", &"bleed", &"rended", &"hawthorn_hex", &"squall_hex", &"curse_of_the_grave"]: continue
		var label: String = SHORT.get(id,String(id).capitalize())
		var left := effects.remaining(id)
		if is_finite(left) and left < 100: label += " %ds" % ceili(left)
		parts.append(label)
	var extra := parts.size()-2
	if extra > 0:
		parts.resize(2)
		parts.append("+%d" % extra)
	return "  ·  ".join(parts)

func _process(delta: float) -> void:
	next_update -= delta
	if next_update > 0.: return
	next_update = .12
	var unit := get_parent() as Node3D
	var cam := get_viewport().get_camera_3d()
	visible = anchor.visible and not unit.get("is_dead") and unit.is_visible_in_tree()
	if visible and unit.has_method("shows_health"): visible = unit.call("shows_health")
	if visible and cam != null: visible = cam.global_position.distance_squared_to(unit.global_position) < 42.*42.
	if not visible: return
	var effects := unit.get("auras") as AuraSet
	var height := anchor.position.y + (.57 if anchor.text.contains("\n") else .39)
	for i in 2:
		var content := summary(effects,i==1)
		if content.is_empty():
			if rows[i] != null: rows[i].hide()
			continue
		if rows[i] == null:
			var row := Label3D.new()
			row.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			row.font_size = 36
			row.pixel_size = .0065
			row.outline_size = 12
			row.modulate = Color("ffac91") if i == 0 else Color("93edd7")
			add_child(row)
			rows[i] = row
		rows[i].layers = anchor.layers
		rows[i].position.y = height
		rows[i].text = ("− " if i == 0 else "+ ") + content
		rows[i].show()
		height += .34
