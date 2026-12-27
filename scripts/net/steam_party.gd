class_name SteamParty
extends Node
## Finds friends and connects to them through Steam (online co-op spec N31 to N36), so nobody needs a
## VPN or an open port. A child of Net. It only makes the connection: once that stands, Net runs the
## party exactly as it does for a typed address.
##
## The Steam add-on (GodotSteam) is reached by name, never by type, so the game also runs without it.

## Steam started or stopped working, or a lobby opened or closed.
signal changed

# Values from Steam's own lists (Steamworks SDK).
const RESULT_OK := 1
const LOBBY_FRIENDS_ONLY := 1
const ENTERED := 1
const FRIENDS := 4
const OFFLINE := 0

var tuning: SteamTuning = preload("res://data/net/steam.tres")
## The Steam lobby we are in, or 0.
var lobby_id: int = 0

var _steam: Object = null
var _ready_to_use: bool = false
var _why_not: String = "This copy of the game was made without Steam."
## A lobby to join as soon as a character is in the world (N34).
var _pending: int = 0
## Lobby requests can't be called back, so an answer to one we gave up on must be recognised.
var _creating: bool = false
var _joining: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tests and other copies without a window must not sign in to Steam.
	if DisplayServer.get_name() != "headless":
		start()
	_pending = lobby_from_args(OS.get_cmdline_args())


## Signs in to Steam. Safe to call again, for a player who opens Steam after the game.
func start() -> bool:
	if _ready_to_use:
		return true
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists(&"SteamMultiplayerPeer"):
		return false
	_steam = Engine.get_singleton("Steam")
	var answer: Dictionary = _steam.call("steamInitEx", tuning.app_id, false)
	if int(answer.get("status", 1)) != 0:
		_why_not = "Steam isn't ready. Open Steam and sign in, then open this window again."
		print("[steam] ", answer)
		changed.emit()
		return false
	use(_steam)
	return true


## Starts listening to a signed-in Steam. The unit tests pass a stand-in.
func use(steam: Object) -> void:
	_steam = steam
	_ready_to_use = true
	_steam.connect("lobby_created", _on_lobby_created)
	_steam.connect("lobby_joined", _on_lobby_joined)
	_steam.connect("join_requested", _on_join_requested)
	changed.emit()


func _process(_delta: float) -> void:
	if _ready_to_use:
		_steam.call("run_callbacks")


func is_ready() -> bool:
	return _ready_to_use


## One line for the Party panel.
func describe() -> String:
	return "Signed in to Steam as %s." % _steam.call("getPersonaName") if _ready_to_use else _why_not


# ---------------------------------------------------------------- hosting and joining

## Opens a lobby that only Steam friends can see. The party starts when Steam answers.
func host() -> void:
	if not _ready_to_use:
		return
	Net.leave(false)
	_creating = true
	Net.set_status("Asking Steam for a lobby ...")
	_steam.call("createLobby", LOBBY_FRIENDS_ONLY, Net.MAX_PLAYERS)


func _on_lobby_created(result: int, lobby: int) -> void:
	if not _creating:
		if result == RESULT_OK:
			_steam.call("leaveLobby", lobby)
		return
	_creating = false
	if result != RESULT_OK:
		Net.set_status("Steam couldn't open a lobby (error %d). Try again in a moment." % result)
		return
	var peer := _new_peer()
	var err: int = peer.call("create_host", 0)
	if err != OK:
		_steam.call("leaveLobby", lobby)
		Net.set_status("Couldn't host through Steam (error %d)." % err)
		return
	lobby_id = lobby
	_steam.call("setLobbyData", lobby, "game", tuning.game_tag)
	_steam.call("setLobbyData", lobby, "version", Net.VERSION)
	Net.start_hosting(peer, "Hosting through Steam. Invite friends from the list below.")
	changed.emit()


