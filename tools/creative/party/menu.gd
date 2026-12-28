extends CanvasLayer

const IDS := [&"widow",&"hart",&"nessa",&"kiln",&"keeper"]
const NAMES := ["The Widow Under the Loom","Briar Hart","Nessa of the Gale","The Hollow Kiln","The Last Orchardist"]
const ARENA := "res://tools/creative/party/arena.tscn"
var card := PanelContainer.new()

func _ready() -> void:
	layer = 50
	add_child(card)
	var prompt := Label.new()
	card.add_child(prompt)
	prompt.text = "   GLASSMERE    /    Gather in the yard first    •    O  Party    /    F6  Close   \n"
	for i in IDS.size():
		prompt.text += "\n      %d     %s\n" % [i+1,NAMES[i]]
	prompt.text += "\n\n      6     Great Sluice • Lockkeeper\n\n   Host selects with 1–6. Practice only. No loot.   "
	prompt.add_theme_font_size_override("font_size",21)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.hide()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if not Net.is_authority():
		card.hide()
		return
	if event.keycode in [KEY_F6,KEY_F12]:
		card.visible = not card.visible
	elif card.visible:
		if event.keycode == KEY_ESCAPE: card.hide()
		elif event.keycode == KEY_6:
			card.hide()
			Game.change_level("res://scenes/salt_court_trial.tscn",0,&"party_sluice")
		elif event.keycode >= KEY_1 and event.keycode <= KEY_5:
			card.hide()
			Game.change_level(ARENA,0,IDS[event.keycode-KEY_1])
	else: return
	get_viewport().set_input_as_handled()
