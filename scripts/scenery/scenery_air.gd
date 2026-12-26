class_name SceneryAir
extends WorldEnvironment
## A place's air. It also follows the "Extra scenery" setting: soft shade, bounced light, mirrors and
## thick air look good but are the dearest parts of the picture, so they go off with the grass (E6).


func _ready() -> void:
	Settings.changed.connect(_follow_settings)
	_follow_settings()


## The clouds' clock (see common.gdshaderinc).
func _process(_delta: float) -> void:
	RenderingServer.global_shader_parameter_set(&"scenery_time", fmod(Time.get_ticks_msec() * 0.001, 3600.0))


func _follow_settings() -> void:
	var rich: bool = Settings.data.extra_scenery
	var g := Graphics.current()
	environment.ssao_enabled = rich and g.corner_shade
	environment.ssil_enabled = rich and g.bounced_light
	environment.ssr_enabled = rich and g.mirrors
	environment.volumetric_fog_enabled = rich and g.thick_air