func join(lobby: int) -> void:
	if not _ready_to_use or lobby == 0 or lobby == lobby_id:
		return
	Net.leave(false)
	_joining = lobby
	Net.set_status("Joining your friend through Steam ...")
	_steam.call("joinLobby", lobby)


## Steam also sends this to the host, for the lobby they just opened.
func _on_lobby_joined(lobby: int, _permissions: int, _locked: bool, response: int) -> void:
	if lobby == lobby_id or _creating:
		return
	if lobby != _joining:
		if response == ENTERED:
			_steam.call("leaveLobby", lobby)
		return
	_joining = 0
	if response != ENTERED:
		Net.set_status("Steam couldn't join that party (reason %d). It may be full or closed." % response)
		return
	if _steam.call("getLobbyData", lobby, "game") != tuning.game_tag:
		_steam.call("leaveLobby", lobby)
		Net.set_status("That lobby belongs to another game.")
		return
	var peer := _new_peer()
	var err: int = peer.call("create_client", _steam.call("getLobbyOwner", lobby), 0)
	if err != OK:
		_steam.call("leaveLobby", lobby)
		Net.set_status("Couldn't connect through Steam (error %d)." % err)
		return
	lobby_id = lobby
	Net.start_joining(peer, "Connecting to your friend through Steam ...", tuning.join_timeout)
	changed.emit()


func _new_peer() -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate(&"SteamMultiplayerPeer")
	# Friends talk through the host only, as they do with a typed address. Not in every add-on version.
	if "server_relay" in peer:
		peer.set("server_relay", true)
	return peer


## Net.leave() calls this, so every way of leaving a party also leaves the lobby.
func leave_lobby() -> void:
	_creating = false
	_joining = 0
	if lobby_id == 0:
		return
	_steam.call("leaveLobby", lobby_id)
	lobby_id = 0
	changed.emit()


# ---------------------------------------------------------------- friends and invites

## Friends the Party panel can show (N33): {"id", "name", "lobby"}. "lobby" is above 0 when they are in a
## party you can join. Those come first, then everyone else who is online, by name.
func friends() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _ready_to_use:
		return out
	for i: int in _steam.call("getFriendCount", FRIENDS):
		var id: int = _steam.call("getFriendByIndex", i, FRIENDS)
		if int(_steam.call("getFriendPersonaState", id)) == OFFLINE:
			continue
		var playing: Dictionary = _steam.call("getFriendGamePlayed", id)
		var lobby: Variant = playing.get("lobby", 0)
		var same_game := int(playing.get("id", 0)) == tuning.app_id
		# Steam gives a sentence instead of a number when there is no lobby.
		out.append({"id": id, "name": String(_steam.call("getFriendPersonaName", id)),
			"lobby": lobby if same_game and lobby is int else 0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a["lobby"] > 0) != (b["lobby"] > 0):
			return a["lobby"] > 0
		return String(a["name"]).naturalnocasecmp_to(b["name"]) < 0)
	return out


## Sends a Steam chat invite with a Join button.
func invite(friend_id: int) -> bool:
	return lobby_id != 0 and bool(_steam.call("inviteUserToLobby", lobby_id, friend_id))


## They pressed Join in Steam while the game runs. It waits until a character is in the world (N34).
func _on_join_requested(lobby: int, _friend: int) -> void:
	_pending = lobby
	if Net.local_player() != null:
		join_pending()
	else:
		Game.announce("Pick a character, and you will join your friend.", Color(0.6, 1.0, 0.7))


## Net calls this whenever a level is ready.
func join_pending() -> void:
	if _pending == 0 or not _ready_to_use:
		return
	var lobby := _pending
	_pending = 0
	join(lobby)


## Steam starts the game with "+connect_lobby <number>" when Join is pressed while it is closed.
## This only works once Wyrdmark has its own app id: with 480, Steam starts Spacewar instead.
static func lobby_from_args(args: PackedStringArray) -> int:
	var at := args.find("+connect_lobby")
	return int(args[at + 1]) if at >= 0 and at + 1 < args.size() else 0
