class_name WispLantern
extends Interactable
## A wisp lantern on the floor of Síofra's court: run over it and you are a walking clear patch until
## it burns out (Wispmire spec, phase 2; W2).

var seconds: float = 20.0


func _ready() -> void:
	super._ready()
	host_only = true
	touch_radius = 1.5
	Net.things.register(self, &"wisp_lantern")
	WispLight.make(self, Vector3(0, 0.9, 0), WispmireScenery.TRUE_WISP, 1.5)


func on_touch(p: Player) -> void:
	if BogController.carries_light(p):
		return
	p.auras.apply(&"wisp_lantern", seconds)
	p.tell("You carry the light. Stay together!", WispmireScenery.TRUE_WISP)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.8, 0), WispmireScenery.TRUE_WISP, 1.5)
	queue_free()


func net_info() -> Dictionary:
	return {}


func apply_net_info(_info: Dictionary) -> void:
	pass
