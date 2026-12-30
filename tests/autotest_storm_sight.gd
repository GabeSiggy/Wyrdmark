extends "res://tests/autotest_action.gd"
## FP3. Test the cast through normal player aim, without providing a bot target.
var dummy: EnemyBase
var damage := 0

func run() -> void:
	await wait(1)
	p = Net.local_player()
	for enemy in p.targeting.alive_enemies():
		if enemy.display_name == "Lone Dummy":
			dummy = enemy
	check(p.first_person and dummy != null and p.class_id == &"stormcaller", "Stormcaller at eye level")
	p.combat.dealt_damage.connect(func(_hit: HitInfo, enemy: EnemyBase):
		if enemy == dummy:
			damage += 1)
	var level := get_tree().current_scene
	p.global_position = Vector3(-22, 0.05, 0)
	await wait(0.3)
	await _cast("flat", true)
	var wall := Scenery.block(level, Vector3(5, 3, 0.3), Vector3(-22, 1.5, -5))
	await _cast("full wall", false)
	wall.global_position.y = 0.04
	await _cast("chest behind parapet", false)
	await _cast("exposed head", true, 0.55)
	wall.global_position.y = -2.0
	await _cast("wall rises during cast", true, 0.0, wall)
	wall.queue_free()
	var step := Scenery.block(level, Vector3(4, 3, 3), Vector3(-22, 1.5, -10))
	dummy.global_position = Vector3(-22, 3.02, -10)
	dummy.spawn_position = dummy.global_position
	await wait(0.3)
	await _cast("uphill", true)
	step.global_position.z = 0
	dummy.global_position = Vector3(-22, 0.02, -10)
	dummy.spawn_position = dummy.global_position
	p.global_position = Vector3(-22, 3.05, 0)
	await wait(0.3)
	await _cast("downhill", true)
	print("Sight failures ", failed)
	get_tree().quit(1 if failed else 0)


func _cast(label: String, clear: bool, height: float = 0.0, rising_wall: StaticBody3D = null) -> void:
	var point := dummy.center() + Vector3.UP * height
	var aim := point - p.camera.global_position
	p.camera_yaw = atan2(-aim.x, -aim.z)
	p.camera_pitch = asin(aim.normalized().y)
	await wait(0.4)
	var origin := p.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin, point, EnemyBase.LAYER_WORLD)
	var visible := p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var selected := p.targeting.aimed_enemy() == dummy
	var before := damage
	var started := p.combat.try_use(p.combat.slot_of(&"lightning_bolt"))
	await wait(0.25)
	if rising_wall:
		rising_wall.global_position.y = 1.5
	await wait(2.95)
	print("SIGHT ", label, " from ", origin, " to ", point, " clear ", visible, " selected ", selected, " started ", started, " damage events ", damage-before)
	var expected := 1 if clear and not rising_wall else 0
	check(visible == clear and selected == clear and started == clear and damage - before == expected, label)
