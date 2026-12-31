extends Node
## Autoload "Net": online co-op for up to 5 players (spec specs/online-coop/spec.md).
##
## One friend hosts and runs the world (enemies, bosses, the dungeon run). Up to four friends join
## by address. Each player's own game runs their own character in full, so it feels as responsive
## as solo; the host's game is the authority for everything else.
##
## Everything that crosses the network goes through this node, because a remote call (RPC) needs
## the same node path on every machine and an autoload is always at /root/Net.
##
## Offline (the default) every check here says "you are the authority", so solo play is unchanged.

signal roster_changed
## Text for the Party panel's status line.
signal status_changed(text: String)

## Bump this whenever the messages below or the abilities change, so mismatched builds refuse to join (N6).
const VERSION := "wyrdmark-coop-24"
const DEFAULT_PORT := 24680
const MAX_PLAYERS := 5
const SEND_INTERVAL := 0.05
## Every enemy is re-sent at least this often, even if nothing changed.
const FULL_SNAPSHOT_INTERVAL := 1.0
const RUN_STATE_INTERVAL := 1.0
## Milliseconds a silent player is waited for before they are dropped (N30). A game says nothing while it
## loads a level, and Godot's own setting can drop a friend on a quick line after only 5 seconds of that.
const SILENCE_MIN := 90000
const SILENCE_MAX := 120000
const SILENCE_TRIES := 32
## Enemies per snapshot message, so each stays under one network packet (about 1,400 bytes).
const ENEMIES_PER_MESSAGE := 4
## Scenes where friends may join (N5). The hub thread adds its town here.
const TOWN_SCENES: Array[String] = ["res://scenes/training_yard.tscn", "res://scenes/runewick.tscn"]

## Friend: the difficulty the party leader has picked in town, 0 for Normal (hub-town H29).
var party_mark: int = 0
## peer id -> {"name": String, "class": String, "look": CharacterLook.to_save()}
var roster: Dictionary = {}
var player_name: String = "Player"
var port: int = DEFAULT_PORT
var status_text: String = "Offline"
var registry := NetRegistry.new()
## The host's other world objects: runes, graves, water (N27). A child node, so its path matches everywhere.
var things := NetThings.new()

## Finds and connects friends through Steam (N31 to N36). A typed address works without it.
var steam := SteamParty.new()

## An ENet peer for a typed address, a Steam peer for a Steam party.
var _peer: MultiplayerPeer = null
var _pending_departures: MultiplayerPeer
var _leaving: MultiplayerPeer
var _registry_level: Node = null
## That level has finished building, so any new enemy was made during play.
var _registry_built: bool = false
## Counts how often the party changed level. The host's number is everyone's (see visit).
var _visit: int = 0
var _level: Node3D = null
var _local_player: Player = null
var _spawn_points: Array[Vector3] = []
var _remote_players: Dictionary = {}
## peer id -> visit() of the level that friend has finished loading (N29).
var _peer_levels: Dictionary = {}
## True once this game has told the others that its level is ready (N29).
var said_arrived: bool = false
var _send_timer: float = 0.0
var _full_timer: float = 0.0
var _run_timer: float = 0.0
var _last_sent: Dictionary = {}
## Set while drawing an effect another machine sent, so it isn't sent back.
var _replaying: bool = false
## Above 0 while applying something the host decided (a snapshot, a boss death). Effects made
## then are the host's to share, not ours.
var _applying_remote: int = 0
var _panel: Node = null
## The game was started with --host or --join, so skip the character select screen.
var _party_start: bool = false


func _ready() -> void:
	for key in ["USERNAME", "USER"]:
		if OS.get_environment(key) != "":
			player_name = OS.get_environment(key)
			break
	# Your character's name is your party name unless you type another one.
	if Cosmetics.has_character:
		player_name = Cosmetics.look.char_name
	Cosmetics.look_changed.connect(_on_look_changed)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	things.name = "Things"
	add_child(things)
	steam.name = "Steam"
	add_child(steam)
	_panel = PartyPanel.new()
	_panel.name = "PartyPanel"
	add_child(_panel)
	# Developer hooks (N25): `-- --host`, `-- --join=127.0.0.1`, `-- --name=Gabe`, `-- --port=24680`.
	var want_host := false
	var join_address := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			want_host = true
		elif arg.begins_with("--join="):
			join_address = arg.trim_prefix("--join=")
		elif arg.begins_with("--name="):
			player_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	_party_start = want_host or join_address != ""
	if want_host:
		host.call_deferred()
	elif join_address != "":
		join.call_deferred(join_address)


## True once if this launch asked for a party on the command line.
func take_party_start() -> bool:
	var was := _party_start
	_party_start = false
	return was


# ---------------------------------------------------------------- simple questions

## True while connected to a party (as host or client).
func is_online() -> bool:
	return _peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## True offline and on the host: this machine decides the world (convention 1).
func is_authority() -> bool:
	return not is_online() or multiplayer.is_server()


func is_host() -> bool:
	return is_online() and multiplayer.is_server()


func is_client() -> bool:
	return is_online() and not multiplayer.is_server()


## This machine's network id: 1 offline and for the host.
func local_peer_id() -> int:
	return multiplayer.get_unique_id() if is_online() else 1


## 0 for the host, then 1 and 2 for friends in join order. Picks your spawn point.
func party_index() -> int:
	return NetCodec.party_index(roster.keys(), local_peer_id()) if is_online() else 0


func current_scene_path() -> String:
	var s := get_tree().current_scene
	return s.scene_file_path if s != null else ""


