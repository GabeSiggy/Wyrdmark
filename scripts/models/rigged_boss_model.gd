class_name RiggedBossModel
extends CharacterModel
## A boss modelled and animated in Blender (models spec V23 to V26).
## Each boss has a script in tools/blender/ that makes assets/models/<boss>.glb, and a small script
## next to this one that says which animation goes with which tell.
##
## The scene holds one skeleton and the animations idle, a moving one, swing, death and one per tell.
## Materials are found by name. "Main" takes the boss's body colour and its Soaked tint.

const BLEND := 0.18
## Seconds the body lies there before it is hidden.
const LIE_STILL := 1.6
const EYE_GLOW := 3.0

var player: AnimationPlayer
var skeleton: Skeleton3D
## This boss's own copy of each material, by its name in Blender.
var mats: Dictionary[String, StandardMaterial3D] = {}
var _sway: SpringBoneSimulator3D
var _move_clip: StringName = &"walk"
## The speed at which the moving animation's feet don't slide, in metres per second.
var _move_speed: float = 2.0
var _busy: bool = false
var _hold: bool = false
var _fallen: bool = false
var _glow_tweens: Dictionary[String, Tween] = {}
var _last_position: Vector3


## `glows` is {material name: glow colour}. Those start dark, apart from "Eyes".
## `made_of` is the surface of the "Main" material (see Surfaces).
func _load(path: String, size: float, body: Color, glows: Dictionary[String, Color], made_of: String = "Cloth") -> void:
	var scene := (load(path) as PackedScene).instantiate() as Node3D
	add_child(scene)
	skeleton = scene.find_children("*", "Skeleton3D")[0] as Skeleton3D
	player = scene.find_child("AnimationPlayer") as AnimationPlayer
	# Moved by hand in _process, so a hit can freeze it (game feel spec G2).
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for i in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(i) as StandardMaterial3D
			var id := source.resource_name
			if not mats.has(id):
				mats[id] = source.duplicate() as StandardMaterial3D
				Surfaces.dress(mats[id], made_of if id == "Main" else "")
				if glows.has(id):
					mats[id].emission_enabled = true
					mats[id].emission = glows[id]
					mats[id].emission_energy_multiplier = EYE_GLOW if id == "Eyes" else 0.0
			piece.set_surface_override_material(i, mats[id])
	mats["Eyes"].albedo_color = Color.BLACK
	body_material = mats["Main"]
	body_material.albedo_color = body
	scale = Vector3.ONE * size
	for id: StringName in [&"idle", _move_clip]:
		player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	player.play(&"idle")


## A point that moves with a bone. `at` is where it is on the model at rest, before scaling.
func _bone_marker(id: StringName, bone: String, at: Vector3) -> void:
	var hook := BoneAttachment3D.new()
	hook.bone_name = bone
	skeleton.add_child(hook)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	marker(id, hook, rest.affine_inverse() * at)


func _process(delta: float) -> void:
	if not _fallen:
		if _busy and not _hold and not player.is_playing():
			_busy = false
			current_pose = &"rest"
		if not _busy:
			var speed := 0.0
			if host is CharacterBody3D:
				var v := (host as CharacterBody3D).velocity
				speed = Vector2(v.x, v.z).length()
			if speed > 0.4:
				player.play(_move_clip, BLEND, clampf(speed / _move_speed, 0.4, 2.0))
			else:
				player.play(&"idle", BLEND * 1.5)
	player.advance(delta)
	# A reset moves the boss across the room: don't whip the cloth after it.
	if _sway != null and is_inside_tree():
		if global_position.distance_to(_last_position) > 3.0:
			_sway.reset()
		_last_position = global_position


## Play one animation. `seconds` stretches it to fit, 0 keeps its own length.
## `hold` keeps the last pose until the next animation or cancel_tells().
func _act(id: StringName, seconds: float = 0.0, hold: bool = false, blend: float = 0.08) -> void:
	if _fallen:
		return
	_busy = true
	_hold = hold
	current_pose = id
	player.stop(true)
	player.play(id, blend, player.get_animation(id).length / seconds if seconds > 0.0 else 1.0)


## Change how brightly a material glows over some seconds.
func _glow(id: String, energy: float, seconds: float) -> void:
	if _glow_tweens.has(id) and _glow_tweens[id].is_valid():
		_glow_tweens[id].kill()
	if not is_inside_tree() or seconds <= 0.0:
		mats[id].emission_energy_multiplier = energy
		return
	_glow_tweens[id] = create_tween()
	_glow_tweens[id].tween_property(mats[id], "emission_energy_multiplier", energy, seconds)


## The place effects are added to: the room the boss stands in.
func _level() -> Node:
	return get_parent().get_parent() if get_parent() != null else null


func melee_swing() -> void:
	# An auto attack never hides a tell that players need to read (V24).
	if not _busy:
		_act(&"swing")


## Also gets a boss back on its feet, because a wipe or a reset ends here.
func cancel_tells() -> void:
	_fallen = false
	_busy = false
	_hold = false
	current_pose = &"rest"


func fall_down() -> float:
	_act(&"death", 0.0, false, 0.1)
	_fallen = true
	_glow("Eyes", 0.0, player.get_animation(&"death").length)
	return player.get_animation(&"death").length + LIE_STILL
