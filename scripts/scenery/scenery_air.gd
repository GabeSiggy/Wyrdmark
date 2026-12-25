class_name SceneryAir
extends WorldEnvironment
## A place's air. It also follows the "Extra scenery" setting: soft shading in corners looks good
## but is the dearest part of the picture, so it goes off with the grass and mist (E6).


func _ready() -> void:
	Settings.changed.connect(_follow_settings)
	_follow_settings()


func _follow_settings() -> void:
	environment.ssao_enabled = Settings.data.extra_scenery