## The level this game is in, and which loading of it: "path#7". Every message about a level carries this,
## so what the last loading of a dungeon still had to say never touches the next one (N38).
func visit() -> String:
	var s := get_tree().current_scene
	if s == null:
		return ""
	if not s.has_meta(&"visit"):
		s.set_meta(&"visit", _visit)
	return "%s#%d" % [s.scene_file_path, s.get_meta(&"visit")]


func in_town() -> bool:
	return current_scene_path() in TOWN_SCENES


func local_player() -> Player:
	if _local_player != null and is_instance_valid(_local_player) and _local_player.is_inside_tree():
		return _local_player
	return null


func remote_player(peer: int) -> RemotePlayer:
	var rp: RemotePlayer = _remote_players.get(peer)
	return rp if rp != null and is_instance_valid(rp) else null


# ---------------------------------------------------------------- hosting and joining (N1 to N7)

func host() -> bool:
	leave(false)
	var p := ENetMultiplayerPeer.new()
	# One more slot than the party holds, so a 4th player can be told why they can't join.
	if OS.get_cmdline_user_args().has("--autotest=glass_party"):
		p.set_bind_ip("127.0.0.1")
	var err := p.create_server(port, MAX_PLAYERS)
	if err != OK:
		set_status("Couldn't host on port %d (error %d). Is another copy already hosting?" % [port, err])
		return false
	start_hosting(p, "Hosting on port %d. Friends join with your address: %s" % [port, ", ".join(_my_addresses())])
	return true


## The party begins on a connection that is open for friends, by address or through Steam.
func start_hosting(p: MultiplayerPeer, status: String) -> void:
	_peer = p
	multiplayer.multiplayer_peer = p
	roster = {1: _my_info()}
	_roster_updated()
	set_status(status)
	Game.announce("You are hosting a party. Friends can join with O.", Color(0.6, 1.0, 0.7))
	_sync_remote_players()


func join(address: String) -> bool:
	leave(false)
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(address.strip_edges(), port)
	if err != OK:
		set_status("Couldn't start joining %s (error %d)." % [address, err])
		return false
	start_joining(p, "Joining %s ..." % address)
	return true


## Waits for the host to answer. ENet gives up by itself; Steam gets a time limit in seconds.
func start_joining(p: MultiplayerPeer, status: String, give_up_after: float = 0.0) -> void:
	_peer = p
	multiplayer.multiplayer_peer = p
	set_status(status)
	if give_up_after > 0.0:
		get_tree().create_timer(give_up_after).timeout.connect(func() -> void:
			if _peer == p and p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
				_on_connection_failed())


## Give the host a chance to remove us while the relay can still notify
## everyone else. Do not hold up an exit if the host has stopped responding.
func leave_party(go_home: bool = true) -> void:
	if not is_client() or not (_peer is ENetMultiplayerPeer) or not roster.has(local_peer_id()):
		leave(go_home)
		return
	var session := _peer
	if _leaving != session:
		_leaving = session
		_rpc_depart.rpc_id(1)
	var deadline := Time.get_ticks_msec() + 2000
	while _peer == session and is_online() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if _peer == session:
		leave(false)
		if go_home:
			Game.go_to_hub()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_depart() -> void:
	if is_host() and _peer is ENetMultiplayerPeer:
		_finish_departure.call_deferred(_peer, multiplayer.get_remote_sender_id())


func _finish_departure(session: MultiplayerPeer, id: int) -> void:
	if session != _peer or not is_host() or id not in multiplayer.get_peers():
		return
	# SceneMultiplayer removes the peer from relay routing immediately.
	# This method suppresses peer_disconnected, so update our roster here.
	(multiplayer as SceneMultiplayer).disconnect_peer(id)
	_on_peer_disconnected(id)


## Immediate cleanup for connection failures, replacement sessions and Steam.
func leave(go_home: bool = true) -> void:
	_leaving = null
	_pending_departures = null
	var was_client := is_client()
	if _peer != null:
		_peer.close()
		_peer = null
		multiplayer.multiplayer_peer = null
	steam.leave_lobby()
	roster.clear()
	_peer_levels.clear()
	_clear_remote_players()
	Game.party_size = 1
	set_status("Offline")
	roster_changed.emit()
	if was_client and go_home:
		Game.go_to_hub()


# ---------------------------------------------------------------- what is on each player's bar

## Network id -> ability files on that player's bar. Wispmire's Changelings copy them (W13), and only the
## host needs to know.
var _bars: Dictionary = {}


func send_bar(files: Array[String]) -> void:
	_bars[local_peer_id()] = files
	if is_client():
		_rpc_bar.rpc_id(1, files)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_bar(files: Array) -> void:
	if is_host():
		_bars[multiplayer.get_remote_sender_id()] = files


## The abilities on this player's bar. Until their machine has said, their class's starting bar.
func bar_of(p: Player) -> Array[AbilityData]:
	var cd := ClassData.of(p.party_class_id())
	var pool := cd.load_pool()
	var out: Array[AbilityData] = []
	for file: Variant in _bars.get(p.peer_id, []):
		if pool.has(file):
			out.append(pool[file])
	if out.is_empty():
		for file in cd.default_loadout:
			if pool.has(file) and (pool[file] as AbilityData).slot_kind != "passive":
				out.append(pool[file])
	return out


func _my_info() -> Dictionary:
	return {"name": player_name, "class": String(Game.player_class), "look": Cosmetics.look.to_save()}


## New character name, or a wardrobe change: friends see it straight away.
func _on_look_changed() -> void:
	if not is_online():
		player_name = Cosmetics.look.char_name
	elif is_host():
		roster[1] = _my_info()
		_rpc_roster.rpc(roster)
		roster_changed.emit()
	else:
		_rpc_level_ready.rpc_id(1, visit(), _my_info())


