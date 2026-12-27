class_name ElectrifiedPuddle
extends Node3D
## The Stormcaller's Weave bonus: a shocking puddle on the ground.

var combat: StormcallerCombat
var ability: AbilityData
var radius: float = 4.0
var damage_per_tick: float = 30.0
var tick_seconds: float = 1.0
var duration: float = 8.0
var _tick: float = 0.0
var _mat: StandardMaterial3D
var _mark: ZoneMark
var _told_friends: bool = false


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.04
	mi.mesh = cyl
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.4, 0.7, 1.0, 0.5)
	mi.material_override = _mat
	mi.position.y = 0.07
	add_child(mi)
	_mark = ZoneMark.make(AbilityZone.circle(radius, AbilityZone.Anchor.SELF), &"lightning", Color(0.75, 0.88, 1.0), ZoneMark.Mode.LIVE)
	add_child(_mark)


## Flat distance from the centre: true when a point stands inside (Grounded combo).
func contains(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= radius


func _process(delta: float) -> void:
	if not _told_friends:
		_told_friends = true
		ZoneMark.tell_friends(self, _mark.zone, &"lightning", _mark.color, &"", global_position, duration)
	duration -= delta
	_tick -= delta
	_mat.albedo_color = Color(0.4, 0.7, 1.0, 0.22 + 0.08 * sin(Game.time * 1000.0 / 60.0))
	if _tick <= 0.0:
		_tick = tick_seconds
		if combat != null and is_instance_valid(combat):
			for e in combat.player.targeting.alive_enemies():
				var d := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length()
				if d <= radius:
					Fx.lightning(get_parent(), global_position + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)), e.center(), Color(0.7, 0.9, 1.0), 0.05)
					combat.deal_damage(e, damage_per_tick, &"lightning", null, "Electrified Water")
	if duration <= 0.0:
		queue_free()
