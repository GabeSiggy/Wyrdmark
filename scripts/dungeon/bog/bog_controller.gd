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

var _shown_sight: float = -1.0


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
	return Game.difficulty == &"hard"


func ground_at(p: Vector3) -> BogRules.Ground:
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
	for n in get_tree().get_nodes_in_group(&"clear_patches"):
		var c := n as ClearPatch
		if c != null and c.contains(p):
			return true
	return false


## W1 and W2: how far a player standing at `p` can see and lock targets. INF inside a clear patch.
func sight_from(p: Vector3) -> float:
	if in_clear_patch(p):
		return INF
	return BogRules.sight_range(fog_at(p), tuning, is_hard())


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


func _process(delta: float) -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	# Visible fog: thick at the edge of sight. In a clear patch you see out to 60m.
	var sight := minf(sight_from(player.global_position), 60.0)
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