## A friend's party entry with only the keys we use, and a sensible name length.
func _clean_info(info: Dictionary) -> Dictionary:
	var their_look: Variant = info.get("look", {})
	return {"name": String(info.get("name", "Friend")).substr(0, 24), "class": String(info.get("class", "")),
		"look": their_look if their_look is Dictionary else {}}


func _my_addresses() -> Array[String]:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	if out.is_empty():
		out.append("127.0.0.1")
	return out


func set_status(text: String) -> void:
	status_text = text
	status_changed.emit(text)
	print("[net] ", text)


func _on_connected_to_server() -> void:
	set_status("Connected. Saying hello ...")
	_rpc_hello.rpc_id(1, VERSION, _my_info())


func _on_connection_failed() -> void:
	var why := "Couldn't reach the host. Check the address, that they pressed Host, and their firewall (UDP port %d)." % port
	if steam.lobby_id != 0:
		why = "Steam couldn't reach the host. Check that they are still hosting, then try again."
	leave(false)
	set_status(why)


func _on_server_disconnected() -> void:
	if _leaving != null and _leaving == _peer:
		return
	Game.announce("The host closed the party.", Color(1.0, 0.6, 0.4))
	# The line is already cut, so leave() can't tell that this machine was a friend (N7).
	leave(false)
	Game.go_to_hub()


## Every way of closing the game ends here. Leaving first means friends hear "the party is closed".
## Without it a closing host tells them that every enemy is gone, one by one.
func quit_game() -> void:
	await leave_party(false)
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_online():
		leave(false)


## Friends only have a line to the host (id 1), so there is nothing to set for each other.
func _on_peer_connected(id: int) -> void:
	# Steam keeps its own line alive while a game loads, so this is only for a typed address.
	var enet := _peer as ENetMultiplayerPeer
	if enet != null and (id == 1 or is_host()):
		enet.get_peer(id).set_timeout(SILENCE_TRIES, SILENCE_MIN, SILENCE_MAX)


func _on_peer_disconnected(id: int) -> void:
	_peer_levels.erase(id)
	if not is_host():
		return
	if roster.has(id):
		Game.announce("%s left the party." % roster[id]["name"], Color(1.0, 0.8, 0.5))
		roster.erase(id)
		_roster_updated()
		# ENet can report several departures in one poll. Wait for the entire
		# batch before sending a single update to the remaining party.
		if _peer != null and _pending_departures != _peer:
			_pending_departures = _peer
			_publish_departures.call_deferred(_peer)


func _publish_departures(session: MultiplayerPeer) -> void:
	if _pending_departures != session:
		return
	_pending_departures = null
	if _peer == session and is_host() and roster.size() > 1:
		_rpc_roster.rpc(roster)


## Client -> host: first message after connecting.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_hello(version: String, info: Dictionary) -> void:
	if not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	var why := NetCodec.refuse_reason(VERSION, version, roster.size(), MAX_PLAYERS, not in_town())
	if why != "":
		_rpc_refused.rpc_id(sender, why)
		# Give the message a moment to arrive before hanging up.
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if _peer != null and sender in multiplayer.get_peers():
				_peer.disconnect_peer(sender))
		return
	roster[sender] = _clean_info(info)
	Game.announce("%s joined the party." % roster[sender]["name"], Color(0.6, 1.0, 0.7))
	_roster_updated()
	_rpc_roster.rpc(roster)
	_rpc_load_scene.rpc_id(sender, current_scene_path(), Game.mark, Game.active_affixes, Game.party_size, Game.level_seed, Game.forced_start, _visit)


@rpc("authority", "call_remote", "reliable")
func _rpc_refused(reason: String) -> void:
	Game.announce("Couldn't join: " + reason, Color(1.0, 0.5, 0.4))
	leave(false)
	set_status("Refused: " + reason)


@rpc("authority", "call_remote", "reliable")
func _rpc_roster(r: Dictionary) -> void:
	roster = r
	set_status("In a party of %d." % roster.size())
	_roster_updated()


func _roster_updated() -> void:
	if is_online():
		Game.party_size = clampi(roster.size(), 1, MAX_PLAYERS)
	_sync_remote_players()
	roster_changed.emit()


# ---------------------------------------------------------------- scenes (N8)

## Host side of Game.change_level: every client loads the same scene.
func broadcast_level(path: String) -> void:
	if is_client():
		# A friend reloads the level they are in (class stones): they aren't here until that is done (N29).
		_rpc_arrived.rpc("", false)
		return
	visit()  # The level we leave keeps its own number.
	_visit += 1
	if is_host():
		_peer_levels.clear()
		_rpc_load_scene.rpc(path, Game.mark, Game.active_affixes, Game.party_size, Game.level_seed, Game.forced_start, _visit)


@rpc("authority", "call_remote", "reliable")
func _rpc_load_scene(path: String, mark: int, affixes: Array, party_size: int, level_seed: int, start: StringName, number: int) -> void:
	visit()
	_visit = number
	Game.level_seed = level_seed
	Game.forced_start = start
	Game.mark = mark
	Game.active_affixes.clear()
	for a: Variant in affixes:
		Game.active_affixes.append(StringName(a))
	Game.party_size = party_size
	_peer_levels.clear()
	_clear_remote_players()
	get_tree().call_deferred(&"change_scene_to_file", path)


## Every level calls this right after making its own Player (convention 4). It moves the player
## to their party spawn point and adds a copy of each friend.
func setup_level(level: Node3D, player: Player, spawn_points: Array[Vector3] = []) -> void:
	_level = level
	_local_player = player
	_spawn_points = spawn_points
	_remote_players.clear()
	if not spawn_points.is_empty():
		var at := spawn_points[party_index() % spawn_points.size()]
		player.global_position = at
		player.respawn_point = at
	if not is_online():
		steam.join_pending.call_deferred()
		return
	if is_host():
		roster[1] = _my_info()
		_roster_updated()
		_rpc_roster.rpc(roster)
	said_arrived = false
	_say_arrived(level)
	_sync_remote_players()


