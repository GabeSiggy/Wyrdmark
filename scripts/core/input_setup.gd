class_name InputSetup
extends RefCounted
## Every key and controller binding, in one place. These are the defaults; players change them
## in the settings menu (Esc > Controls), which saves to user://wyrdmark_settings.cfg.
## Settings and onboarding spec S4 to S7 and S9. The rebinding logic here is pure, so it is unit tested.
##
## A "bindings" dictionary maps an action to {"keys": [physical keycodes], "pad": {...}}.
## A pad entry is {"button": JoyButton} or {"axis": JoyAxis, "dir": 1.0 or -1.0}, or {} for none.

## Default keyboard keys. The first key of each action is the one the menu shows and rebinds.
const KEYS := {
	&"move_forward": [KEY_W, KEY_UP],
	&"move_back": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A],
	&"move_right": [KEY_D],
	&"jump": [KEY_SPACE],
	&"ability_1": [KEY_1],
	&"ability_2": [KEY_2],
	&"ability_3": [KEY_3],
	&"ability_4": [KEY_4],
	&"ability_5": [KEY_5],
	&"ability_6": [KEY_6],
	&"ultimate": [KEY_Q],
	&"interrupt": [KEY_R],
	&"dash": [KEY_SHIFT],
	&"shield": [KEY_T],
	&"defensive": [KEY_F],
	&"role": [KEY_G],
	&"toggle_loadout": [KEY_P],
	&"toggle_recipe_book": [KEY_J],
	&"interact": [KEY_E],
	&"rest": [KEY_C],
	&"toggle_bag": [KEY_B],
	&"toggle_wardrobe": [KEY_U],
	&"tab_target": [KEY_TAB],
	&"clear_target": [KEY_ESCAPE],
	&"toggle_target_mode": [KEY_Y],
	&"toggle_action_camera": [KEY_V],
	&"toggle_help": [KEY_H],
	&"toggle_party": [KEY_O],
	&"toggle_results": [KEY_L],
	&"look_left": [],
	&"look_right": [],
	&"look_up": [],
	&"look_down": [],
	&"open_menu": [],
	&"admin_panel": [KEY_F1],
	# Testing actions have no keys: the admin panel does all of them. Self-playing tests still press them.
	&"debug_gear": [],
	&"debug_runes": [],
	&"debug_next_start": [],
	&"debug_next_week": [],
	&"debug_god_mode": [],
	&"debug_damage": [],
	&"debug_skip": [],
}

## Default controller layout (spec "Controller layout", A152). Xbox names; other pads map to the same spots.
const PAD := {
	&"move_forward": {"axis": JOY_AXIS_LEFT_Y, "dir": -1.0},
	&"move_back": {"axis": JOY_AXIS_LEFT_Y, "dir": 1.0},
	&"move_left": {"axis": JOY_AXIS_LEFT_X, "dir": -1.0},
	&"move_right": {"axis": JOY_AXIS_LEFT_X, "dir": 1.0},
	&"look_left": {"axis": JOY_AXIS_RIGHT_X, "dir": -1.0},
	&"look_right": {"axis": JOY_AXIS_RIGHT_X, "dir": 1.0},
	&"look_up": {"axis": JOY_AXIS_RIGHT_Y, "dir": -1.0},
	&"look_down": {"axis": JOY_AXIS_RIGHT_Y, "dir": 1.0},
	&"jump": {"button": JOY_BUTTON_A},
	&"dash": {"button": JOY_BUTTON_B},
	&"ability_1": {"button": JOY_BUTTON_X},
	&"ability_2": {"button": JOY_BUTTON_Y},
	&"ability_3": {"button": JOY_BUTTON_RIGHT_SHOULDER},
	&"ability_4": {"button": JOY_BUTTON_LEFT_SHOULDER},
	&"ability_5": {"axis": JOY_AXIS_TRIGGER_RIGHT, "dir": 1.0},
	&"ability_6": {"axis": JOY_AXIS_TRIGGER_LEFT, "dir": 1.0},
	&"interrupt": {"button": JOY_BUTTON_DPAD_UP},
	&"shield": {"button": JOY_BUTTON_DPAD_RIGHT},
	&"defensive": {"button": JOY_BUTTON_DPAD_LEFT},
	&"interact": {"button": JOY_BUTTON_DPAD_DOWN},
	&"tab_target": {"button": JOY_BUTTON_RIGHT_STICK},
	&"ultimate": {"button": JOY_BUTTON_LEFT_STICK},
	&"rest": {"button": JOY_BUTTON_BACK},
	&"open_menu": {"button": JOY_BUTTON_START},
}

