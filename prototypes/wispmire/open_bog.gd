class_name OpenBog
extends BogController
## The bog's rules on a map without straight edges: the ground under you comes from the nearest way,
## and the fog is thick in the cuttings and under the bog (specs/wispmire-hollow/layout.md).

const GROUNDS := {"causeway": BogRules.Ground.STONE, "hall": BogRules.Ground.STONE, "togher": BogRules.Ground.STONE, "shallow": BogRules.Ground.POOL}

var marsh: Marsh


func ground_at(p: Vector3) -> BogRules.Ground:
	default_ground = GROUNDS.get(marsh.way_kind(p), BogRules.Ground.PEAT)
	return super.ground_at(p)


func fog_at(p: Vector3) -> BogRules.Fog:
	return BogRules.Fog.HEAVY if marsh.way_kind(p) in ["cut", "under"] else super.fog_at(p)


## With no pool near, the black water beside the path will do.
func nearest_pool(p: Vector3, reach: float = 30.0) -> Vector3:
	var pool := super.nearest_pool(p, reach)
	return pool if pool != Vector3.INF else marsh.nearest_deep(p, reach)


func _process(delta: float) -> void:
	super._process(delta)
	# Up on the tower you stand above the fog and see every light in the marsh.
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p != null and world_environment != null:
		var up := smoothstep(6.0, 12.0, p.global_position.y)
		world_environment.environment.fog_depth_end += up * 420.0
