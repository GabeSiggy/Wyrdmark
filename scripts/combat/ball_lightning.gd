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
var _visual := Node3D.new()
var _launch_age := 0.0
## The ground under it, for the ring that shows its reach (combat look spec CL1).
var floor_y: float = 0.0
var _mark: ZoneMark


func _ready() -> void:
	_tick = tick_seconds
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.105
	sphere.height = 0.21
	mi.mesh = sphere
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = Color(1.2,1.6,2.0)
	mi.material_override = core
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	_visual.add_child(mi)
	var shell := MeshInstance3D.new()
	var glass := SphereMesh.new()
	glass.radius = 0.39
	glass.height = 0.78
	shell.mesh = glass
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/combat/storm_orb.gdshader")
	shell.material_override = mat
	_visual.add_child(shell)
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
	# Offset only the picture. The zone, movement and zap origin stay authoritative.
	if _launch_age<0.30:
		_launch_age += delta
		_visual.transform = Transform3D.IDENTITY
		if combat!=null and is_instance_valid(combat.player) and combat.player.first_person:
			var view := combat.player.eye_weapon
			if view!=null and view.storm!=null and view.free_arm.visible:
				var u := smoothstep(0.04,0.30,_launch_age)
				var palm := preload("res://scripts/player/hand_arcs.gd").palm_point(view.free_arm)
				_visual.position = to_local(palm)*(1.0-u)
				_visual.scale = Vector3.ONE*lerpf(0.034,1.0,u)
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
