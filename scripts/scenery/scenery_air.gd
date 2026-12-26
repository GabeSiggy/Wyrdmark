class_name SceneryAir
extends WorldEnvironment
## A place's air. It also follows the "Extra scenery" setting: soft shade, bounced light, mirrors and
## thick air look good but are the dearest parts of the picture, so they go off with the grass (E6).


func _ready() -> void:
	Settings.changed.connect(_follow_settings)
	_follow_settings()


func _follow_settings() -> void:
	var rich: bool = Settings.data.extra_scenery
	environment.ssao_enabled = rich
	environment.ssil_enabled = rich
	environment.ssr_enabled = rich
	environment.volumetric_fog_enabled = rich
