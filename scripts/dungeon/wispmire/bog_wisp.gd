class_name BogWisp
extends Node3D
## The lights along Wispmire's route (Wispmire spec "Wisps", W2 and W7). False ones are pale, drift near
## the pools and drag you in when you touch them. The true one is warm, has a ring and a soft chime,
## holds the fog back, and leads the safe way on. Each machine runs its own: they only touch your character.

var is_true: bool = false
## Points a true wisp leads along, or the one spot a false wisp drifts round.
var path: Array[Vector3] = []
var _next: int = 0
var _light: WispLight
var _dark: float = 0.0
var _age: float = randf() * 20.0


static func lead(parent: Node, points: Array[Vector3]) -> BogWisp:
	var w := BogWisp.new()
	w.is_true = true
	w.path = points
	w.position = points[0]
	parent.add_child(w)
	return w


static func lure(parent: Node, at: Vector3) -> BogWisp:
	var w := BogWisp.new()
	w.path = [at]
	w.position = at
	parent.add_child(w)
	return w


func _ready() -> void:
	add_to_group(&"bog_wisps")
	var bog := BogController.active(get_tree())
	if is_true:
		var patch := ClearPatch.new()
		patch.draw_ring = false
		add_child(patch)
		_light = WispLight.make(self, Vector3(0, 1.4, 0), WispmireScenery.TRUE_WISP, bog.tuning.clear_patch_radius)
	else:
		_light = WispLight.make(self, Vector3(0, 1.3, 0), WispmireScenery.WISP, 0.0, false)


func _process(delta: float) -> void:
	_age += delta
	var bog := BogController.active(get_tree())
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if bog == null or p == null:
		return
	if is_true:
		_lead_on(delta, bog.tuning, p)
	else:
		_drift(delta, bog, p)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Waits for you, then drifts to the next point.
func _lead_on(delta: float, t: BogTuning, p: Player) -> void:
	var goal := path[_next]
	if _flat(global_position, goal) > 0.1:
		global_position = global_position.move_toward(goal, t.wisp_speed * delta)
	elif _next + 1 < path.size() and _flat(p.global_position, global_position) <= t.wisp_lead_distance:
		_next += 1
		Sfx.play(get_parent(), "ui_slot", global_position + Vector3(0, 1.4, 0), -6.0)


func _drift(delta: float, bog: BogController, p: Player) -> void:
	_dark = maxf(_dark - delta, 0.0)
	_light.visible = _dark <= 0.0
	global_position = path[0] + Vector3(cos(_age * 0.5) * 2.5, 0, sin(_age * 0.37) * 2.5)
	if _dark > 0.0 or p.is_dead or _flat(p.global_position, global_position) > bog.tuning.wisp_touch_radius:
		return
	_dark = bog.tuning.wisp_dark_seconds
	Fx.burst(get_parent(), p.center(), WispmireScenery.WISP, 1.6)
	p.take_damage(bog.tuning.wisp_damage * Game.enemy_damage_scale(), &"nature", "False wisp")
	bog.pull_to_pool(p, bog.tuning.wisp_pull_metres, p.global_position + Vector3(0, 0, bog.tuning.wisp_pull_metres))
	p.tell("A false light! Follow only the warm one.", Color(1.0, 0.8, 0.6))
