class_name Grave
extends Interactable
## A grave in Hrafnkel's tomb. Run over an empty grave to set the Hunt Rune down; run over it again
## to pick the rune back up. Hand graves snatch the rune; in a group you can kill the hands first (dungeon
## spec D21). Stepping on any grave breaks a Bindrune Seal.

var boss: Node = null
var is_hand_grave: bool = false
var holds_rune: bool = false
## In phase 2 the inner graves are under water and can't take the rune.
var flooded: bool = false
## Groups: the skeleton hands are out (an enemy with health that Hrafnkel spawned here). null = safe to use.
var hands: Enemy = null
## Groups: the painted hands hide, because the real ones are an enemy.
var group_hands: bool = false
var _rune_mesh: MeshInstance3D
var _hands: Array[MeshInstance3D] = []


func _ready() -> void:
	super._ready()
	host_only = true
	Net.things.register(self, &"grave")
	touch_radius = 1.3
	# A kerbed grave with a carved headstone. Hand graves are cracked open and strewn with bones.
	var s := Sculpt.new(randi() % 1000)
	var stone := Color(0.42, 0.44, 0.47)
	if is_hand_grave:
		s.box(Vector3(1.3, 0.04, 2.2), Vector3(0, 0.02, 0), Color(0.09, 0.08, 0.08))
		s.box(Vector3(0.62, 0.12, 1.7), Vector3(-0.42, 0.1, 0.3), stone.darkened(0.25), Vector3(0, 9, 10))
		s.box(Vector3(0.6, 0.12, 0.9), Vector3(0.5, 0.1, -0.5), stone.darkened(0.25), Vector3(0, -14, -9))
		Props.bones(s, Vector3(0.75, 0, 0.9), 3, 0.3)
	else:
		s.box(Vector3(1.24, 0.13, 2.2), Vector3(0, 0.07, 0), stone.darkened(0.2), Vector3.ZERO, Vector2(0.9, 0.94))
	for x: float in [-0.72, 0.72]:
		s.box(Vector3(0.18, 0.2, 2.5), Vector3(x, 0.08, 0), stone)
	s.box(Vector3(1.6, 0.2, 0.18), Vector3(0, 0.08, 1.25), stone)
	Props.standing_stone(s, Vector3(0, 0, -1.25), 1.5, 1.15, stone.lightened(0.05), "", Color.WHITE, 0.0, Vector2(randf_range(-6, 3), randf_range(-5, 5)))
	s.layer = Sculpt.Layer.GLOW
	RuneShapes.rune(s, randi() % 12, Vector3(0, 0.55, -0.85), 0.5, Color(0.8, 0.78, 0.62) if is_hand_grave else Color(0.35, 0.75, 0.55))
	s.commit(self, 0.0, 0.9)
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
		h.visible = not group_hands
		h.rotation_degrees.x = sin(Game.time * 1000.0 / 300.0 + h.position.x * 5.0) * 15.0


func on_touch(p: Player) -> void:
	if p.auras.has(&"bindrune_seal"):
		p.auras.remove(&"bindrune_seal")
		Fx.burst(get_parent(), p.center(), Color(1.0, 0.9, 0.4), 1.5)
		p.tell("Bindrune Seal broken!", Color(1.0, 0.9, 0.5))
	if boss == null:
		return
	if p.carrying == &"hunt_rune":
		if snatches():
			p.carry(&"")
			Fx.burst(get_parent(), global_position + Vector3(0, 1, 0), Color(0.85, 0.85, 0.75), 1.5)
			boss.call(&"on_rune_snatched")
		elif not holds_rune and not flooded:
			p.carry(&"")
			holds_rune = true
			boss.call(&"on_rune_set_down")
	elif p.carrying == &"" and holds_rune:
		holds_rune = false
		p.carry(&"hunt_rune")
		boss.call(&"on_rune_picked", p)


## True while skeleton hands here would grab the Hunt Rune: always solo, and in a group until they die.
func snatches() -> bool:
	return is_hand_grave and (not group_hands or hands_out())


func hands_out() -> bool:
	return hands != null and is_instance_valid(hands) and not hands.is_dead


func net_info() -> Dictionary:
	return {"holds": holds_rune, "flooded": flooded, "group_hands": group_hands}


func apply_net_info(info: Dictionary) -> void:
	holds_rune = info["holds"]
	flooded = info["flooded"]
	group_hands = info["group_hands"]
