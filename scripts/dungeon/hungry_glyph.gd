class_name HungryGlyph
extends Interactable
## Morrigh's Hungry Glyph: step on it to gain a free rune on your Slate before she eats it.

signal taken(glyph: HungryGlyph)

## Everyone gets a rune of their own class, so the glyph only remembers which one of the list.
var pick: int = 0
var _mesh: MeshInstance3D


func _ready() -> void:
	super._ready()
	host_only = true
	Net.things.register(self, &"hungry_glyph")
	touch_radius = 1.3
	_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.9
	cyl.height = 0.08
	_mesh.mesh = cyl
	var c: ClassCombat = get_player().combat if get_player() != null else null
	var rune: StringName = c.rune_types[pick % c.rune_types.size()] if c != null else &""
	var color := c.rune_color(rune) if c != null else Color.WHITE
	_mesh.material_override = Greybox.material(Color(color, 1.0), 2.5)
	_mesh.position.y = 0.1
	add_child(_mesh)
	Greybox.label(self, c.rune_display_name(rune) if c != null else "", Vector3(0, 0.9, 0), 32)


func _process(delta: float) -> void:
	super._process(delta)
	_mesh.rotation.y += delta * 2.0


func on_touch(p: Player) -> void:
	p.gain_rune(pick)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.9, 0.8, 1.0), 1.5)
	taken.emit(self)
	queue_free()


func net_info() -> Dictionary:
	return {"pick": pick}


func apply_net_info(_info: Dictionary) -> void:
	pass
