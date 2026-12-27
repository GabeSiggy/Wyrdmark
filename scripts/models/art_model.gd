class_name ArtModel
extends RiggedBossModel
## A finished model from an art slot. It is made at its real size in metres, stands on y = 0 and looks
## towards -Z. Its animations are found by name: idle, walk, swing, death, stunned, and for each attack
## <attack>_windup (stretched to the length of the cast, then held) and <attack>_hit. An animation that
## isn't there is skipped, so a model works with only an idle.
## A shape key called "scream" (0 to 1) follows how far a high singer has got into your head.

var scream: float = 0.0
var _screaming: Array[Array] = []


func open(path: String, coat: Color) -> ArtModel:
	var scene := (load(path) as PackedScene).instantiate() as Node3D
	add_child(scene)
	player = scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		scene.add_child(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body_material = CharacterModel.mat(coat)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		top = maxf(top, (piece.transform * piece.get_aabb()).end.y)
		var key := piece.find_blend_shape_by_name(&"scream")
		if key >= 0:
			_screaming.append([piece, key])
	for id: StringName in [&"idle", &"walk"]:
		if player.has_animation(id):
			player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	return self


func _process(delta: float) -> void:
	for s: Array in _screaming:
		(s[0] as MeshInstance3D).set_blend_shape_value(s[1], scream)
	if _busy and not _hold and not player.is_playing():
		_busy = false
		current_pose = &"rest"
	if not _busy and not _fallen:
		var v := (host as CharacterBody3D).velocity if host is CharacterBody3D else Vector3.ZERO
		var clip: StringName = &"walk" if Vector2(v.x, v.z).length() > 0.4 and player.has_animation(&"walk") else &"idle"
		if player.has_animation(clip):
			player.play(clip, 0.25)
	player.advance(delta)


func _act(id: StringName, seconds: float = 0.0, hold: bool = false, blend: float = 0.08) -> void:
	if player.has_animation(id):
		super._act(id, seconds, hold, blend)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var clip: String = info.get("clip", String(id).trim_prefix("windup_").trim_prefix("sweep_"))
	var seconds: float = info.get("seconds", 0.0)
	match id:
		&"melee_swing":
			melee_swing()
		&"cancel", &"hush":
			cancel_tells()
		&"dragged":
			_act(&"stunned", 0.0, true)
			get_tree().create_timer(seconds).timeout.connect(cancel_tells)
		_:
			if seconds > 0.0:
				_act(StringName(clip + "_windup"), seconds, true)
			else:
				_busy = false
				_act(StringName(clip + "_hit"))
	return true


func hush() -> void:
	cancel_tells()


## Colours every material with this name, such as the townsfolk's eyes and lanterns when they turn.
func tint(material_name: String, color: Color) -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for i in piece.mesh.get_surface_count():
			var worn := piece.get_active_material(i) as BaseMaterial3D
			if worn == null or worn.resource_name != material_name:
				continue
			var own := worn.duplicate() as BaseMaterial3D
			own.albedo_color = color
			own.emission_enabled = true
			own.emission = color
			piece.set_surface_override_material(i, own)


func fall_down() -> float:
	if not player.has_animation(&"death"):
		return 0.0
	_act(&"death", 0.0, true, 0.1)
	_fallen = true
	return player.get_animation(&"death").length + LIE_STILL
