class_name CinderCrawler
extends EnemyBase
## Cinder folk that crawl to the Hollow Kiln to be burnt again (specs/glassmere/kiln.md HK8). They don't
## fight. The Kiln eats one that reaches it and heals. Where one dies, the leaves catch fire.

const FOLK := preload("res://data/enemies/cinder_folk.tres")
var kiln: HollowKiln
var speed: float = 2.0


static func make(p_kiln: HollowKiln, at: Vector3, hardness: float, p_speed: float) -> CinderCrawler:
	var c := CinderCrawler.new()
	c.kiln = p_kiln
	c.speed = p_speed
	c.display_name = "Cinder Folk"
	c.max_health = hardness * Game.enemy_health_scale()
	c.body_height = FOLK.body_height
	c.body_radius = FOLK.body_radius
	c.position = at
	return c


func _make_model() -> CharacterModel:
	return ForestModel.new().build(FOLK)


func desired_velocity() -> Vector3:
	if is_dead or not kiln.is_engaged:
		return Vector3.ZERO
	return (kiln.global_position - global_position).slide(Vector3.UP).normalized() * speed


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or not kiln.is_engaged:
		return
	face_toward(kiln.global_position)
	if kiln._flat(global_position, kiln.global_position) < kiln.body_radius + 1.0:
		kiln.eat(self)


func _die() -> void:
	kiln.leaves.light(global_position, 1.0)
	Fx.spray(get_parent(), center(), Color(1.0, 0.5, 0.15), 20, 5.0, false, 0.6)
	super._die()