## The level is still being built when it calls setup_level, and that can take seconds more. A message
## leaves at once, so this waits until frames run again before it says "I have loaded" (N29).
func _say_arrived(level: Node3D) -> void:
	for i in 2:
		await get_tree().process_frame
	if not is_online() or not is_instance_valid(level) or level != _level:
		return
	if not is_host():
		_rpc_level_ready.rpc_id(1, visit(), _my_info())
	said_arrived = true
	_rpc_arrived.rpc(visit(), true)


## "I have loaded this level." Everyone else starts sending me their updates (N29). They answer with
## the level they are in, so I also know who is already here.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_arrived(path: String, wants_answer: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	_peer_levels[sender] = path
	if wants_answer:
		_rpc_arrived.rpc_id(sender, visit(), false)


## Who gets the updates that go out many times a second: only friends who have loaded this level (N29).
## A game that is loading reads nothing. Updates sent to it pile up until messages are lost, and
## everything after a lost message arrives seconds late.
func _peers_here(path: String) -> Array[int]:
	var here: Array[int] = []
	for peer in multiplayer.get_peers():
		if _peer_levels.get(peer, "") == path:
			here.append(peer)
	return here


## Client -> host: "my level is loaded" (also tells the host if my class or look changed).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_level_ready(path: String, info: Dictionary) -> void:
	if not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	if not roster.has(sender):
		return
	var clean := _clean_info(info)
	if roster[sender] != clean:
		roster[sender] = clean
		_roster_updated()
		_rpc_roster.rpc(roster)
	if path != visit():
		return
	# Enemies the host spawned after loading (adds) are sent again for the late arrival.
	for id: int in registry.dynamic_ids:
		var e := registry.get_obj(id) as EnemyBase
		if e != null and not e.is_dead:
			_rpc_spawn_enemy.rpc_id(sender, path, _spawn_info(e))
	_last_sent.clear()
	things.resend_all()
	_rpc_picked_mark.rpc_id(sender, Game.shown_mark())


## Leader: the difficulty changed at the Mark Stone. Friends' entrances change with it (hub-town H29).
func send_picked_mark() -> void:
	if is_host():
		_rpc_picked_mark.rpc(Game.shown_mark())


@rpc("authority", "call_remote", "reliable")
func _rpc_picked_mark(mark: int) -> void:
	party_mark = clampi(mark, 0, Game.ladder.max_mark)
	get_tree().call_group(&"mark_stones", &"refresh")


func _sync_remote_players() -> void:
	if _level == null or not is_instance_valid(_level) or not _level.is_inside_tree():
		return
	var me := local_peer_id()
	for peer: int in _remote_players.keys():
		var rp := remote_player(peer)
		var info: Dictionary = roster.get(peer, {})
		if rp == null or info.is_empty() or StringName(info.get("class", "")) != rp.class_id or info.get("look", {}) != rp.look_save:
			if rp != null:
				rp.queue_free()
			_remote_players.erase(peer)
	if not is_online():
		return
	for peer: int in roster:
		if peer == me or _remote_players.has(peer):
			continue
		var rp := RemotePlayer.new()
		rp.name = "Friend_%d" % peer
		rp.peer_id = peer
		rp.class_id = StringName(roster[peer]["class"])
		rp.display_name = roster[peer]["name"]
		rp.look_save = roster[peer].get("look", {})
		# Placed before it joins the level: it stays there until their first update, which can take
		# seconds if their machine is still loading.
		var idx := NetCodec.party_index(roster.keys(), peer)
		if not _spawn_points.is_empty():
			rp.position = _spawn_points[idx % _spawn_points.size()]
		elif local_player() != null:
			rp.position = local_player().global_position + Vector3(2.0 * idx, 0, 0)
		_level.add_child(rp)
		_remote_players[peer] = rp


func _clear_remote_players() -> void:
	for peer: int in _remote_players:
		var rp := remote_player(peer)
		if rp != null:
			rp.queue_free()
	_remote_players.clear()


# ---------------------------------------------------------------- the loop

func _physics_process(delta: float) -> void:
	if get_tree().current_scene != null:
		get_tree().current_scene.set_meta(&"built", true)  # Never runs in the middle of a level's _ready.
	if not is_online():
		return
	_send_timer -= delta
	_full_timer -= delta
	_run_timer -= delta
	if _send_timer > 0.0:
		return
	_send_timer = SEND_INTERVAL
	var path := visit()
	var here := _peers_here(path)
	if here.is_empty():
		return
	var p := local_player()
	if p != null:
		var state := NetCodec.encode_player(_player_state(p))
		for peer in here:
			_rpc_player_state.rpc_id(peer, path, state)
	if is_host():
		_send_enemy_snapshot(here, path, _full_timer <= 0.0)
		if _full_timer <= 0.0:
			_full_timer = FULL_SNAPSHOT_INTERVAL
		if _run_timer <= 0.0:
			_run_timer = RUN_STATE_INTERVAL
			var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
			if run != null:
				var run_state := run.net_state()
				for peer in here:
					_rpc_run_state.rpc_id(peer, path, run_state)
			var zone := get_tree().get_first_node_in_group(&"zone_director") as ZoneDirector
			if zone != null:
				var zone_state := zone.net_state()
				for peer in here:
					_rpc_zone_state.rpc_id(peer, path, zone_state)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_party") and _panel != null:
		_panel.call(&"toggle")
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- player state (N9)

