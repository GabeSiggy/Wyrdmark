class_name GlassmereFights
extends Node
## The boss fights that are built so far, in the rough forest. It tells the screen whom you fight, and
## stands you up again after a death. The other bosses still have an hourglass (awakening.gd).

const STAND_UP_AFTER := 3.0

var w: Node3D
var hart: BriarHart
var _down: float = 0.0
var _began: float = -1.0


func _init(forest: Node3D) -> void:
	w = forest


func _ready() -> void:
	hart = BriarHart.place(w, w.spot("hart"), w.ground_at)
	hart.rotation.y = PI
	hart.defeated.connect(_on_hart_down)
	hart.engaged.connect(func() -> void: _began = Game.time)


func _on_hart_down(_boss: BossBase) -> void:
	var took := int(Game.time - _began)
	Game.announce("The Briar Hart falls after %d:%02d. Take its Hour." % [took / 60, took % 60], Color("ffb04a"))
	w.awakening.leave_hour(&"hart", hart.global_position)


# ------------------------------------------------------------ what the screen asks (Hud.run)

func active_boss() -> EnemyBase:
	return hart if hart.is_engaged and not hart.is_dead else null


func tracker_text() -> String:
	if active_boss() != null:
		var t := int(hart.fight_time())
		return "THE RUT  %d:%02d\n%s" % [t / 60, t % 60, ["Step aside late: its walls grow where it ran", "Stand so that a wall is between you and it", "Keep a wall for every roar"][hart.phase - 1]]
	return "GLASSMERE, rough trial\nBosses to fight: the Briar Hart in the Rut"


func _process(delta: float) -> void:
	if not Party.all_dead(Party.members(get_tree())):
		_down = 0.0
		return
	_down += delta
	if _down < STAND_UP_AFTER:
		return
	_down = 0.0
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if hart.is_engaged:
		hart.reset_boss()
		p.respawn_point = door()
	p.respawn()
	p.combat.reset_for_respawn()


## A moment of the fight, for --shots.
func pose_for_picture(moment: String) -> void:
	hart.engage()
	for id: StringName in [&"charge", &"roar"]:
		hart.timers[id] = 9999.0
	hart._swing_in = 9999.0
	var middle := hart.arena_center
	match moment:
		"maze":
			hart._grow_maze(4)
			hart.global_position = middle + Vector3(-9, 0, -6)
			hart.face_toward(middle + Vector3(10, 0, 8))
			hart._wind_up_charge()
		"roar":
			hart.cancel_cast()
			hart._last_stand()
			hart.global_position = middle + Vector3(-4, 0, -4)
			hart.face_toward(middle + Vector3(8, 0, 8))
			hart._roar()
		"ambush":
			hart._hide_away()
			hart.left = 0.0


## Just outside the Rut, on the way in from the Thorn Walk.
func door() -> Vector3:
	var at: Vector3 = w.spot("hart") + Vector3(-13.0, 0, 15.0)
	return Vector3(at.x, w.ground_at(at.x, at.z) + 0.4, at.z)
