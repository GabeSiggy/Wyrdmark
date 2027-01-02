class_name GlassmereFights
extends Node
## The boss fights in the rough forest: five, and then the queen. It tells the screen whom you fight, and
## stands you up again after a death.

const STAND_UP_AFTER := 3.0
## Where you start and stand up again, from the middle of the room.
const DOORS: Dictionary[String, Vector3] = {"hart": Vector3(-13.0, 0, 15.0), "nessa": Vector3.ZERO, "orchard": Vector3.ZERO, "kiln": Vector3.ZERO, "widow": Vector3(-6.0, 0, 9.5)}
const ROOMS: Dictionary[String, String] = {"hart": "THE RUT", "nessa": "THE VANE", "orchard": "THE LAST ORCHARD", "kiln": "EMBER COURT", "widow": "UNDER THE LOOM", "queen": "THE MERE"}
const TIPS: Dictionary[String, Array] = {
	"hart": ["Step aside late: its walls grow where it ran", "Stand so that a wall is between you and it", "Keep a wall for every roar"],
	"nessa": ["Behind a stone, out of the wind, nothing of hers finds you", "When the iron feather shines, hit it: she falls", "Stay in the eye. Hit the feather to steer it"],
	"orchard": ["They cut where you stand. Keep the lines together", "Remember the lines. Cut a marked branch for a roof", "Watch where you lead them: the clock rings any time"],
	"kiln": ["Lead it into the leaves and let them burn under it", "Break both glowing vents, then run from its breath", "Burnt ground is safe. Leaves are not"],
	"widow": ["Step off the humming thread, or cut its knot", "Look up: dust falls where she will drop", "Stand where no thread creeps"],
	"queen": ["Time stops: remember where her blows hang, and the order", "Your pale copy shows where you will stand", "Hide behind fallen trees. Strike her foot"],
}

var w: Node3D
var hart: BriarHart
var nessa: NessaOfTheGale
var keeper: LastOrchardist
var kiln: HollowKiln
var widow: WidowUnderTheLoom
## Only once the lake is open.
var queen: StillQueen
var bosses: Dictionary[String, BossBase] = {}
var _down: float = 0.0
var _began: float = -1.0


func _init(forest: Node3D) -> void:
	w = forest


func _ready() -> void:
	hart = BriarHart.place(w, w.spot("hart"), w.ground_at)
	hart.rotation.y = PI
	nessa = NessaOfTheGale.place(w, w.spot("nessa"), w.ground_at)
	keeper = LastOrchardist.place(w, w.spot("orchard"), w.ground_at)
	kiln = HollowKiln.place(w, w.spot("kiln"), w.ground_at)
	widow = WidowUnderTheLoom.place(w, GlassmereDressing.CELLAR, w.clusters.d.cellar)
	_close_ways("nessa", nessa)
	_close_ways("orchard", keeper)
	_close_ways("kiln", kiln)
	bosses = {"hart": hart, "nessa": nessa, "orchard": keeper, "kiln": kiln, "widow": widow}
	for id in bosses:
		_watch(id)


func _watch(id: String) -> void:
	bosses[id].defeated.connect(func(_b: BossBase) -> void: _on_boss_down(id))
	bosses[id].engaged.connect(func() -> void: _began = Game.time)


## The lake is open: she waits under it (specs/glassmere/queen.md QA1).
func wake_queen() -> void:
	if queen != null:
		return
	queen = StillQueen.place(w.stage, Vector3(0, w.LAKE_FLOOR, 0))
	queen.dead_bosses = w.awakening.door.fallen
	queen.turn_over = w.turn_over
	queen.time_stopped.connect(func(on: bool) -> void:
		if w.falling != null:
			w.falling.mode = 1 if on else 2)
	bosses["queen"] = queen
	_watch("queen")


func _on_boss_down(id: String) -> void:
	var took := int(Game.time - _began)
	if id == "queen":
		Game.announce("She kneels, and time goes on. You beat her in %d:%02d." % [took / 60, took % 60], Color("ffb04a"))
		return
	Game.announce("%s falls after %d:%02d. Take the Hour." % [bosses[id].display_name, took / 60, took % 60], Color("ffb04a"))
	w.awakening.leave_hour(StringName(id), bosses[id].global_position)