func _player_state(p: Player) -> Dictionary:
	var s := {"pos": p.global_position, "yaw": p.rotation.y, "health": p.health, "max_health": p.max_health,
		"dead": p.is_dead, "moving": p.is_moving, "class_id": p.class_id, "carrying": p.carrying,
		"auras": NetAuraSet.to_snapshot(p.auras), "party_buffs": p.party_buff_ids()}
	if p.combat is WreckCaptainCombat:
		s["crew"] = (p.combat as WreckCaptainCombat).crew
	if p.combat != null and p.combat.casting != null:
		s["cast_name"] = p.combat.casting.display_name
		s["cast_progress"] = 1.0 - p.combat.cast_remaining / maxf(p.combat.cast_total, 0.01)
	return s


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_player_state(path: String, data: Array) -> void:
	if path != visit():
		return
	var rp := remote_player(multiplayer.get_remote_sender_id())
	if rp != null:
		rp.apply_state(NetCodec.decode_player(data))


## Sends a call to the machine that owns a character (damage, heals, control effects; N14, N16).
func send_player_call(peer: int, method: StringName, args: Array) -> void:
	if not is_online():
		return
	if peer == local_peer_id():
		_do_player_call(method, args)
	else:
		_rpc_player_call.rpc_id(peer, method, args)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_player_call(method: StringName, args: Array) -> void:
	_applying_remote += 1
	_do_player_call(method, args)
	_applying_remote -= 1


const PLAYER_CALLS: Array[StringName] = [&"take_damage", &"receive_heal", &"knockback", &"pull_toward",
	&"stun", &"root", &"apply_soaked", &"aura_apply", &"aura_remove", &"trash_cc", &"add_threat_stack",
	&"add_death_throes", &"drift_toward", &"stop_drift", &"cancel_pull", &"carry", &"gain_rune", &"tell", &"revive",
	&"haul", &"sweep", &"lose_health"]


func _do_player_call(method: StringName, args: Array) -> void:
	var p := local_player()
	if p == null or not (method in PLAYER_CALLS):
		return
	match method:
		&"aura_apply":
			p.auras.apply(StringName(args[0]), float(args[1]), float(args[2]))
		&"aura_remove":
			p.auras.remove(StringName(args[0]))
		&"take_damage":
			p.take_damage(float(args[0]), StringName(args[1]), String(args[2]), bool(args[3]))
		_:
			p.callv(method, args)


# ---------------------------------------------------------------- enemies (N11, N13)

## Called by every EnemyBase in _ready. Gives it an id (see NetRegistry for why order matters).
func register_enemy(e: EnemyBase) -> void:
	var level := _level_of(e)
	if level != _registry_level:
		registry.reset()
		_last_sent.clear()
		_registry_level = level
		# Godot already calls a level "ready" while its _ready runs, so wait for the signal that ends it.
		_registry_built = level == null or level.has_meta(&"built")
		if level != null:
			level.ready.connect(func() -> void: _registry_built = true, CONNECT_ONE_SHOT)
	if e.net_id > 0:
		registry.add_with_id(e, e.net_id)
		return
	e.net_id = registry.add(e, _registry_built)
	if _registry_built and is_host():
		_rpc_spawn_enemy.rpc(visit(), _spawn_info(e))
	if is_authority():
		var id := e.net_id
		e.tree_exiting.connect(func() -> void: _on_enemy_exiting(id, level))


func _on_enemy_exiting(id: int, level: Node) -> void:
	if level != _registry_level:
		return
	registry.remove(id)
	if is_host() and level != null and level.is_inside_tree() and not level.is_queued_for_deletion():
		_rpc_despawn_enemy.rpc(visit(), id)


func _level_of(n: Node) -> Node:
	var root := get_tree().root
	var cur := n
	while cur != null and cur.get_parent() != root:
		cur = cur.get_parent()
	return cur


func _spawn_info(e: EnemyBase) -> Dictionary:
	var info := {"id": e.net_id, "pos": e.global_position, "name": e.display_name, "max_health": e.max_health,
		"color": e.body_color, "height": e.body_height, "radius": e.body_radius, "boss": e.is_boss, "data": ""}
	var en := e as Enemy
	if en != null and en.data != null:
		info["data"] = en.data.resource_path
	return info


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_enemy(path: String, info: Dictionary) -> void:
	if path != visit() or registry.get_obj(int(info["id"])) != null:
		return
	var level := get_tree().current_scene
	if level == null:
		return
	var e: EnemyBase = null
	var data_path: String = info.get("data", "")
	if data_path != "" and ResourceLoader.exists(data_path):
		e = Enemy.from_data(load(data_path) as EnemyData)
	else:
		push_error("No data for %s, so it gets a plain body" % info["name"])
		e = EnemyBase.new()
		e.display_name = info["name"]
		e.body_color = info["color"]
		e.body_height = info["height"]
		e.body_radius = info["radius"]
		e.is_boss = info["boss"]
	e.max_health = info["max_health"]
	e.net_id = int(info["id"])
	_applying_remote += 1
	level.add_child(e)
	e.global_position = info["pos"]
	e.net_target_pos = e.global_position
	e.spawn_position = e.global_position
	_applying_remote -= 1


@rpc("authority", "call_remote", "reliable")
func _rpc_despawn_enemy(path: String, id: int) -> void:
	if path != visit():
		return
	var e := registry.get_obj(id) as EnemyBase
	registry.remove(id)
	if e != null:
		e.queue_free()


