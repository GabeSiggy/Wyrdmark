class_name Grave
extends Interactable
## A grave in Hrafnkel's tomb. Run over an empty grave to set the Hunt Rune down; run over it again
## to pick the rune back up. Hand graves snatch the rune (solo). Stepping on any grave breaks a Bindrune Seal.

var boss: Node = null
var is_hand_grave: bool = false
var holds_rune: bool = false
## In phase 2 the inner graves are under water and can't take the rune.
var flooded: bool = false
var _rune_mesh: MeshInstance3D
var _hands: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	host_only = true
	touch_radius = 1.3
	var slab := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.4, 0.15, 2.4)
	slab.mesh = box
	slab.material_override = Greybox.material(Color(0.25, 0.24, 0.22))
	slab.position.y = 0.08
	add_child(slab)
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(1.2, 1.1, 0.25)
	head.mesh = hb
	head.material_override = Greybox.material(Color(0.4, 0.4, 0.42))
	head.position = Vector3(0, 0.55, -1.2)
	add_child(head)
	if is_hand_grave:
		for i in 3:
			var hand := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.12, 0.7, 0.12)
			hand.mesh = hm
			hand.material_override = Greybox.material(Color(0.85, 0.85, 0.75))
			hand.position = Vector3(-0.4 + i * 0.4, 0.4, randf_range(-0.6, 0.6))
			hand.rotation_degrees.z = randf_range(-20, 20)
			add_child(hand)
			_hands.append(hand)
	_rune_mesh = MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.4, 0.7, 0.1)
	_rune_mesh.mesh = rm
	_rune_mesh.material_override = Greybox.material(Color(0.4, 1.0, 0.5), 3.0)
	_rune_mesh.position.y = 1.0
	_rune_mesh.visible = false
	add_child(_rune_mesh)


func _process(delta: float) -> void:
	super._process(delta)
	_rune_mesh.visible = holds_rune
	for h in _hands:
		h.rotation_degrees.x = sin(Game.time * 1000.0 / 300.0 + h.position.x * 5.0) * 15.0


func on_touch(p: Player) -> void:
	if p.auras.has(&"bindrune_seal"):
		p.auras.remove(&"bindrune_seal")
		Fx.burst(get_parent(), p.center(), Color(1.0, 0.9, 0.4), 1.5)
		Game.announce("Bindrune Seal broken!", Color(1.0, 0.9, 0.5))
	if boss == null:
		return
	if p.carrying == &"hunt_rune":
		if is_hand_grave:
			p.carrying = &""
			Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.85, 0.85, 0.75), 1.5)
			boss.call(&"on_rune_snatched")
		elif not holds_rune and not flooded:
			p.carrying = &""
			holds_rune = true
			boss.call(&"on_rune_set_down")
	elif p.carrying == &"" and holds_rune:
		holds_rune = false
		p.carrying = &"hunt_rune"
		boss.call(&"on_rune_picked")
