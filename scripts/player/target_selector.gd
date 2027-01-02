class_name TargetSelector
extends Node
## Reticle aiming. Test bots can supply an explicit aim without a camera.
const MAX_RANGE := 45.0
## How far from the screen centre (in degrees) the reticle still "sees" an enemy.
const RETICLE_ANGLE := 4.0

var current_target: EnemyBase = null
var reticle_target: EnemyBase = null
var player: Player


func _ready() -> void:
	player = get_parent() as Player


func mode_name() -> String:
	return "aim with the crosshair"


func _process(_delta: float) -> void:
	if current_target != null and (not is_instance_valid(current_target) or current_target.is_dead):
		set_target(null)
	# Wispmire fog (W1): a locked enemy that drifts out of sight is dropped. [Guess, A75]
	if current_target != null and not can_see(current_target):
		set_target(null)
	var found := _find_reticle_target()
	if found != reticle_target:
		if reticle_target != null and is_instance_valid(reticle_target):
			reticle_target.set_reticle_hover(false)
		reticle_target = found
		if reticle_target != null:
			reticle_target.set_reticle_hover(true)


func alive_enemies() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and e.visible:
			list.append(e)
	return list


## Fog (Wispmire spec W1, W2): in a bog level you can only lock enemies inside your sight range,
## unless you stand in a clear patch. Outside the bog every enemy counts as seen.
func can_see(e: EnemyBase) -> bool:
	var bog := BogController.active(get_tree())
	if bog == null or player == null:
		return true
	# A glamoured enemy passes for a friend until something makes it flicker, and Old Lanthorn hides.
	if e.auras.has(&"snuffed") or (e.auras.has(&"glamoured") and not e.auras.has(&"flickering")):
		return false
	return BogRules.can_lock(player.global_position.distance_to(e.global_position), bog.my_sight(player), false)


func _find_reticle_target() -> EnemyBase:
	if player == null or player.camera == null:
		return null
	var cam := player.camera
	var origin := cam.global_position
	var fwd := -cam.global_basis.z
	var best: EnemyBase = null
	var best_angle := RETICLE_ANGLE
	for e in alive_enemies():
		var to := e.center() - origin
		if player.global_position.distance_to(e.global_position) > MAX_RANGE or not can_see(e):
			continue
		# The camera sits behind the character. Never select a foe behind their back.
		if (e.global_position - player.global_position).dot(player.facing()) < -e.body_radius:
			continue
		var ang := rad_to_deg(fwd.angle_to(to.normalized()))
		# Allow a wider angle for big or close enemies.
		var size_allow := rad_to_deg(atan2(e.body_radius + 0.3, to.length()))
		if ang <= best_angle + size_allow and (best == null or ang < best_angle) and e.can_tab_to() and e.sees(player):
			if player.first_person and not _clear_eye_ray(origin, fwd, e):
				continue
			best = e
			best_angle = ang
	if best == null and player.basic._can_rehearse(player):
		return _lower_body_contact(origin, fwd)
	return best


## FP9. At sword distance the chest can be above the entire view.
## Require a direct, unobstructed line through the lower body, without aim assist.
func _lower_body_contact(origin: Vector3, forward: Vector3) -> EnemyBase:
	var horizontal := forward.slide(Vector3.UP)
	if horizontal.length_squared() < 0.0001:
		return null
	var reach := float(player.basic.CONFIG.get_meta(player.class_id).reach)
	var nearest := INF
	var candidate: EnemyBase
	for enemy in alive_enemies():
		if player.global_position.distance_to(enemy.global_position) > reach + enemy.body_radius:
			continue
		var offset := enemy.global_position - origin
		var depth := offset.dot(horizontal) / horizontal.length_squared()
		if depth <= 0.0 or depth >= nearest:
			continue
		var point := origin + forward * depth
		if point.y <= enemy.global_position.y or point.y >= enemy.center().y:
			continue
		if (point - enemy.global_position).slide(Vector3.UP).length() > enemy.body_radius:
			continue
		if not enemy.can_tab_to() or not can_see(enemy) or not enemy.sees(player):
			continue
		var ray := PhysicsRayQueryParameters3D.create(origin, point, EnemyBase.LAYER_WORLD, enemy.solid)
		if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			nearest = depth
			candidate = enemy
	return candidate