func _enemy_state(e: EnemyBase) -> Dictionary:
	var s := {"id": e.net_id, "pos": e.global_position, "yaw": e.rotation.y, "health": e.health,
		"max_health": e.max_health, "dead": e.is_dead, "in_combat": e.in_combat, "hidden": not e.visible,
		"interruptible": e.cast_interruptible, "cast_name": e.cast_name, "cast_total": e.cast_total,
		"cast_remaining": e.cast_remaining, "auras": NetAuraSet.to_snapshot(e.auras)}
	var b := e as BossBase
	if b != null:
		s["engaged"] = b.is_engaged
		s["phase"] = b.phase
	return s


func _send_enemy_snapshot(to: Array[int], path: String, full: bool) -> void:
	var list: Array = []
	for id: int in registry.ids():
		var e := registry.get_obj(id) as EnemyBase
		if e == null:
			continue
		var packed := NetCodec.encode_enemy(_enemy_state(e))
		var key := str(packed)
		if not full and _last_sent.get(id) == key:
			continue
		_last_sent[id] = key
		list.append(packed)
		if list.size() >= ENEMIES_PER_MESSAGE:
			_send_enemies(to, path, list)
			list = []
	if not list.is_empty():
		_send_enemies(to, path, list)


func _send_enemies(to: Array[int], path: String, list: Array) -> void:
	for peer in to:
		_rpc_enemies.rpc_id(peer, path, list)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_enemies(path: String, list: Array) -> void:
	if path != visit():
		return
	_applying_remote += 1
	for packed: Array in list:
		var s := NetCodec.decode_enemy(packed)
		var e := registry.get_obj(int(s["id"])) as EnemyBase
		if e != null:
			_apply_enemy_state(e, s)
	_applying_remote -= 1


func _apply_enemy_state(e: EnemyBase, s: Dictionary) -> void:
	e.net_target_pos = s["pos"]
	e.net_target_yaw = s["yaw"]
	e.max_health = s["max_health"]
	e.in_combat = s["in_combat"]
	e.cast_name = s["cast_name"]
	e.cast_total = s["cast_total"]
	e.cast_remaining = s["cast_remaining"]
	e.cast_interruptible = s["interruptible"]
	if e.auras is NetAuraSet:
		(e.auras as NetAuraSet).load_snapshot(s["auras"])
	var b := e as BossBase
	if b != null:
		b.phase = s["phase"]
		if s["engaged"] and not b.is_engaged and not b.is_dead:
			b.engage()
		elif not s["engaged"] and b.is_engaged and not b.is_dead and not s["dead"]:
			b.reset_boss()
			e.global_position = e.net_target_pos
	if Time.get_ticks_msec() < int(e.get_meta(&"risen_until", 0)) and s["dead"]:
		return  # Sent before it came back.
	if s["hidden"] and e.visible and s["dead"]:
		# Skipped by the host's F11: gone without a death animation.
		e.is_dead = true
		e.visible = false
		e.collision_layer = 0
		e.process_mode = Node.PROCESS_MODE_DISABLED
		return
	if s["dead"]:
		e.health = 0.0
		# Bosses die through _rpc_boss_defeated, which also carries the run state for loot.
		if not e.is_dead and b == null:
			e._die()
	else:
		e.health = s["health"]


## Client: a hit on an enemy copy. The host applies it to the real enemy (N12).
func send_hit(e: EnemyBase, hit: HitInfo) -> void:
	if not is_client() or e.net_id <= 0:
		return
	_rpc_hit.rpc_id(1, visit(), e.net_id, hit.amount, String(hit.school), hit.is_crit, hit.is_aimed, hit.is_small,
		String(hit.ability_id), hit.ability_name, Game.debug_one_shot)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_hit(path: String, id: int, amount: float, school: String, crit: bool, aimed: bool, small: bool, ability_id: String, ability_name: String, one_shot: bool) -> void:
	if not is_host() or path != visit():
		return
	var e := registry.get_obj(id) as EnemyBase
	if e == null or e.is_dead:
		return
	var hit := HitInfo.make(amount, StringName(school), StringName(ability_id), ability_name, remote_player(multiplayer.get_remote_sender_id()))
	hit.is_crit = crit
	hit.is_aimed = aimed
	hit.is_small = small
	if one_shot:
		hit.amount = maxf(hit.amount, e.health * 10.0)
	e.take_hit(hit)


## Client: an effect on an enemy copy (interrupt, knockback, pull, Soaked, auras). N13.
func send_enemy_call(e: EnemyBase, method: StringName, args: Array) -> void:
	if not is_client() or e.net_id <= 0:
		return
	_rpc_enemy_call.rpc_id(1, visit(), e.net_id, method, args)


const ENEMY_CALLS: Array[StringName] = [&"interrupt", &"knockback", &"pull_toward", &"apply_soaked", &"aura_apply", &"aura_remove",
	&"taunt_by"]


@rpc("any_peer", "call_remote", "reliable")
func _rpc_enemy_call(path: String, id: int, method: StringName, args: Array) -> void:
	if not is_host() or path != visit() or not (method in ENEMY_CALLS):
		return
	var e := registry.get_obj(id) as EnemyBase
	if e == null or e.is_dead:
		return
	match method:
		&"aura_apply":
			e.auras.apply(StringName(args[0]), float(args[1]), float(args[2]))
			# A friend's attack pulls the enemy into the fight, like a hit would.
			e._on_damaged(HitInfo.make(0.0, &"none", &"", "", remote_player(multiplayer.get_remote_sender_id())))
		&"aura_remove":
			e.auras.remove(StringName(args[0]))
		&"taunt_by":
			var taunter := remote_player(multiplayer.get_remote_sender_id())
			if taunter != null:
				e.taunt_by(taunter, float(args[0]))
		_:
			e.callv(method, args)