## What the Controls tab lists, in order, with a plain name for each.
const REBINDABLE: Array = [
	[&"move_forward", "Move forward"],
	[&"move_back", "Move back"],
	[&"move_left", "Step left"],
	[&"move_right", "Step right"],
	[&"jump", "Jump"],
	[&"ability_1", "Bar slot 1"],
	[&"ability_2", "Bar slot 2"],
	[&"ability_3", "Bar slot 3"],
	[&"ability_4", "Bar slot 4"],
	[&"ability_5", "Bar slot 5"],
	[&"ability_6", "Bar slot 6"],
	[&"ultimate", "Bar slot 7"],
	[&"interrupt", "Bar slot 8"],
	[&"dash", "Bar slot 9"],
	[&"shield", "Bar slot 10"],
	[&"defensive", "Bar slot 11"],
	[&"role", "Bar slot 12"],
	[&"interact", "Interact"],
	[&"rest", "Rest"],
	[&"toggle_bag", "Bag"],
	[&"toggle_loadout", "Abilities"],
	[&"toggle_recipe_book", "Bargain recipe book"],
	[&"toggle_wardrobe", "Wardrobe"],
	[&"toggle_party", "Party panel"],
	[&"toggle_results", "Last results"],
	[&"tab_target", "Next target"],
	[&"toggle_target_mode", "Switch targeting mode"],
	[&"toggle_action_camera", "Action camera"],
	[&"toggle_help", "Controls panel"],
	[&"look_left", "Look left"],
	[&"look_right", "Look right"],
	[&"look_up", "Look up"],
	[&"look_down", "Look down"],
	[&"open_menu", "Menu"],
]

## Keys nobody can rebind onto (S6): Esc always clears target and opens the menu; F-keys are kept for testing (F1 is the admin panel).
const RESERVED_KEYS: Array[int] = [KEY_ESCAPE, KEY_F1, KEY_F4, KEY_F5, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12]
## Actions on sticks: their deadzone follows the deadzone setting.
const STICK_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"look_left", &"look_right", &"look_up", &"look_down",
]


## Puts the default bindings into Godot's InputMap. The Settings autoload then applies saved changes.
static func register() -> void:
	apply(defaults())
	# Godot's own "press the highlighted button" action has no controller button, so A did
	# nothing in any menu (ability-screen spec U21).
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event(&"ui_accept", a):
		InputMap.action_add_event(&"ui_accept", a)


## A fresh copy of the default bindings.
static func defaults() -> Dictionary:
	var b := {}
	for action: StringName in KEYS:
		var keys: Array = (KEYS[action] as Array).duplicate()
		b[action] = {"keys": keys, "pad": (PAD.get(action, {}) as Dictionary).duplicate()}
	return b


static func is_rebindable(action: StringName) -> bool:
	for row: Array in REBINDABLE:
		if row[0] == action:
			return true
	return false


static func display_name(action: StringName) -> String:
	for row: Array in REBINDABLE:
		if row[0] == action:
			return row[1]
	return String(action).capitalize()


static func is_reserved_key(keycode: int) -> bool:
	return keycode in RESERVED_KEYS


## Binds a keyboard key to an action (S4). If another rebindable action used that key, the two swap
## (S5). Returns {"ok": bool, "swapped_with": action or &"", "message": String}.
static func bind_key(bindings: Dictionary, action: StringName, keycode: int) -> Dictionary:
	if not is_rebindable(action):
		return {"ok": false, "swapped_with": &"", "message": "That action can't be rebound."}
	if is_reserved_key(keycode):
		return {"ok": false, "swapped_with": &"", "message": "%s is reserved and can't be bound." % key_name(keycode)}
	var mine: Array = bindings[action]["keys"]
	var old: int = mine[0] if not mine.is_empty() else 0
	if old == keycode:
		return {"ok": true, "swapped_with": &"", "message": "%s already uses %s." % [display_name(action), key_name(keycode)]}
	var swapped: StringName = &""
	for other: StringName in bindings:
		if other == action:
			continue
		var keys: Array = bindings[other]["keys"]
		var at := keys.find(keycode)
		if at == -1:
			continue
		if not is_rebindable(other):
			return {"ok": false, "swapped_with": &"", "message": "%s is reserved and can't be bound." % key_name(keycode)}
		if old != 0 and not keys.has(old):
			keys[at] = old
		else:
			keys.remove_at(at)
		swapped = other
	bindings[action]["keys"] = [keycode]
	var msg := "%s is now %s." % [display_name(action), key_name(keycode)]
	if swapped != &"":
		msg += " %s moved to %s." % [display_name(swapped), key_list_name(bindings[swapped]["keys"])]
	return {"ok": true, "swapped_with": swapped, "message": msg}


## Binds a controller button or stick direction (S4, S5): same swap rule as keys.
static func bind_pad(bindings: Dictionary, action: StringName, pad: Dictionary) -> Dictionary:
	if not is_rebindable(action):
		return {"ok": false, "swapped_with": &"", "message": "That action can't be rebound."}
	var old: Dictionary = bindings[action]["pad"]
	if pad_equal(old, pad):
		return {"ok": true, "swapped_with": &"", "message": "%s already uses %s." % [display_name(action), pad_name(pad)]}
	var swapped: StringName = &""
	for other: StringName in bindings:
		if other != action and pad_equal(bindings[other]["pad"], pad):
			bindings[other]["pad"] = old.duplicate()
			swapped = other
	bindings[action]["pad"] = pad.duplicate()
	var msg := "%s is now %s." % [display_name(action), pad_name(pad)]
	if swapped != &"":
		msg += " %s moved to %s." % [display_name(swapped), pad_name(bindings[swapped]["pad"])]
	return {"ok": true, "swapped_with": swapped, "message": msg}