## The ways into a room, which close while you fight: with leaves on the Vane, with gates in the
## orchard, with burning logs in Ember Court.
func _close_ways(id: String, boss: BossBase) -> void:
	var middle: Vector3 = w.spot(id)
	for way: Dictionary in w.ways:
		if not id in [way.from, way.to]:
			continue
		var gate := Vector3.INF
		for q: Array in way.points:
			var at := Vector3(q[0], q[2], q[1])
			if gate == Vector3.INF or absf(_flat(at, middle) - boss.arena_radius) < absf(_flat(gate, middle) - boss.arena_radius):
				gate = at
		var out := (gate - middle).slide(Vector3.UP).normalized()
		boss.door_centers.append(middle + out * (boss.arena_radius + 0.4))
		boss.door_widths.append(float(way.width) + 3.0)
		boss.door_turns.append(rad_to_deg(atan2(out.x, out.z)))


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------ what the screen asks (Hud.run)

func _fighting() -> String:
	for id in bosses:
		if bosses[id].is_engaged and not bosses[id].is_dead:
			return id
	return ""


func active_boss() -> EnemyBase:
	return bosses.get(_fighting())


func tracker_text() -> String:
	var id := _fighting()
	if id != "":
		var t := int(bosses[id].fight_time())
		return "%s  %d:%02d\n%s" % [ROOMS[id], t / 60, t % 60, TIPS[id][bosses[id].phase - 1]]
	return "GLASSMERE, rough trial\nBosses to fight: the Briar Hart in the Rut,\nNessa of the Gale on the Vane,\nthe Last Orchardist in the Last Orchard,\nthe Hollow Kiln in Ember Court,\nand one more, hidden under a house.\nAny three of them open the lake"


func _process(delta: float) -> void:
	if queen != null and not queen.is_engaged and not queen.is_dead and w.awakening.looking > 0.0:
		# Not while she still looks at you from the sky.
		queen.process_mode = Node.PROCESS_MODE_DISABLED
	elif queen != null and not queen.is_dead:
		queen.process_mode = Node.PROCESS_MODE_INHERIT
	# WU12: you may leave by the stairs. Then she weaves on, as if nothing had happened.
	if widow.is_engaged and not widow.is_dead and Party.members(get_tree()).all(func(m: Player) -> bool: return m.global_position.y > widow.home.y + 20.0):
		widow.reset_boss()
	_off_the_hill()
	if not Party.all_dead(Party.members(get_tree())):
		_down = 0.0
		return
	_down += delta
	if _down < STAND_UP_AFTER:
		return
	_down = 0.0
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var id := _fighting()
	if id != "":
		bosses[id].reset_boss()
		p.respawn_point = door(id)
	p.respawn()
	p.combat.reset_for_respawn()


## NG13: outside the fight a fall from the Vane or its ridges costs nothing, and nobody gets stuck there.
func _off_the_hill() -> void:
	if nessa.is_engaged or w.flip != null:
		return
	var middle: Vector3 = w.spot("nessa")
	for m in Party.alive(get_tree()):
		var at := m.global_position
		if m.flying or _flat(at, middle) > float(w.places["nessa"].radius) + 66.0 or at.y > middle.y - 4.0 or w.edge_at(at.x, at.z) < 2.5:
			continue
		var best := middle + (at - middle).slide(Vector3.UP).normalized() * 17.0
		for way: Dictionary in w.ways:
			for q: Array in way.points:
				var on := Vector3(q[0], q[2], q[1])
				if on.y > middle.y - 5.0 and _flat(on, at) < _flat(best, at):
					best = on
		m.global_position = Vector3(best.x, w.ground_at(best.x, best.z) + 0.4, best.z)
		m.velocity = Vector3.ZERO
		m.tell("The wind carries you back up.", Color(1.0, 0.85, 0.6))


## A moment of a fight, for --shots.
func pose_for_picture(moment: String) -> void:
	if moment in ["still", "palm", "trees"]:
		await _pose_queen(moment)
		return
	if moment in ["thread", "stitch"]:
		_pose_widow(moment)
		return
	if moment in ["fire", "vents"]:
		_pose_kiln(moment)
		return
	if moment in ["cuts", "midnight"]:
		_pose_keeper(moment)
		return
	if moment in ["gale", "ride", "eye"]:
		_pose_nessa(moment)
		return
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


