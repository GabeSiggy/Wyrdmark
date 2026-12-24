class_name InputSetup
extends RefCounted
## Registers every key binding in code, so they are easy to read in one place.
## To rebind a key, change it here.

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
	&"debug_gear": [KEY_F7],
	&"debug_runes": [KEY_F4],
	&"debug_next_week": [KEY_F8],
	&"debug_god_mode": [KEY_F9],
	&"debug_damage": [KEY_F10],
	&"debug_skip": [KEY_F11],
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
