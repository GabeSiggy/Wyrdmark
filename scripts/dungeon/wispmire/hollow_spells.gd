class_name HollowSpells
extends Node
## What the Hollow Court's magic does to your own character. It hangs on your player in Wispmire, on your
## own machine, because only your machine knows your dashes, shields and key presses (co-op spec N14).
##   Threefold Death (W10): each curse is a buff; this clears it when you do its counter, or hurts you.
##   Fair Bargain (W12): shows the offer, and locks a random ability when you accept.
## It also tells the host which abilities are on your bar, so Changelings can copy them (W13).

const OFFER := &"bargain_offer"
const LOCKS: Array[StringName] = [&"bargain_lock_a", &"bargain_lock_b"]

var player: Player
## Curse id -> [game time it runs out, damage].
var _curses: Dictionary = {}
## You have stood in the pool your Drowning curse made.
var _pool_seen: bool = false
var _boss: BossData
var _panel: PanelContainer
var _offer_text: Label


static func attach(p: Player) -> HollowSpells:
	var h := HollowSpells.new()
	h.name = "HollowSpells"
	h.player = p
	p.add_child(h)
	return h


func _ready() -> void:
	_boss = load("res://data/dungeons/wispmire/bosses/siofra.tres")
	player.combat.ability_used.connect(_on_ability_used)
	player.combat.loadout_changed.connect(_share_bar)
	player.died.connect(func() -> void: _curses.clear())
	_share_bar()
	_build_offer()


func _share_bar() -> void:
	Net.send_bar(player.combat.loadout.bar())


func _process(_delta: float) -> void:
	_watch_curses()
	_watch_offer()


# ---------------------------------------------------------------- Threefold Death

func _watch_curses() -> void:
	if player.is_dead:
		return
	for id in Threefold.ALL:
		if player.auras.has(id):
			if not _curses.has(id):
				if id == Threefold.DROWNING:
					_pool_seen = false
				_curses[id] = [Game.time + player.auras.remaining(id), player.auras.value(id)]
		elif _curses.has(id):
			var ran_out: bool = Game.time >= float(_curses[id][0]) - 0.2
			var damage: float = _curses[id][1]
			_curses.erase(id)
			if ran_out:
				player.take_damage(damage, &"shadow", "Threefold Death")
	if player.auras.has(Threefold.BLOW) and player.shield_total() > 0.0:
		_lift(Threefold.BLOW, "The blow lands on your shield!")
	if player.auras.has(Threefold.DROWNING):
		var pool := _my_pool()
		if pool != null and pool.contains(player.global_position):
			_pool_seen = true
		elif _pool_seen:
			_lift(Threefold.DROWNING, "You pull free of the pool!")


func _my_pool() -> BogPatch:
	for n in get_tree().get_nodes_in_group(&"bog_patches"):
		if (n as BogPatch).for_peer == player.peer_id:
			return n
	return null


func _lift(id: StringName, text: String) -> void:
	_curses.erase(id)
	player.auras.remove(id)
	player.tell(text, Color(0.6, 1.0, 0.6))


func _on_ability_used(a: AbilityData) -> void:
	if a.slot_kind == "movement" and player.auras.has(Threefold.CORD) and Threefold.dash_breaks_cord(Game.party_size):
		_lift(Threefold.CORD, "The cord snaps!")
	elif a.slot_kind == "guard" and player.auras.has(Threefold.BLOW):
		_lift(Threefold.BLOW, "You brace. The blow glances off!")


# ---------------------------------------------------------------- Fair Bargain

func _watch_offer() -> void:
	var offered := player.auras.has(OFFER) and not player.is_dead
	_panel.visible = offered
	if not offered:
		return
	if player.auras.value(OFFER) >= 2.0:
		_strike_bargain(2)
		return
	_offer_text.text = "FAIR BARGAIN  (%d)\n+%d%% damage for %d seconds, but she takes one of your abilities.\n[%s] Accept      [%s] Refuse" % [
		int(ceil(player.auras.remaining(OFFER))), roundi(_value("bargain_bonus") * 100.0), int(_value("bargain_seconds")),
		Settings.key_for(&"interact"), Settings.key_for(&"rest")]


func _input(event: InputEvent) -> void:
	if not player.auras.has(OFFER) or GameWindow.open_count > 0 or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if event.is_action_pressed(&"interact"):
		accept()
	elif event.is_action_pressed(&"rest"):
		refuse()
	else:
		return
	get_viewport().set_input_as_handled()


func accept() -> void:
	if player.auras.has(OFFER):
		_strike_bargain(1)


func refuse() -> void:
	player.auras.remove(OFFER)
	Game.log_text("You refuse the bargain.")


func _value(key: String) -> float:
	return float(_boss.v(key, Game.party_size))


func _strike_bargain(price: int) -> void:
	player.auras.remove(OFFER)
	var seconds := _value("bargain_seconds")
	player.auras.apply(&"fair_bargain", seconds, _value("bargain_bonus"))
	var slots := lockable(player.combat.abilities, Game.party_size == 1)
	slots.shuffle()
	var names: Array[String] = []
	for i in mini(price, slots.size()):
		player.auras.apply(LOCKS[i], seconds, slots[i])
		names.append(player.combat.abilities[slots[i]].display_name)
	player.tell("Bargain struck. She takes: %s" % ", ".join(names), WispmireScenery.FAE)


## Bar slots she may take. Never your way to move when you play alone (W15).
static func lockable(bar: Array[AbilityData], solo: bool) -> Array[int]:
	var out: Array[int] = []
	for i in bar.size():
		if bar[i] != null and not (solo and bar[i].slot_kind == "movement"):
			out.append(i)
	return out


## True while a bargain holds this bar slot.
static func is_locked(on: AuraSet, slot: int) -> bool:
	return LOCKS.any(func(id: StringName) -> bool: return on.has(id) and int(on.value(id)) == slot)


func _build_offer() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.offset_top = 260
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(middle)
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.05, 0.14, 0.9)
	box.border_color = WispmireScenery.FAE
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	middle.add_child(_panel)
	_offer_text = Label.new()
	_offer_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offer_text.add_theme_font_size_override("font_size", 20)
	_panel.add_child(_offer_text)
