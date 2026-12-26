class_name BallLightning
extends Node3D
## The Stormcaller's Ball Lightning: a slow orb that drifts toward its target and zaps
## every Soaked enemy near it once a second. Inside a Downpour it zaps every enemy in the
## rain, Soaked or not (Storm cell combo). Numbers come from the ability file and loadout tuning.

var combat: StormcallerCombat
var ability: AbilityData
var target: EnemyBase
var speed: float = 2.0
var radius: float = 6.0
var damage_per_tick: float = 200.0
var tick_seconds: float = 1.0
var duration: float = 8.0
var _tick: float = 0.0
var _mat: StandardMaterial3D
## The ground under it, for the ring that shows its reach (combat look spec CL1).
var floor_y: float = 0.0
var _mark: ZoneMark


func _ready() -> void:
	_tick = tick_seconds
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.45
	sphere.height = 0.9
	mi.mesh = sphere
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Fx.LIGHTNING_COLOR
	mi.material_override = _mat
	add_child(mi)
	_mark = ZoneMark.make(AbilityZone.circle(radius, AbilityZone.Anchor.SELF), &"lightning", Fx.LIGHTNING_COLOR, ZoneMark.Mode.LIVE)
	# The orb pulses in size, its reach doesn't.
	_mark.top_level = true
	add_child(_mark)


func _process(delta: float) -> void:
	duration -= delta
	if target != null and is_instance_valid(target) and not target.is_dead:
		var to := target.center() - global_position
		if to.length() > 1.0:
			global_position += to.normalized() * minf(speed * delta, to.length() - 1.0)
	_mark.global_position = Vector3(global_position.x, floor_y, global_position.z)
	var pulse := 0.85 + 0.15 * sin(Game.time * 12.0)
	scale = Vector3.ONE * pulse
	_tick -= delta
	if _tick <= 0.0:
		_tick += tick_seconds
		_zap()
	if duration <= 0.0:
		queue_free()


## Who the orb would zap now: Soaked fighting enemies in reach, or everyone in the rain.
func zap_targets() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	if combat == null or not is_instance_valid(combat):
		return list
	var rain := combat.downpour_at(global_position)
	if rain != null:
		return combat.enemies_within(rain.global_position, rain.radius)
	for e in combat.enemies_within(global_position, radius):
		if e.is_soaked() and e.can_take_arcs():
			list.append(e)
	return list


func _zap() -> void:
	var rain := combat != null and is_instance_valid(combat) and combat.downpour_at(global_position) != null
	for e in zap_targets():
		Fx.lightning(get_parent(), global_position, e.center(), Fx.LIGHTNING_COLOR, 0.08)
		combat.deal_damage(e, damage_per_tick, &"lightning", ability, "Storm cell" if rain else "Ball Lightning")
