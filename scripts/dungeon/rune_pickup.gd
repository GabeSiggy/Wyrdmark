class_name RunePickup
extends Interactable
## A glowing rune on the floor: the Hunt Rune or a Name Rune. Run over it with empty hands to carry it.

signal picked(by: Player)

var kind: StringName = &"hunt_rune"
var _orb: MeshInstance3D


func _ready() -> void:
	super._ready()
	host_only = true
	Net.things.register(self, &"rune_pickup")
	touch_radius = 1.4
	var color := Color(0.4, 1.0, 0.5) if kind == &"hunt_rune" else Color(1.0, 0.85, 0.3)
	_orb = BarrowPieces.rune_orb(self, color, "Hunt's Vow" if kind == &"hunt_rune" else "Broken Vow")


func _process(delta: float) -> void:
	super._process(delta)
	_orb.rotation.y += delta * 2.5
	_orb.position.y = 1.2 + sin(Game.time * 1000.0 / 400.0) * 0.15


func on_touch(p: Player) -> void:
	if p.carrying != &"":
		return
	p.carry(kind)
	Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.6, 1.0, 0.6), 1.5)
	picked.emit(p)
	queue_free()


func net_info() -> Dictionary:
	return {"kind": kind}


func apply_net_info(_info: Dictionary) -> void:
	pass
