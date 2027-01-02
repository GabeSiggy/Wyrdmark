class_name OpenBog
extends BogController
## The bog's rules in the open swamp: what you stand on follows from how high the ground is, and you
## see as far as MarshNumbers says (specs/wispmire-hollow/layout.md).

var marsh: Marsh


func _ready() -> void:
	super._ready()
	tuning = tuning.duplicate()
	tuning.light_sight = Marsh.NUMBERS.sight


func ground_at(p: Vector3) -> BogRules.Ground:
	if Vector2(p.x, p.z).length() < 58.0:
		default_ground = BogRules.Ground.STONE
	else:
		default_ground = BogRules.Ground.POOL if marsh.is_wet(p.x, p.z) else BogRules.Ground.PEAT
	return super.ground_at(p)


## With no marked pool near, the swamp itself will do.
func nearest_pool(p: Vector3, reach: float = 30.0) -> Vector3:
	var pool := super.nearest_pool(p, reach)
	return pool if pool != Vector3.INF else nearest_ground(p, BogRules.Ground.POOL, reach)


func _process(delta: float) -> void:
	super._process(delta)
	# Up on the tower you stand above the fog and see every light in the swamp.
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p != null and world_environment != null:
		var up := smoothstep(6.0, 12.0, p.global_position.y)
		world_environment.environment.fog_depth_end += up * 420.0
