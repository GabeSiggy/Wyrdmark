class_name WalkMap
extends NavigationRegion3D
## Where enemies can walk in a level with corners, stairs and more than one floor (dungeon spec D57).
## Made once from the level's solid shapes. A level without one works as before: enemies walk
## straight at their target.
##   WalkMap.make(level_root)   after the level's floors and walls are in the tree

const GROUP := &"walk_map"
## Enemies are at most this wide (metres from the middle). They can't climb a step, only a lip this
## high, so a ramp must be entered at its foot and not from the side.
const BODY_RADIUS := 0.5
const LIP := 0.2
const STEEPEST := 38.0
## How finely heights are measured.
const GRAIN := 0.1
## A way that ends this close to someone reaches them: they may be in the air or on a crate.
const NEAR_ENOUGH := 3.0


## The height of the deepest floor. Anything well below it has fallen out of the level.
var lowest: float = INF
var _ask := NavigationPathQueryParameters3D.new()
var _answer := NavigationPathQueryResult3D.new()


static func make(level: Node3D) -> WalkMap:
	var map := WalkMap.new()
	# The engine gives up after 4,096 pieces of floor, which is less than a big city has. 0: never.
	map._ask.path_search_max_polygons = 0
	map.name = "WalkMap"
	map.add_to_group(GROUP)
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = EnemyBase.LAYER_WORLD
	mesh.agent_radius = BODY_RADIUS
	mesh.cell_height = GRAIN
	mesh.agent_max_climb = LIP
	mesh.agent_max_slope = STEEPEST
	var shapes := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, shapes, level)
	NavigationServer3D.bake_from_source_geometry_data(mesh, shapes)
	map.navigation_mesh = mesh
	for corner in mesh.get_vertices():
		map.lowest = minf(map.lowest, corner.y)
	NavigationServer3D.map_set_cell_height(level.get_world_3d().navigation_map, GRAIN)
	level.add_child(map)
	return map


## The level's map, or null.
static func of(node: Node) -> WalkMap:
	return node.get_tree().get_first_node_in_group(GROUP) as WalkMap


## Can someone walk from `from` to `goal` in at most `longest` metres? True while the map isn't read yet.
func can_walk(from: Vector3, goal: Vector3, longest: float) -> bool:
	var way := path(from, goal)
	if way.is_empty():
		return true
	var metres := 0.0
	for i in range(1, way.size()):
		metres += way[i - 1].distance_to(way[i])
	return metres <= longest and way[-1].distance_to(goal) <= NEAR_ENOUGH


## The corners to walk past to get to `goal`. Empty until the engine has read the map.
func path(from: Vector3, goal: Vector3) -> PackedVector3Array:
	var id := get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(id) == 0:
		return PackedVector3Array()
	_ask.map = id
	_ask.start_position = from
	_ask.target_position = goal
	NavigationServer3D.query_path(_ask, _answer)
	return _answer.path
