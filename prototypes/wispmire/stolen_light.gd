class_name StolenLight
extends Interactable
## Stands in for a boss that isn't built yet. Take it and that boss counts as dead.

var lamp: MarshLamp


func _ready() -> void:
	super._ready()
	touch_radius = 0.0
	prompt = "Take the stolen light (this boss isn't built yet)"
	WispLight.make(self, Vector3(0, 1.5, 0), WispmireScenery.TRUE_WISP, 1.6)
	MarshLamp.glow(self, Vector3(0, 1.5, 0), MarshLamp.WARM, 4.0)


func interact(_p: Player) -> void:
	lamp.burn()
	queue_free()
