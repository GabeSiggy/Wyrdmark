class_name GroundZone
extends Node3D
## A circle on the ground that does something every few seconds for a while:
## the Barrow Knight's Rot Field, the Ogham Seer's Ogham Stones and Grove Circle.
## The class that makes it passes `on_pulse`, which is called with this zone.

signal ended(zone: GroundZone)

var radius: float = 6.0
var duration: float = 10.0
var pulse_seconds: float = 1.0
var color: Color = Color(0.5, 1.0, 0.6)
## Runes read into it (Ogham Stone) or any other note the owner wants to keep.
var runes: Array[StringName] = []
var on_pulse: Callable
## The zone moves with this node when set: you (Walking Grove) or an enemy (Hanging Storm).
var follow: Node3D = null
## Asked for a new node when `follow` dies or is gone. Without it (or with null) the zone ends.
var on_lost: Callable
## A dark cloud floating over the middle (Hanging Storm).
var has_cloud: bool = false
## A standing stone in the middle (Ogham Stone) instead of only a flat circle.
var has_stone: bool = false

## True when this zone was made to follow something (a freed `follow` can't tell us).
var follows: bool = false
var time_left: float = 0.0
var _pulse_timer: float = 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	time_left = duration
	_pulse_timer = pulse_seconds
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.12
	torus.outer_radius = radius
	ring.mesh = torus
	ring.scale = Vector3(1, 0.15, 1)
	ring.position.y = 0.08
	ring.material_override = Greybox.material(color, 1.5)
	add_child(ring)
	var fill := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.03
	fill.mesh = cyl
	fill.position.y = 0.05
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(color, 0.18)
	fill.material_override = _mat
	add_child(fill)
	if has_cloud:
		_build_cloud()
	if has_stone:
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.6, 2.2, 0.45)
		stone.mesh = box
		stone.position.y = 1.1
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.5, 0.52, 0.5)
		stone.material_override = sm
		add_child(stone)
		# Ogham notches glowing up one edge, one colour per rune.
		for i in runes.size():
			var notch := MeshInstance3D.new()
			var nb := BoxMesh.new()
			nb.size = Vector3(0.35, 0.08, 0.5)
			notch.mesh = nb
			notch.position = Vector3(0.2, 0.7 + i * 0.45, 0)
			notch.material_override = Greybox.material(OghamSeerCombat.RUNE_COLORS.get(runes[i], color), 2.5)
			add_child(notch)


## Flat distance from the centre: true when a point stands inside.
func contains(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= radius


func _build_cloud() -> void:
	for i in 5:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.3 if i == 0 else 0.9
		sphere.height = sphere.radius * 1.2
		sphere.radial_segments = 12
		sphere.rings = 6
		puff.mesh = sphere
		var angle := TAU * i / 4.0
		puff.position = Vector3(0, 5.0, 0) + (Vector3(cos(angle), 0.0, sin(angle)) * 1.3 if i > 0 else Vector3.ZERO)
		puff.material_override = Greybox.material(Color(0.28, 0.3, 0.4))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)


static func _is_gone(n: Variant) -> bool:
	return not is_instance_valid(n) or (n as Node).get(&"is_dead") == true


func _process(delta: float) -> void:
	if follows:
		if _is_gone(follow):
			follow = on_lost.call() if on_lost.is_valid() else null
			if follow == null:
				end()
				return
		global_position = follow.global_position
	time_left -= delta
	_pulse_timer -= delta
	_mat.albedo_color = Color(color, 0.12 + 0.08 * sin(Game.time * 4.0))
	if _pulse_timer <= 0.0:
		_pulse_timer += pulse_seconds
		if on_pulse.is_valid():
			on_pulse.call(self)
	if time_left <= 0.0:
		end()


## Ends early (a newer Ogham Stone replaced it) or on time.
func end() -> void:
	if is_queued_for_deletion():
		return
	ended.emit(self)
	queue_free()
