class_name HungryGlyph
extends Interactable
## Morrigh's Hungry Glyph: step on it to gain a free rune on your Slate before she eats it.

signal taken(glyph: HungryGlyph)

var rune: StringName = &"spark"
var _mesh: MeshInstance3D


func _ready() -> void:
	super._ready()
	host_only = true
	touch_radius = 1.3
	_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.9
	cyl.height = 0.08
	_mesh.mesh = cyl
	var p := get_player()
	var color := p.combat.rune_color(rune) if p != null else Color.WHITE
	_mesh.material_override = Greybox.material(Color(color, 1.0), 2.5)
	_mesh.position.y = 0.1
	add_child(_mesh)
	Greybox.label(self, p.combat.rune_display_name(rune) if p != null else String(rune), Vector3(0, 0.9, 0), 32)


func _process(delta: float) -> void:
	super._process(delta)
	_mesh.rotation.y += delta * 2.0


func on_touch(p: Player) -> void:
	p.combat.slate.carve(rune)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.9, 0.8, 1.0), 1.5)
	Game.log_text("You take a Hungry Glyph: a free %s rune." % p.combat.rune_display_name(rune))
	taken.emit(self)
	queue_free()