# ---------------------------------------------------------------- boss calls and poses (N28)

## A line everyone in the party must see, such as a boss call. {interact} becomes each player's own key.
func announce_all(text: String, color: Color) -> void:
	Game.announce(text.format({"interact": Settings.key_for(&"interact")}), color)
	if is_host():
		_rpc_announce.rpc(visit(), text, color)


@rpc("authority", "call_remote", "reliable")
func _rpc_announce(path: String, text: String, color: Color) -> void:
	if path == visit():
		Game.announce(text.format({"interact": Settings.key_for(&"interact")}), color)


## Host: an enemy's model started a pose (a wind-up, a throw). `target` is sent as a player id.
func send_tell(e: EnemyBase, id: StringName, info: Dictionary) -> void:
	if not is_host() or e.net_id <= 0:
		return
	var out := info.duplicate()
	var target := out.get("target") as Player
	out.erase("target")
	if target != null:
		out["peer"] = target.peer_id
	_rpc_tell.rpc(visit(), e.net_id, id, out)


@rpc("authority", "call_remote", "reliable")
func _rpc_tell(path: String, enemy_id: int, id: StringName, info: Dictionary) -> void:
	if path != visit():
		return
	var e := registry.get_obj(enemy_id) as EnemyBase
	if e == null or e.is_dead or e.model == null:
		return
	if info.has("peer"):
		info["target"] = member(int(info["peer"]))
	_applying_remote += 1
	e.model.play_tell(id, info)
	_applying_remote -= 1


## The party member with this network id, on any machine.
func member(peer: int) -> Player:
	for p in Party.members(get_tree()):
		if p.peer_id == peer:
			return p
	return null


## Healing done by a party member. The host needs it for threat (group roles G2) and for Morrigh's Feast.
func report_heal(healer: Player, healed: float) -> void:
	if healed <= 0.0:
		return
	if is_client():
		_rpc_heal_done.rpc_id(1, healed)
	else:
		EnemyBase.on_party_heal(get_tree(), healer, healed)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_heal_done(healed: float) -> void:
	var who := remote_player(multiplayer.get_remote_sender_id())
	if is_host() and who != null:
		EnemyBase.on_party_heal(get_tree(), who, healed)


# ---------------------------------------------------------------- shared effects (N17)

## Fx calls this before drawing. The effect is drawn on every other machine too.
func mirror_fx(kind: StringName, args: Array) -> void:
	if not is_online() or _replaying:
		return
	if not is_authority() and _applying_remote > 0:
		return
	_rpc_fx.rpc(visit(), kind, args)


## Runs something whose effects stay on this screen.
func quietly(what: Callable) -> void:
	var was := _replaying
	_replaying = true
	what.call()
	_replaying = was


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fx(path: String, kind: StringName, a: Array) -> void:
	var scene := get_tree().current_scene
	if path != visit() or scene == null:
		return
	_replaying = true
	match kind:
		&"slot":
			ArtSlot.effect(scene, a[0], a[1], a[2], a[3])
		&"action":
			var friend := remote_player(multiplayer.get_remote_sender_id())
			if friend != null:
				friend.model.play_action(StringName(a[0]))
		&"weapon_runes":
			var carver := remote_player(multiplayer.get_remote_sender_id())
			if carver != null:
				var colors: Array[Color] = []
				colors.assign(a[0])
				carver.model.weapon.set_runes(colors)
		&"weapon_hit":
			var striker := remote_player(multiplayer.get_remote_sender_id())
			if striker != null:
				striker.model.weapon.burst(a[0], a[1], a[2])
		&"charge":
			var caster := remote_player(multiplayer.get_remote_sender_id())
			if caster != null:
				caster.model.set_charge(float(a[0]))
		&"lightning":
			Fx.lightning(scene, a[0], a[1], a[2], a[3])
		&"burst":
			Fx.burst(scene, a[0], a[1], a[2], a[3])
		&"cone":
			Fx.cone(scene, a[0], a[1], a[2], a[3], a[4], a[5])
		&"disc":
			Fx.disc(scene, a[0], a[1], a[2], a[3])
		&"streak":
			Fx.streak(scene, a[0], a[1], a[2], a[3], a[4])
		&"spray":
			Fx.spray(scene, a[0], a[1], clampi(a[2], 1, 60), a[3], a[4], a[5])
		&"ring":
			Fx.ring(scene, a[0], a[1], a[2], a[3])
		&"flash":
			Fx.flash(scene, a[0], a[1], a[2], a[3], a[4])
		&"spikes":
			Fx.spikes(scene, a[0], a[1], a[2], clampi(a[3], 1, 30), a[4], a[5])
		&"hurl":
			Fx.hurl(scene, a[0], a[1], a[2], a[3], a[4], a[5])
		&"wave":
			Fx.wave(scene, a[0], a[1], a[2], a[3], a[4])
		&"sound":
			Fx.sound(scene, a[0], a[1], a[2])
		&"zone":
			ZoneMark.from_friend(scene, multiplayer.get_remote_sender_id(), a)
		&"hit":
			HitLook.land(scene, a[0], a[1], a[2], a[3], a[4], a[5])
	_replaying = false


