extends Enemy
## The Bell Warden owns Ring Street. Lose sight of the party and return to the road.
const ROAD := 41.0
const STREET_Y := -14.0
const LEASH := 15.0
const BASE = preload("res://data/dungeons/salt_court/lockkeeper/drowned_brute.tres")
var angle := 255.0
var unseen := 0.0
var exposed := 0.0

func waypoint() -> Vector3:
	return LayoutKit.on_ring(Vector3.ZERO, ROAD, angle, STREET_Y)

func prepare() -> void:
	data = BASE.duplicate() as EnemyData
	data.display_name = "The Bell Warden"
	data.body_height = 4.2
	data.body_radius = 1.1
	data.max_health = 180000.
	data.aggro_radius = 18.
	data.move_speed = 5.0
	data.attack_range = 3.6
	data.attack_damage = 2450.
	data.attack_interval = 2.1
	data.special = &"cleave"
	data.special_name = "Break the Line"
	data.special_damage = 7800.
	data.special_radius = 8.
	data.special_angle = 110.
	data.special_interval = 8.
	data.special_cast_time = 1.8
	display_name = data.display_name
	max_health = data.max_health * Game.enemy_health_scale() * Game.affix_scale(&"trash_health")
	body_height = data.body_height
	body_radius = data.body_radius
	body_color = data.body_color
	position = waypoint() + Vector3.UP * .1

func _ready() -> void:
	super._ready()
	var light := OmniLight3D.new()
	light.position.y = 3.8
	light.light_color = Color("ffa650")
	light.omni_range = 9.
	light.light_energy = 2.4
	add_child(light)

func _cone_hit(t: Telegraph) -> void:
	super._cone_hit(t)
	exposed = 2.5
	Game.announce("The Warden drops his guard. Strike now!", Color("ffcd85"))

func incoming_damage_multiplier(hit: HitInfo) -> float:
	var base := super.incoming_damage_multiplier(hit)
	if exposed > 0.: return base * 1.5
	if hit.source is Node3D:
		var offset := (hit.source as Node3D).global_position - global_position
		if forward().dot(offset.slide(Vector3.UP).normalized()) < -.45:
			return base * .8
	return base * .12

func _process(delta: float) -> void:
	if get_parent().run.flooded:
		hide()
		collision_layer = 0
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	super._process(delta)
	if is_dead or is_puppet(): return
	exposed = maxf(0., exposed - delta)
	if not in_combat:
		unseen = 0.
		return
	var seen := false
	for m in party_members():
		if m.global_position.distance_to(global_position) < 22. and sees(m):
			seen = true
			break
	unseen = 0. if seen else unseen + delta
	var radius := Vector2(global_position.x, global_position.z).length()
	if unseen >= 3. or absf(radius - ROAD) > LEASH or absf(global_position.y - STREET_Y) > 4.:
		exposed = 0.
		go_home()

func desired_velocity() -> Vector3:
	if in_combat or is_going_home() or is_dead or is_casting() or auras.has(&"stunned"):
		return super.desired_velocity()
	if global_position.distance_to(waypoint()) < 1.5:
		spawn_position = global_position
		angle = fposmod(angle + 15., 360.)
	face_toward(waypoint())
	return _straight_to(waypoint()) * 2.9
