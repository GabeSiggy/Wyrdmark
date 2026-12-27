class_name RiggedTrashModel
extends TrashModel
## A trash enemy modelled and animated in Blender (models spec V15 to V17).
## The scene comes from EnemyData.rigged_model and is made by a script in tools/blender/.
##
## It must hold one mesh with the materials "Body" (tinted by the enemy's body colour, turns blue
## when Soaked), "Weapon" (glows during a wind-up), "Detail" and "Eyes", and the animations
## idle, run, windup, release, swing and death.

## Walking speed at which the run animation's feet don't slide, in metres per second.
const RUN_SPEED := 4.0
const BLEND := 0.14
## Seconds the body lies there before it is hidden.
const LIE_STILL := 0.9

## Enemies further from the camera than this aren't drawn or moved, in metres (V51). Fog and walls hide the
## change. Their shadows end sooner.
const SEEN := 85.0
const SHADOW_SEEN := 45.0

var player: AnimationPlayer
var _busy: bool = false
var _fallen: bool = false


func build(d: EnemyData) -> TrashModel:
	kind = d.id
	_special = d.special
	var body := d.rigged_model.instantiate() as Node3D
	add_child(body)
	player = body.find_child("AnimationPlayer") as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id: StringName in [&"idle", &"run"]:
		player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_own_materials(body.find_children("*", "MeshInstance3D")[0] as MeshInstance3D, d)
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		piece.visibility_range_end = SEEN if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else SHADOW_SEEN
	scale = Vector3.ONE * (d.body_height / d.model_height)
	player.play(&"idle")
	# A pack shouldn't breathe in step.
	player.seek(randf() * player.current_animation_length, true)
	return self


## Body and weapon change colour per enemy, so each enemy gets its own copy. The rest is shared.
func _own_materials(mesh: MeshInstance3D, d: EnemyData) -> void:
	for i in mesh.mesh.get_surface_count():
		var m := mesh.mesh.surface_get_material(i) as StandardMaterial3D
		match m.resource_name:
			"Body":
				body_material = m.duplicate()
				body_material.albedo_color = d.body_color
				mesh.set_surface_override_material(i, body_material)
			"Weapon":
				weapon_mat = m.duplicate()
				weapon_mat.emission = Color(1.0, 0.4, 0.2)
				mesh.set_surface_override_material(i, weapon_mat)


func _process(delta: float) -> void:
	if not _busy and not _fallen:
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_squared_to(global_position) > SEEN * SEEN:
			return
		var speed := 0.0
		if host is CharacterBody3D:
			var v := (host as CharacterBody3D).velocity
			speed = Vector2(v.x, v.z).length()
		if speed > 0.4:
			player.play(&"run", BLEND, clampf(speed / RUN_SPEED, 0.4, 2.2))
		else:
			player.play(&"idle", BLEND)
	elif _busy and not player.is_playing() and player.assigned_animation != &"windup":
		_busy = false
	player.advance(delta)


## Play once. `seconds` stretches the animation to fit, 0 keeps its own length.
func _act(id: StringName, seconds: float = 0.0, blend: float = 0.06) -> void:
	if _fallen:
		return
	_busy = true
	current_pose = id
	player.stop(true)
	player.play(id, blend, player.get_animation(id).length / seconds if seconds > 0.0 else 1.0)


## The arm is up after 80% of the cast and waits there, like every other wind-up (V5).
func windup_special(seconds: float) -> void:
	_act(&"windup", maxf(seconds * 0.8, 0.1), 0.1)
	_heat(seconds)


func release_special() -> void:
	_sound("hit_physical")
	_cool()
	_act(&"release", 0.0, 0.04)


func melee_swing() -> void:
	_act(&"swing")


func get_up() -> void:
	_fallen = false
	cancel_tells()


func cancel_tells() -> void:
	_cool()
	if not _fallen:
		_busy = false
		current_pose = &"rest"


func fall_down() -> float:
	_cool()
	_act(&"death", 0.0, 0.05)
	_fallen = true
	return player.get_animation(&"death").length + LIE_STILL