## AX1: the enemy can see our head even when the reticle is on a parapet.
## Keep the existing aim tolerance, but test the aimed height on the target.
func _clear_eye_ray(origin: Vector3, forward: Vector3, enemy: EnemyBase) -> bool:
	var depth := (enemy.center() - origin).dot(forward)
	if depth <= 0.0:
		return false
	var point := origin + forward * depth
	var offset := point - enemy.global_position
	var side := Vector3(offset.x, 0, offset.z).limit_length(enemy.body_radius)
	point = enemy.global_position + side + Vector3.UP * clampf(offset.y, 0.05, enemy.body_height)
	var ray := PhysicsRayQueryParameters3D.create(origin, point, EnemyBase.LAYER_WORLD, enemy.solid)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Sample on fire, not just once per rendered frame.
func aimed_enemy() -> EnemyBase:
	return _find_reticle_target()


func resolve_enemy() -> EnemyBase:
	if SaveFile.is_test_run() and is_instance_valid(current_target) and not current_target.is_dead:
		return current_target
	return aimed_enemy()


func set_target(e: EnemyBase) -> void:
	if current_target != null and is_instance_valid(current_target):
		current_target.set_targeted(false)
	current_target = e
	if current_target != null:
		current_target.set_targeted(true)


func clear_target() -> void:
	set_target(null)


## Direct selection for automated scenarios without a camera operator.
func tab_target() -> void:
	if not SaveFile.is_test_run():
		return
	var candidates: Array[EnemyBase] = []
	var fwd := player.facing()
	for e in alive_enemies():
		if not e.can_tab_to():
			continue
		var to := e.global_position - player.global_position
		to.y = 0.0
		if to.length() > MAX_RANGE or not can_see(e):
			continue
		if to.length() > 2.0 and fwd.dot(to.normalized()) < 0.0:
			continue
		candidates.append(e)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a: EnemyBase, b: EnemyBase) -> bool:
		return player.global_position.distance_to(a.global_position) < player.global_position.distance_to(b.global_position))
	var idx := candidates.find(current_target)
	set_target(candidates[(idx + 1) % candidates.size()])



## Tests and bots can set this to place ground abilities without aiming the camera.
var ground_override: Variant = null


## Where a Ground ability lands: the ground under the reticle, pulled in to max range.
## If the reticle points at the sky, it lands max range ahead of you.
func ground_point(max_range: float) -> Vector3:
	if ground_override != null:
		return ground_override
	var from := player.global_position
	var point := from + player.facing() * minf(max_range, 8.0)
	var cam := player.camera
	if cam != null and cam.is_inside_tree():
		var origin := cam.global_position
		var dir := -cam.global_basis.z
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 200.0, EnemyBase.LAYER_WORLD)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			point = hit.position
		else:
			point = from + Vector3(dir.x, 0, dir.z).normalized() * max_range
	var flat := Vector3(point.x - from.x, 0, point.z - from.z)
	if flat.length() > max_range:
		flat = flat.normalized() * max_range
		point = Vector3(from.x + flat.x, point.y, from.z + flat.z)
	return point


## The first friendly unit or enemy on a straight line where you face (aimed shots such as
## Pebble Shot). The line is flat, `width` metres either side. Returns null when nothing is hit.
func first_on_line(range_m: float, width: float, include_allies: bool, include_enemies: bool) -> Node3D:
	var origin := player.global_position
	var fwd := player.facing()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: Node3D = null
	var best_along := INF
	var units: Array[Node3D] = []
	if include_enemies:
		for e in alive_enemies():
			units.append(e)
	if include_allies:
		for n in get_tree().get_nodes_in_group(&"allies"):
			var u := n as Node3D
			if u != null and u != player and u.visible:
				units.append(u)
	for u in units:
		var to := u.global_position - origin
		to.y = 0.0
		var along := to.dot(fwd)
		if along < 0.0 or along > range_m:
			continue
		var side := (to - fwd * along).length()
		var r: float = u.get(&"body_radius") if u.get(&"body_radius") != null else 0.5
		if side <= width + r and along < best_along:
			best = u
			best_along = along
	return best
