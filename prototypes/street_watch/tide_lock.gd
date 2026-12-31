extends RouteGate
## One ordered lock controls the three street arenas. DungeonRun already
## relays gates and their switches, including to a newly arriving party member.
const NAMES := ["Keel", "Bell", "Crown"]
const PLACES := ["southwest fish market", "northwest bell yards", "northeast dye court"]
const CLUE := "The Bell follows the Keel. The Crown hears both."
const GOLD := Color("e3b373")
const WATER := Color("77d7cc")
var city
var barriers: Array[Node3D] = []
var sleepers := {}
var entries := {}
var signs: Array[Label3D] = []

class Stone extends RouteSwitch:
	var index: int
	var lock
	var taken := false
	func _process(delta: float) -> void:
		if is_done or lock.is_open: return
		var near := false
		for m in Party.alive(get_tree()):
			if not m.flying and m.global_position.distance_to(global_position) < radius:
				near = true
				break
		if not near:
			taken = false
			progress = 0.
		elif not taken:
			progress += delta
			if progress >= seconds and Net.is_authority():
				taken = true
				if lock.done_count() == index:
					finish()
					return
		_label.text = title + "\n" + ("Out of order. Step away." if taken else ("Hold   %d%%" % mini(100, int(100 * progress / seconds)) if near else "Stand in the basin"))

func build(level, spots: Array) -> void:
	city = level
	gate_id = &"three_tides"
	needed = 3
	count_text = "%d of %d tide bells answered"
	open_text = "The tide chains fall. The Choir, Toll Yard and Shipyard are open."
	city.run.gates[String(gate_id)] = self
	opened.connect(_release)
	for id in SaltCourtRun.STREET_BOSSES:
		var room: BossRoom = city.rooms[id]
		entries[id] = city.run.entries[id]
		city.run.entries.erase(id)
		_sleep(room.boss)
		if room.boss is TheNine:
			for singer in room.boss.singers: _sleep(singer)
		if room.boss is Oran:
			for villager in room.boss.folk: _sleep(villager)
		_seal(room, id)
	for i in spots.size():
		var stone := Stone.new()
		stone.index = i
		stone.lock = self
		stone.title = NAMES[i] + "   •   " + CLUE
		stone.radius = 2.1
		stone.seconds = 1.4
		stone.position = spots[i]
		add_child(stone)
		stone._label.visibility_range_end = 22.
		add_switch(stone)
		var s := Sculpt.new(78)
		s.cyl(1.9, 1.85, .09, Vector3.ZERO, Color("426966"), 24)
		for j in 12:
			var p := Vector3.RIGHT.rotated(Vector3.UP, TAU*j/12.)*1.8
			s.cyl(.14, .09, .25, p, GOLD, 6)
		s.commit(stone)
		var lamp := OmniLight3D.new()
		lamp.position.y = 2.
		lamp.light_color = GOLD
		lamp.omni_range = 8.
		lamp.light_energy = 3.
		stone.add_child(lamp)
		stone.finished.connect(_answer.bind(lamp))
	for a in [0., 45., 90., 135., 180., 225., 270., 315.]:
		var at := LayoutKit.on_ring(Vector3.ZERO, 38., a, -14.)
		var post := Sculpt.new(32)
		post.cyl(.19, .12, 2.7, at, Color("534432"), 8)
		post.box(Vector3(1.6,.6,.25),at+Vector3.UP*2.35,GOLD,Vector3(0,90.-a,0))
		post.commit(self)
		_sign(at + Vector3.UP * 3.1)
	_update_signs()

func _sleep(actor: EnemyBase) -> void:
	sleepers[actor] = [actor.process_mode, actor.visible, actor.collision_layer]
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	actor.hide()
	actor.collision_layer = 0
	actor.remove_from_group(&"enemies")

func _sign(at: Vector3) -> void:
	var sign := Greybox.label(self, "", at, 34, GOLD)
	sign.visibility_range_end = 18.
	signs.append(sign)

func _update_signs() -> void:
	for sign in signs:
		sign.text = CLUE + "\nKeel SW   •   Bell NW   •   Crown NE\n%d / 3 answered" % done_count()
		if is_open:
			sign.text = "Tide gates open"
			sign.modulate = WATER

func _answer(lamp: OmniLight3D) -> void:
	lamp.light_color = WATER
	_update_signs()
	if not is_open:
		Game.announce("Follow the tide to the " + PLACES[done_count()], WATER)

func _release() -> void:
	for gate in barriers: gate.queue_free()
	for actor in sleepers:
		if not is_instance_valid(actor): continue
		var old: Array = sleepers[actor]
		actor.process_mode = old[0]
		actor.visible = old[1]
		actor.collision_layer = old[2]
		actor.add_to_group(&"enemies")
	for id in entries: city.run.entries[id] = entries[id]
	_update_signs()

func _seal(room: BossRoom, id: StringName) -> void:
	var gate := Node3D.new()
	add_child(gate)
	gate.global_transform = room.global_transform
	barriers.append(gate)
	var s := Sculpt.new(48)
	if id == &"brannoc":
		for side in [-1., 1.]:
			_panel(gate, s, Vector3(0,0,side*24.), 49., 0.)
			_panel(gate, s, Vector3(side*24.5,0,0), 48., 90.)
	else:
		var radius := 23.5 if id == &"oran" else 21.
		for n in 24:
			var angle := n * 15.
			_panel(gate,s,LayoutKit.on_ring(Vector3.ZERO,radius,angle,0.),2.*radius*tan(PI/24.)+.12,90.-angle)
	s.commit(gate)
	_sign(room.to_global(room.entry + Vector3(0,3.,3.)))

func _panel(gate: Node3D, s: Sculpt, base: Vector3, width: float, yaw: float) -> void:
	var turn := Vector3(0,yaw,0)
	Scenery.block(gate,Vector3(width,9.,.52),base+Vector3.UP*3.5,yaw)
	for height in [.4,2.8,6.]:
		s.box(Vector3(width,.22,.48),base+Vector3.UP*height,GOLD,turn)
	var count := ceili(width/.65)
	for k in count:
		var p := base + Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(yaw))*width*((k+.5)/count-.5)
		s.box(Vector3(.19,9.,.34),p+Vector3.UP*3.5,Color("395053"),turn)
