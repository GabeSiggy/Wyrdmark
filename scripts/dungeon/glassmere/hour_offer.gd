class_name HourOffer
extends Interactable
## While Queen Aerona raises her hand, the use key spends an Hour (specs/glassmere/queen.md QA5).

var queen: StillQueen


func _ready() -> void:
	super._ready()
	use_radius = 500.0
	touch_radius = 0.0


func current_prompt(p: Player) -> String:
	if not queen.can_spend(p):
		return ""
	return "Spend %s and keep moving (%d left)" % [StillQueen.HOURS[queen.hours[0]], queen.hours.size()]


func interact(p: Player) -> void:
	queen.spend_hour(p)
