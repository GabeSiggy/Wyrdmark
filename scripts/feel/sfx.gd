class_name Sfx
extends RefCounted
## Plays the placeholder sounds in res://assets/sounds/ (game feel spec G3).
## Each sound is a one-shot 3D player that frees itself when done.

const DIR := "res://assets/sounds/%s.wav"


## Godot's loader keeps loaded resources cached, so calling these often is cheap.
static func tuning() -> FeelTuning:
	return load("res://data/tuning/feel_tuning.tres") as FeelTuning


static func stream(id: String) -> AudioStream:
	return load(DIR % id) as AudioStream if ResourceLoader.exists(DIR % id) else null


## Play `id` at a world position. Returns the player, or null if sound is off or missing.
static func play(parent: Node, id: String, at: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> AudioStreamPlayer3D:
	if parent == null or not parent.is_inside_tree() or not tuning().sound_enabled:
		return null
	var s := stream(id)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.unit_size = 12.0
	p.max_distance = 80.0
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	parent.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	return p


## The hit sound for a damage school.
static func hit_id(school: StringName) -> String:
	match school:
		&"lightning":
			return "hit_lightning"
		&"water":
			return "hit_water"
		&"shadow":
			return "hit_shadow"
		&"nature":
			return "hit_nature"
		&"stone", &"earth":
			return "hit_stone"
	return "hit_physical"


## The sound an ability makes when it fires, per class.
static func release_id(player_class: StringName) -> String:
	match player_class:
		&"barrow_knight":
			return "release_knight"
		&"ogham_seer":
			return "release_seer"
	return "release_storm"