static func pad_equal(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return a.is_empty() and b.is_empty()
	if a.has("button") != b.has("button"):
		return false
	if a.has("button"):
		return int(a["button"]) == int(b["button"])
	return int(a["axis"]) == int(b["axis"]) and signf(float(a["dir"])) == signf(float(b["dir"]))


## Turns a pressed controller event into a pad entry, or {} if it isn't a clear press.
static func pad_from_event(ev: InputEvent) -> Dictionary:
	if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).pressed:
		return {"button": (ev as InputEventJoypadButton).button_index}
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		if absf(m.axis_value) >= 0.6:
			return {"axis": m.axis, "dir": signf(m.axis_value)}
	return {}


## Puts bindings into Godot's InputMap. Keys go first so the first event of an action is its key.
static func apply(bindings: Dictionary, deadzone: float = 0.2) -> void:
	for action: StringName in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for keycode: int in bindings[action]["keys"]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode as Key
			InputMap.action_add_event(action, ev)
		var pad: Dictionary = bindings[action]["pad"]
		if pad.has("button"):
			var b := InputEventJoypadButton.new()
			b.button_index = int(pad["button"]) as JoyButton
			b.device = -1
			InputMap.action_add_event(action, b)
		elif pad.has("axis"):
			var m := InputEventJoypadMotion.new()
			m.axis = int(pad["axis"]) as JoyAxis
			m.axis_value = float(pad["dir"])
			m.device = -1
			InputMap.action_add_event(action, m)
		if action in STICK_ACTIONS:
			InputMap.action_set_deadzone(action, deadzone)


## Plain data for the settings file: only rebindable actions are saved.
static func to_save(bindings: Dictionary) -> Dictionary:
	var out := {}
	for row: Array in REBINDABLE:
		var action: StringName = row[0]
		out[String(action)] = {"keys": (bindings[action]["keys"] as Array).duplicate(), "pad": (bindings[action]["pad"] as Dictionary).duplicate()}
	return out


## Reads saved bindings on top of the defaults. Bad or reserved entries are ignored.
static func from_save(saved: Dictionary) -> Dictionary:
	var b := defaults()
	for name: String in saved:
		var action := StringName(name)
		if not is_rebindable(action) or not (saved[name] is Dictionary):
			continue
		var entry: Dictionary = saved[name]
		var keys: Array = []
		for k in entry.get("keys", []):
			if (k is int or k is float) and not is_reserved_key(int(k)) and int(k) != 0:
				keys.append(int(k))
		b[action]["keys"] = keys
		var pad = entry.get("pad", {})
		if pad is Dictionary and (pad.is_empty() or pad.has("button") or (pad.has("axis") and pad.has("dir"))):
			b[action]["pad"] = (pad as Dictionary).duplicate()
	return b


static func key_name(keycode: int) -> String:
	if keycode == 0:
		return "-"
	return OS.get_keycode_string(keycode as Key)


static func key_list_name(keys: Array) -> String:
	if keys.is_empty():
		return "nothing"
	return key_name(int(keys[0]))


const _BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_GUIDE: "Guide",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}


static func pad_name(pad: Dictionary) -> String:
	if pad.is_empty():
		return "-"
	if pad.has("button"):
		return _BUTTON_NAMES.get(int(pad["button"]), "Button %d" % int(pad["button"]))
	var dir: float = pad["dir"]
	match int(pad["axis"]):
		JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		JOY_AXIS_LEFT_X:
			return "Left stick " + ("right" if dir > 0 else "left")
		JOY_AXIS_LEFT_Y:
			return "Left stick " + ("down" if dir > 0 else "up")
		JOY_AXIS_RIGHT_X:
			return "Right stick " + ("right" if dir > 0 else "left")
		JOY_AXIS_RIGHT_Y:
			return "Right stick " + ("down" if dir > 0 else "up")
	return "Axis %d" % int(pad["axis"])


## The label to show for an action right now, read from the live InputMap (bar slots, tooltips,
## tutorial text). With prefer_pad it shows the controller input when there is one.
static func label(action: StringName, prefer_pad: bool = false) -> String:
	if not InputMap.has_action(action):
		return "-"
	var key_text := ""
	var pad_text := ""
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and key_text == "":
			key_text = key_name((ev as InputEventKey).physical_keycode)
		elif ev is InputEventJoypadButton and pad_text == "":
			pad_text = pad_name({"button": (ev as InputEventJoypadButton).button_index})
		elif ev is InputEventJoypadMotion and pad_text == "":
			var m := ev as InputEventJoypadMotion
			pad_text = pad_name({"axis": m.axis, "dir": signf(m.axis_value)})
	if prefer_pad and pad_text != "":
		return pad_text
	if key_text != "":
		return key_text
	return pad_text if pad_text != "" else "unbound"
