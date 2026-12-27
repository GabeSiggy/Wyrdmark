extends Node
## The Salt Court's art slots (specs/salt-court/art-slots.md, ART1 to ART3) in Oran's and Dahan's rooms.
## Makes a tiny file for every name, builds both rooms with them, and plays every attack once.
##   godot --headless --fixed-fps 60 --path . res://scenes/salt_court_trial.tscn -- --autotest=art_slots

const HOME := "user://art_slots/"
const TOWNSFOLK := ["townsfolk_1", "townsfolk_3"]

var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## A box with the named parts and animations, saved like a finished file.
func _make(kind: String, id: String, clips: Array = [], parts: Array = []) -> void:
	var root := Node3D.new()
	root.name = "Art_" + id
	var body := MeshInstance3D.new()
	body.name = "body"
	var box := BoxMesh.new()
	var glow := StandardMaterial3D.new()
	glow.resource_name = "MoodGlow"
	box.material = glow
	body.mesh = box
	root.add_child(body)
	body.owner = root
	for p: String in parts:
		var part := Node3D.new()
		part.name = p
		part.position.y = 5.0
		root.add_child(part)
		part.owner = root
	if not clips.is_empty():
		var player := AnimationPlayer.new()
		player.name = "AnimationPlayer"
		root.add_child(player)
		player.owner = root
		var library := AnimationLibrary.new()
		for c: String in clips:
			var a := Animation.new()
			a.length = 0.5
			library.add_animation(c, a)
		player.add_animation_library("", library)
	var scene := PackedScene.new()
	scene.pack(root)
	DirAccess.make_dir_recursive_absolute(HOME + kind)
	ResourceSaver.save(scene, HOME + kind + "/" + id + ".tscn")
	root.free()


func _make_all() -> void:
	_make("models", "oran", ["idle", "ledger_slam_windup", "ledger_slam_hit", "all_debts_due_windup", "all_debts_due_hit"])
	# ART3: Dahan has no animation for his leap, and no walk.
	_make("models", "dahan", ["idle", "gate_hook_windup", "gate_hook_hit", "chain_sweep_windup", "chain_sweep_hit"])
	for id: String in TOWNSFOLK:
		_make("props", id, ["idle", "walk", "swing", "kneel_windup"])
	_make("props", "collector", ["idle", "walk"])
	_make("props", "raftman", ["idle", "throw_hit"])
	_make("props", "toll_scales", [], ["beam", "pan_left", "pan_right"])
	_make("props", "raft", [], ["rope_1", "rope_2"])
	for id: String in ["toll_plate", "roof_deck", "plank"]:
		_make("props", id)
	for id: String in ["bell_toll", "chain_ring", "hook_line", "sea_wave"]:
		_make("effects", id, ["go"])


func _shown(id: String) -> bool:
	return not get_tree().current_scene.find_children("Art_" + id + "*", "", true, false).is_empty()


func _playing(b: BossBase) -> String:
	return (b.model as ArtModel).player.current_animation


func _place(r: BossRoom, at: Vector3) -> void:
	r.position = at
	get_tree().current_scene.add_child(r)
	r.build()


func _start(r: BossRoom, at: Vector3) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	me.global_position = r.to_global(at)
	r.boss.take_hit(HitInfo.make(1.0, &"physical", &"t", "t", me))
	for id: StringName in r.boss.timers:
		r.boss.timers[id] = 9999.0


func _run() -> void:
	Game.debug_god_mode = true
	Game.set_meta(&"raftman_saved", true)
	await _wait(0.5)
	# Real art may be in the game by now, so this looks in a folder without any.
	ArtSlot.home = "user://no_art_here/"
	var bare := OranRoom.new()
	_place(bare, Vector3(0, 0, 400))
	check(not bare.boss.model is ArtModel, "ART2: without files the stand-ins are there")
	_make_all()
	ArtSlot.home = HOME
	await _oran()
	await _dahan()
	print("ART SLOTS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _oran() -> void:
	var r := OranRoom.new()
	_place(r, Vector3(400, 0, 0))
	var o := r.boss as Oran
	check(o.model is ArtModel and _shown("toll_scales") and _shown("toll_plate"), "ART1: Oran, his scales and his plate use the files")
	check(o.folk.all(func(t: Townsfolk) -> bool: return t.model is ArtModel), "the townsfolk share the files that are there")
	_start(r, Vector3(0, 0.2, 8))
	o._send_collector()
	check(_shown("collector"), "the collector uses his file")
	var who := o.folk[0]
	who.turn(5.0)
	o._add_weight("one")
	await _wait(0.6)
	var body := who.model.find_child("body", true, false) as MeshInstance3D
	check((body.get_active_material(0) as BaseMaterial3D).albedo_color == TownsfolkModel.TURNED, "their eyes turn orange with them")
	check((r.find_child("pan_left", true, false) as Node3D).position.y < 5.0, "finished scales tip")
	who._die()
	await _wait(0.2)
	check((who.model as ArtModel).player.current_animation == "kneel_windup", "someone who is beaten kneels")
	o._ledger_slam(get_tree().get_first_node_in_group(&"player") as Player)
	await _wait(0.2)
	check(_playing(o) == "ledger_slam_windup", "Ledger Slam has its own animation")
	await _wait(2.5)
	o._ring_bell()
	check(_shown("bell_toll"), "the bell uses its effect")


func _dahan() -> void:
	var r := DahanRoom.new()
	_place(r, Vector3(-400, 0, 0))
	var d := r.boss as Dahan
	check(d.model is ArtModel and _shown("roof_deck") and _shown("plank") and _shown("raft") and _shown("raftman"), "ART1: Dahan, his roofs, planks and the raft use the files")
	_start(r, Vector3(14, 0.2, 14))
	d._gate_hook()
	await _wait(0.2)
	check(_playing(d) == "gate_hook_windup", "Gate Hook has its own animation")
	await _wait(1.6)
	check(_shown("hook_line"), "the hook uses its effect")
	d._chain_sweep()
	check(_shown("chain_ring"), "the chain uses its effect")
	d.swell_way = Vector3.RIGHT
	d._swell_lands()
	check(_shown("sea_wave"), "the wave uses its effect")
	d._leap()
	await _wait(2.0)
	check(d.deck == 1, "ART3: a leap without an animation still lands")
	r.throw_rope(r.to_global(Vector3.ZERO))
	await _wait(0.1)
