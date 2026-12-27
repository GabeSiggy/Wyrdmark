class_name Collector
extends Enemy
## One of Oran's men, carrying a weight to the scales (specs/salt-court, The Collector's Walk). He never
## fights back. Kill him before he gets there.

signal arrived(who: Collector)

var goal: Vector3


func _ready() -> void:
	super._ready()
	goal = global_position
	# A finished collector carries his own weight.
	if model is ArtModel:
		return
	var s := Sculpt.new(8)
	s.lathe([Vector2(0.34, 0.0), Vector2(0.4, 0.08), Vector2(0.4, 0.5), Vector2(0.24, 0.6), Vector2(0.1, 0.66)], Vector3(0, 1.0, 0.42), Color(0.55, 0.42, 0.2), 10)
	s.commit(self)


func _make_model() -> CharacterModel:
	var art := ArtSlot.person("collector", data.body_color)
	return art if art != null else super._make_model()


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_puppet():
		return
	face_toward(goal)
	if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 1.0:
		arrived.emit(self)
		_fade()


func desired_velocity() -> Vector3:
	if is_dead or auras.has(&"stunned"):
		return Vector3.ZERO
	var to := goal - global_position
	to.y = 0.0
	return to.normalized() * data.move_speed