func _pose_nessa(moment: String) -> void:
	nessa.engage()
	for id: StringName in [&"wind", &"gale", &"falcon", &"draft", &"pair"]:
		nessa.timers[id] = 9999.0
	nessa._swing_in = 9999.0
	match moment:
		"gale":
			nessa._wind_up_gale()
		"ride":
			nessa.health = nessa.max_health * 0.6
		"eye":
			nessa.health = nessa.max_health * 0.3


func _pose_keeper(moment: String) -> void:
	keeper.engage()
	for id: StringName in [&"cut", &"chime", &"graft", &"stolen"]:
		keeper.timers[id] = 9999.0
	keeper._swing_in = 9999.0
	var you := get_tree().get_first_node_in_group(&"player") as Player
	if moment == "midnight":
		keeper.timers[&"chime"] = 30.0
		keeper._pickers_sent = 2
		keeper.phase = 3
		keeper._steal_time()
		return
	keeper._hang(you.global_position, false)
	keeper._hang(you.global_position + Vector3(-5, 0, 2), true)
	keeper._hang(you.global_position + Vector3(-8, 0, 1), false)


func _pose_kiln(moment: String) -> void:
	kiln.engage()
	for id: StringName in [&"breath", &"bough", &"vents", &"run"]:
		kiln.timers[id] = 9999.0
	kiln._stomp_in = 9999.0
	if moment == "vents":
		kiln.phase = 2
		kiln._open_vents()
		return
	kiln.move_speed = 0.0
	var a := TAU * 1.5 / LeafFloor.DRIFTS
	kiln.global_position = kiln._height(kiln.arena_center + Vector3(cos(a), 0, sin(a)) * (kiln.f("drift_ring") - 2.0))
	kiln.leaves.light(kiln.global_position, 2.5)


func _pose_widow(moment: String) -> void:
	var you := get_tree().get_first_node_in_group(&"player") as Player
	you.global_position = widow.arena_center + Vector3(2.5, 0.2, 4)
	widow.engage()
	for id: StringName in [&"race", &"drop", &"lanes"]:
		widow.timers[id] = 9999.0
	widow._bite_in = 9999.0
	if moment == "stitch":
		widow.phase = 2
		widow._stitched = 1
		widow._climb(WidowUnderTheLoom.Doing.HANG)
		return
	for at: Array in [[Vector3(-7, 0, -3), Vector3(3, 0, 2)], [Vector3(6, 0, -6), Vector3(-2, 0, 4)]]:
		var ends := widow._across(widow.arena_center + at[0], widow.arena_center + at[1])
		widow._spin(ends[0], ends[1]).taut = false
	widow._pull_taut(you)


func _pose_queen(moment: String) -> void:
	if queen == null:
		w.awakening.open_at_once([&"hart", &"nessa", &"orchard"])
	queen.process_mode = Node.PROCESS_MODE_INHERIT
	if moment == "trees":
		queen.dead_bosses = [&"hart", &"nessa", &"orchard"]
		queen.engage()
		queen.cancel_cast()
		queen.health = queen.max_health * 0.3
		queen.phase = 2
		queen.doing = StillQueen.Doing.FIGHT
		return
	queen.engage()
	for id: StringName in queen.timers:
		queen.timers[id] = 9999.0
	queen.timers[&"still" if moment == "still" else &"palm"] = 0.0


## Just outside a boss's room. For the Vane that is on the ridge from Root Hall.
func door(id: String) -> Vector3:
	if id == "queen":
		# Between two boats, or on the other lake once the world has turned.
		return GlassmereFlip.LAND_AT + Vector3.UP * 0.3 if queen.stood else Vector3(13.9, w.LAKE_FLOOR + 0.4, 24.3)
	if id == "widow":
		# At the foot of the cellar stairs.
		return widow.arena_center + DOORS[id] + Vector3.UP * 0.3
	var at: Vector3 = w.spot(id) + DOORS[id]
	var boss: BossBase = bosses[id]
	if not boss.door_centers.is_empty():
		at = boss.door_centers[0]
		at += (at - boss.arena_center).slide(Vector3.UP).normalized() * 3.0
	return Vector3(at.x, w.ground_at(at.x, at.z) + 0.4, at.z)