## Friends see the storm, bones or grove that follows you or an enemy (spenders spec SP41).
## It is only a picture: hits and heals travel their own way.
func mirror_zone_look(id: StringName, look: StringName, who: Node3D, radius: float, color: Color, seconds: float) -> void:
	if not is_online():
		return
	var enemy_id: int = (who as EnemyBase).net_id if who is EnemyBase else 0
	_rpc_zone_look.rpc(visit(), id, look, enemy_id, radius, color, seconds)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_zone_look(path: String, id: StringName, look: StringName, enemy_id: int, radius: float, color: Color, seconds: float) -> void:
	var scene := get_tree().current_scene
	if path != visit() or scene == null:
		return
	var peer := multiplayer.get_remote_sender_id()
	var who: Node3D = registry.get_obj(enemy_id) as Node3D if enemy_id > 0 else remote_player(peer) as Node3D
	if who == null:
		return
	var node_name := "ZoneLook_%d_%s" % [peer, id]
	var old := scene.get_node_or_null(node_name)
	if old != null:
		old.name = "Old"
		old.queue_free()
	if seconds <= 0.0:
		return
	var picture := ZoneLook.build(look, radius, color)
	picture.name = node_name
	picture.follow = who
	picture.time_left = seconds
	scene.add_child(picture)


## Telegraph's constructors call this: the host's red warnings show on every screen.
func mirror_telegraph(t: Telegraph) -> void:
	if not is_host() or t == null or not t.is_inside_tree():
		return
	_rpc_telegraph.rpc(visit(), int(t.shape), t.global_transform, t.radius, t.angle_degrees, t.width, t.duration, int(t.kind))


@rpc("authority", "call_remote", "reliable")
func _rpc_telegraph(path: String, shape: int, xform: Transform3D, radius: float, angle: float, width: float, duration: float, kind: int) -> void:
	var scene := get_tree().current_scene
	if path != visit() or scene == null:
		return
	var t := Telegraph.new()
	t.shape = shape as Telegraph.Shape
	t.radius = radius
	t.angle_degrees = angle
	t.width = width
	t.duration = duration
	# The kind, not the colour: each player sees it in their own palette.
	t.set_kind(kind as Telegraph.Kind)
	scene.add_child(t)
	t.global_transform = xform


# ---------------------------------------------------------------- the dungeon run (N19 to N23)

@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_run_state(path: String, state: Dictionary) -> void:
	if path != visit():
		return
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	if run != null:
		run.apply_net_state(state)


## Host: the level itself changed, such as the sea coming in. The once-a-second state can get lost or
## come late on a busy computer, so this one is sent at once and always arrives (N39).
func send_run_change(run: DungeonRun) -> void:
	if is_host():
		for peer in _peers_here(visit()):
			_rpc_run_change.rpc_id(peer, visit(), run.net_state())


@rpc("authority", "call_remote", "reliable")
func _rpc_run_change(path: String, state: Dictionary) -> void:
	_rpc_run_state(path, state)


## The open zone's weather and running events, so friends see the same banner (zone spec Z9).
@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_zone_state(path: String, state: Dictionary) -> void:
	var zone := get_tree().get_first_node_in_group(&"zone_director") as ZoneDirector
	if path == visit() and zone != null:
		zone.apply_net_state(state)


## Host: a zone event ended. Each friend's own game hands them their reward (zone spec Z16).
func send_zone_event_ended(site: StringName, event: Dictionary) -> void:
	if is_host():
		_rpc_zone_event_ended.rpc(visit(), site, event)


@rpc("authority", "call_remote", "reliable")
func _rpc_zone_event_ended(path: String, site: StringName, event: Dictionary) -> void:
	var zone := get_tree().get_first_node_in_group(&"zone_director") as ZoneDirector
	if path == visit() and zone != null:
		zone.apply_event_ended(site, event)


## Host: a boss died. Clients apply the run state first, so their loot uses the right feats.
func send_boss_defeated(boss: BossBase, state: Dictionary) -> void:
	if is_host():
		_rpc_boss_defeated.rpc(visit(), boss.net_id, state)


@rpc("authority", "call_remote", "reliable")
func _rpc_boss_defeated(path: String, id: int, state: Dictionary) -> void:
	if path != visit():
		return
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	if run != null:
		run.apply_net_state(state)
	var b := registry.get_obj(id) as BossBase
	if b != null and not b.is_dead:
		_applying_remote += 1
		b.health = 0.0
		b._die()
		_applying_remote -= 1


## Host: a beaten enemy or boss is back (admin panel AP5, AP8).
func send_rise(e: EnemyBase) -> void:
	if is_host() and e.net_id > 0:
		_rpc_rise.rpc(visit(), e.net_id)


@rpc("authority", "call_remote", "reliable")
func _rpc_rise(path: String, id: int) -> void:
	var e := registry.get_obj(id) as EnemyBase if path == visit() else null
	if e == null:
		return
	_applying_remote += 1
	e.set_meta(&"risen_until", Time.get_ticks_msec() + 1000)
	e.rise_again()
	_applying_remote -= 1


## Everyone, once, when their run is cleared: my own numbers for the awards (results-screen spec RS8).
func send_run_stats(run_seed: int, stats: RunStats) -> void:
	if is_online():
		_rpc_run_stats.rpc(run_seed, stats.to_net())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_run_stats(run_seed: int, data: Dictionary) -> void:
	RunResults.receive(multiplayer.get_remote_sender_id(), run_seed, RunStats.from_net(data))


## Host: stand a party member back up at the checkpoint (N19, N20).
func send_respawn(peer: int, point: Vector3, blessing: StringName) -> void:
	if is_host() and peer != 1:
		_rpc_respawn.rpc_id(peer, point, blessing)


@rpc("authority", "call_remote", "reliable")
func _rpc_respawn(point: Vector3, blessing: StringName) -> void:
	respawn_local(point, blessing)


func respawn_local(point: Vector3, blessing: StringName) -> void:
	var p := local_player()
	if p == null:
		return
	p.respawn_point = point
	p.respawn()
	if p.combat != null:
		p.combat.reset_for_respawn()
	if blessing != &"":
		p.auras.apply(blessing, INF)
