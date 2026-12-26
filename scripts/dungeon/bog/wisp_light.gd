class_name WispLight
extends Node3D
## The look of a small light in the bog: a glowing heart, a soft halo that fog can't swallow, and a lamp.
## False wisps, true wisps and carried lanterns all use it. A true light is warm and has a ring around it,
## so nobody has to tell the two apart by colour alone.

var _heart: MeshInstance3D
var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _age: float = randf() * 10.0


## `ring` above 0 draws the edge of the clear air on the ground.
static func make(parent: Node3D, at: Vector3, color: Color, ring: float = 0.0, warm: bool = true) -> WispLight:
	var w := WispLight.new()
	parent.add_child(w)
	w.position = at
	w._heart = MeshInstance3D.new()
	w._heart.mesh = CharacterModel.ball(0.16)
	w._heart.material_override = Greybox.material(color.lightened(0.3), 4.0)
	w._heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(w._heart)
	w._halo = Fx.puff(w, Vector3.ZERO, 1.5, Color(color, 0.55))
	(w._halo.material_override as BaseMaterial3D).disable_fog = true
	if warm:
		var band := MeshInstance3D.new()
		band.mesh = CharacterModel.ring(0.34, 0.4)
		band.material_override = Greybox.material(color, 3.0)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(band)
	if ring > 0.0:
		var edge := MeshInstance3D.new()
		edge.mesh = CharacterModel.ring(ring - 0.08, ring)
		edge.scale.y = 0.1
		edge.position.y = 0.15 - at.y
		edge.material_override = Greybox.material(color, 1.2)
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(edge)
	w._lamp = OmniLight3D.new()
	w._lamp.light_color = color
	w._lamp.light_energy = 1.6
	w._lamp.omni_range = 8.0
	w.add_child(w._lamp)
	return w


func _process(delta: float) -> void:
	_age += delta
	_lamp.light_energy = 1.6 + sin(_age * 7.0) * 0.2 + sin(_age * 2.3) * 0.25
	_heart.position.y = sin(_age * 1.9) * 0.12
	_halo.position.y = _heart.position.y
