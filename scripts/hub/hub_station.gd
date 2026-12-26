class_name HubStation
extends Interactable
## A hub place you use with E that opens a HubWindow (vendor stall, workshop bench, weekly
## board). Subclasses fill the window in refresh().

@export var title: String = "Station"
var window: HubWindow
var data: HubData


func _ready() -> void:
	super._ready()
	use_radius = 3.5
	touch_radius = 0.0
	data = load("res://data/hub/runewick.tres") as HubData


func current_prompt(_player: Player) -> String:
	return "Talk to " + title if prompt == "" else prompt


func interact(_player: Player) -> void:
	if window == null:
		window = get_tree().get_first_node_in_group(&"hub_window") as HubWindow
	if window == null:
		return
	if window.visible and window.station == self:
		window.close_window()
		return
	window.open(title, self)
	refresh()


## Rebuilds the window rows. Called on open and after every action.
func refresh() -> void:
	pass


func is_open() -> bool:
	return window != null and window.visible and window.station == self


## Bag item text with rarity colour and any enchant.
static func item_text(it: Dictionary) -> String:
	match String(it.get("kind", "")):
		"gear":
			var colour: String = LootRoller.RARITY_COLORS.get(it.get("rarity", ""), "#fff")
			var s := "[color=%s]%s[/color] [color=#9aa](%s %s, ilvl %d)[/color]" % [colour, ShownNames.of_item(it), it.get("rarity"), it.get("slot"), int(it.get("item_level", 0))]
			if String(it.get("enchant", "")) != "":
				s += " [color=#7fe0ff]%s[/color]" % ShownNames.of(it["enchant"])
			if RuneFusion.has_runes(it):
				s += " [color=#7fd3ff](%s)[/color]" % RuneFusion.new().describe(it)
			return s
		"material":
			return "%s x%d" % [ShownNames.of_item(it), int(it.get("count", 1))]
		"recipe":
			return "[color=#ff9a2e]%s[/color]" % ShownNames.of_item(it)
	return ShownNames.of_item(it)
