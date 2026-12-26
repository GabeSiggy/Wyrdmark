class_name BogController
extends Node
## Wispmire Hollow's bog rules in a level (spec "The bog", W1 to W5). It replaces Saltgrave's
## TideController here. Add one to a level; levels without one (Saltgrave, the Training Yard)
## behave exactly as before, because every caller checks `BogController.active()` for null.
##
## It answers: what ground is under a point, is that point Grounded, how far can a player standing
## somewhere see, and it thickens or thins the visible distance fog to match.

const TUNING_PATH := "res://data/dungeons/wispmire/bog.tres"

@export var tuning: BogTuning
## Ground under any point no GroundTag covers. The bog is peat unless a level says otherwise.
@export var default_ground: BogRules.Ground = BogRules.Ground.PEAT
## Fog outside every FogArea.
@export var default_fog: BogRules.Fog = BogRules.Fog.LIGHT
## The level's WorldEnvironment, so the visible fog can follow sight range. Optional.
var world_environment: WorldEnvironment

## Set by the boss fights (their status line carries it to friends). A snuffed or sunken arena caps
## how far anyone outside a clear patch sees, `fog_lifted` ends all fog, and `all_stone` turns every
## floor to stone (W8, W14).
var sight_cap: float = INF
var fog_lifted: bool = false
var all_stone: bool = false
## Buffs that make their carrier a walking clear patch.
const LIGHTS: Array[StringName] = [&"wisp_lantern", &"lantern_leash"]

var _shown_sight: float = -1.0
var _lamps: Dictionary = {}
var _seen_frame: int = -1
var _seen_sight: float = INF


func _ready() -> void:
	add_to_group(&"bog")
	if tuning == null:
		tuning = load(TUNING_PATH) as BogTuning


## The bog in this level, or null in levels without one.
static func active(tree: SceneTree) -> BogController:
	if tree == null:
		return null
	return tree.get_first_node_in_group(&"bog") as BogController


func is_hard() -> bool:
	return Game.mark >= 1


func ground_at(p: Vector3) -> BogRules.Ground:
	if all_stone:
		return BogRules.Ground.STONE
	# Ground laid during a fight covers what was there; the newest wins.
	var patches := get_tree().get_nodes_in_group(&"bog_patches")
	for i in range(patches.size() - 1, -1, -1):
		var patch := patches[i] as BogPatch
		if patch.contains(p):
			return patch.kind
	var kinds: Array[int] = []
	for n in get_tree().get_nodes_in_group(&"ground_tags"):
		var g := n as GroundTag
		if g != null and g.contains(p):
			kinds.append(g.kind)
	return BogRules.resolve_ground(kinds, default_ground)


## W3: standing on peat (or in a bog pool, which sits in peat) means Grounded.
func is_grounded(p: Vector3) -> bool:
	return BogRules.is_grounded(ground_at(p))


func fog_at(p: Vector3) -> BogRules.Fog:
	var thickest := -1
	for n in get_tree().get_nodes_in_group(&"fog_areas"):
		var v := n as FogArea
		if v != null and v.contains(p):
			thickest = maxi(thickest, v.level)
	return default_fog if thickest == -1 else thickest as BogRules.Fog


func in_clear_patch(p: Vector3) -> bool:
	for m in Party.alive(get_tree()):
		if carries_light(m) and Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() <= tuning.lantern_radius:
			return true
	for n in get_tree().get_nodes_in_group(&"clear_patches"):
		var c := n as ClearPatch
		if c != null and c.contains(p):
			return true
	return false


## W1 and W2: how far a player standing at `p` can see and lock targets. INF inside a clear patch.
func sight_from(p: Vector3) -> float:
	if fog_lifted or in_clear_patch(p):
		return INF
	return minf(BogRules.sight_range(fog_at(p), tuning, is_hard()), sight_cap)


static func carries_light(p: Player) -> bool:
	return LIGHTS.any(func(id: StringName) -> bool: return p.auras.has(id))


## How far this player sees, with what is on them: Dazzled blinds even in clear air, Lanternlight helps.
func sight_of(p: Player) -> float:
	var sight := sight_from(p.global_position)
	if p.auras.has(&"lanternlight"):
		sight += tuning.lanternlight_sight
	if p.auras.has(&"dazzled"):
		sight = minf(sight, tuning.dazzled_sight)
	return sight


