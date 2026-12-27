class_name NetThings
extends Node
## Shares the world objects the host owns, besides enemies: runes on the floor, graves, the runestone,
## Ogham stones, wreckage, water and each boss's status line (online co-op spec N27, N28).
##
## A thing calls `Net.things.register(self, kind)` in _ready and has two functions:
##   net_info() -> Dictionary      what friends need to know, on the host
##   apply_net_info(Dictionary)    copy the host's answer, on a friend's machine
## The host looks at every thing ten times a second and sends the ones that changed. Things built with
## the level get the same id everywhere (see NetRegistry). Things made later are built on friends'
## machines by _build, so only the kinds listed there may be made during play.

const SEND_INTERVAL := 0.1

var registry := NetRegistry.new()
var _level: Node = null
## The level has finished building, so anything new was made during play.
var _level_built: bool = false
var _kinds: Dictionary = {}
var _sent: Dictionary = {}
var _timer: float = 0.0


func register(thing: Node3D, kind: StringName) -> void:
	var level := Net._level_of(thing)
	if level != _level:
		registry.reset()
		_kinds.clear()
		_sent.clear()
		_level = level
		# Godot already calls a level "ready" while its _ready runs, so wait for the signal that ends it.
		_level_built = false
		level.ready.connect(func() -> void: _level_built = true, CONNECT_ONE_SHOT)
	if thing.has_meta(&"net_thing"):
		registry.add_with_id(thing, thing.get_meta(&"net_thing"))
		return
	if _level_built and not Net.is_authority():
		return
	var id := registry.add(thing, _level_built)
	thing.set_meta(&"net_thing", id)
	_kinds[id] = kind
	if Net.is_authority():
		thing.tree_exiting.connect(func() -> void: _gone(id, level))


func _gone(id: int, level: Node) -> void:
	if level != _level:
		return
	registry.remove(id)
	_kinds.erase(id)
	if _sent.erase(id) and Net.is_host() and level.is_inside_tree() and not level.is_queued_for_deletion():
		_rpc_gone.rpc(Net.current_scene_path(), id)


## Send everything again, for a friend whose level has just loaded.
func resend_all() -> void:
	_sent.clear()


func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = SEND_INTERVAL
	for id: int in registry.ids():
		var thing := registry.get_obj(id) as Node3D
		if thing == null or not thing.is_inside_tree() or thing.is_queued_for_deletion():
			continue
		var info: Dictionary = thing.call(&"net_info")
		if _sent.get(id) == info:
			continue
		_sent[id] = info.duplicate(true)
		_rpc_thing.rpc(Net.current_scene_path(), id, _kinds[id], thing.global_position, info)


@rpc("authority", "call_remote", "reliable")
func _rpc_thing(path: String, id: int, kind: StringName, at: Vector3, info: Dictionary) -> void:
	var level := get_tree().current_scene
	if path != Net.current_scene_path() or level == null or level != _level:
		return
	var thing := registry.get_obj(id) as Node3D
	if thing == null:
		thing = _build(kind, info)
		if thing == null:
			return
		thing.set_meta(&"net_thing", id)
		level.add_child(thing)
		thing.global_position = at
	thing.call(&"apply_net_info", info)


func _build(kind: StringName, info: Dictionary) -> Node3D:
	match kind:
		&"rune_pickup":
			var r := RunePickup.new()
			r.kind = info["kind"]
			return r
		&"hungry_glyph":
			var g := HungryGlyph.new()
			g.pick = info["pick"]
			return g
		&"wreckage":
			return Wreckage.new()
		&"bog_patch":
			return BogPatch.from_info(info)
		&"wisp_lantern":
			return WispLantern.new()
		&"lantern_bearer":
			return LanternBearer.new()
	return null


@rpc("authority", "call_remote", "reliable")
func _rpc_gone(path: String, id: int) -> void:
	if path != Net.current_scene_path():
		return
	var thing := registry.get_obj(id) as Node
	registry.remove(id)
	if thing != null:
		thing.queue_free()


# ---------------------------------------------------------------- using a thing

## A friend pressed the interact key on something the host owns: the host does it for them.
func send_use(thing: Interactable) -> void:
	if thing.has_meta(&"net_thing"):
		_rpc_use.rpc_id(1, Net.current_scene_path(), int(thing.get_meta(&"net_thing")))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_use(path: String, id: int) -> void:
	if not Net.is_host() or path != Net.current_scene_path():
		return
	var who := Net.remote_player(multiplayer.get_remote_sender_id())
	var thing := registry.get_obj(id) as Interactable
	if who == null or who.is_dead or thing == null or not thing.host_only:
		return
	# Their position here is a moment old, so allow a little extra reach.
	if thing.flat_distance(who.global_position) <= thing.use_radius + 1.5:
		thing.interact(who)