## The same for your own character, worked out once a frame however many enemies ask.
func my_sight(p: Player) -> float:
	var frame := Engine.get_process_frames()
	if frame != _seen_frame:
		_seen_frame = frame
		_seen_sight = sight_of(p)
	return _seen_sight


## The nearest bog pool's edge, a step inside it, or Vector3.INF with none within `reach` metres.
func nearest_pool(p: Vector3, reach: float = 30.0) -> Vector3:
	var best := Vector3.INF
	var places: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group(&"ground_tags"):
		var g := n as GroundTag
		if g.kind == BogRules.Ground.POOL:
			var half := Vector3(maxf(g.size.x * 0.5 - 1.5, 0.0), 0, maxf(g.size.z * 0.5 - 1.5, 0.0))
			places.append(g.global_position + (p - g.global_position).clamp(-half, half))
	for n in get_tree().get_nodes_in_group(&"bog_patches"):
		if (n as BogPatch).kind == BogRules.Ground.POOL:
			places.append((n as BogPatch).middle())
	for at in places:
		at.y = p.y
		if at.distance_to(p) <= reach and (best == Vector3.INF or at.distance_to(p) < best.distance_to(p)):
			best = at
	return best


## The closest spot with this kind of floor, looking in eight directions. The point itself with none.
func nearest_ground(p: Vector3, kind: BogRules.Ground, reach: float = 14.0) -> Vector3:
	var d := 1.0
	while d <= reach:
		for i in 8:
			var at := p + Vector3(d, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
			if ground_at(at) == kind:
				return at
		d += 1.5
	return p


## Drags a player toward the nearest pool (false wisps, Drowning Wail). With no pool near, `fallback`.
func pull_to_pool(p: Player, metres: float, fallback: Vector3) -> void:
	var goal := nearest_pool(p.global_position)
	if goal == Vector3.INF:
		goal = fallback
	drag(p, goal, metres)


## Pulls a player `metres` toward a point, never past it.
static func drag(p: Player, goal: Vector3, metres: float) -> void:
	var to := goal - p.global_position
	to.y = 0.0
	var dist := minf(to.length(), metres)
	if dist < 0.5:
		return
	# A pull runs at 14 m/s and lets go one metre short.
	p.pull_toward(p.global_position + to.normalized() * (dist + 1.0), dist / 14.0 + 0.05)


## W4: extra seconds for a ground effect (Ogham Stone, Rot Field) placed at `p`.
func peat_bonus(p: Vector3, bonus: float) -> float:
	return BogRules.peat_bonus(ground_at(p), bonus)


## Shared helper for class code: extra seconds on peat, or 0 outside the bog.
static func root_bonus(tree: SceneTree, p: Vector3, which: StringName) -> float:
	var bog := active(tree)
	if bog == null:
		return 0.0
	match which:
		&"ogham_stone":
			return bog.peat_bonus(p, bog.tuning.ogham_stone_peat_bonus)
		&"rot_field":
			return bog.peat_bonus(p, bog.tuning.rot_field_peat_bonus)
	return 0.0


## A lamp over everyone who carries a light, on every machine: the buff reaches them all.
func _update_lamps() -> void:
	for m in Party.members(get_tree()):
		var lit := not m.is_dead and carries_light(m)
		var lamp: Variant = _lamps.get(m.get_instance_id())
		if lit and not is_instance_valid(lamp):
			_lamps[m.get_instance_id()] = WispLight.make(m, Vector3(0, 2.7, 0), WispmireScenery.TRUE_WISP, tuning.lantern_radius)
		elif not lit and is_instance_valid(lamp):
			(lamp as Node).queue_free()
			_lamps.erase(m.get_instance_id())


func _process(delta: float) -> void:
	_update_lamps()
	if world_environment == null or world_environment.environment == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	# Visible fog: thick at the edge of sight. In a clear patch you see out to 60m.
	var sight := minf(sight_of(player), 60.0)
	if _shown_sight < 0.0:
		_shown_sight = sight
	_shown_sight = move_toward(_shown_sight, sight, tuning.fog_blend_speed * delta)
	var env := world_environment.environment
	# Depth fog is measured from the camera, which sits a few metres behind the player.
	var cam := get_viewport().get_camera_3d()
	var cam_offset := cam.global_position.distance_to(player.global_position) if cam != null else 0.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = cam_offset + _shown_sight * 0.4
	env.fog_depth_end = cam_offset + _shown_sight + 3.0
	env.fog_depth_curve = 1.0
	env.fog_density = 1.0
