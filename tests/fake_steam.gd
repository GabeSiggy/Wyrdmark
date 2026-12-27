class_name FakeSteam
extends Object
## Stands in for the Steam add-on in the unit tests: remembers what was asked and never uses a network.

signal lobby_created(result: int, lobby: int)
signal lobby_joined(lobby: int, permissions: int, locked: bool, response: int)
signal join_requested(lobby: int, friend: int)

var asked: Array = []
var lobby_data: Dictionary = {}
## Steam id -> {"name", "state", "game"}
var people: Dictionary = {}


func run_callbacks() -> void:
	pass


func getPersonaName() -> String:
	return "Gabe"


func createLobby(type: int, members: int) -> void:
	asked.append(["create", type, members])


func joinLobby(lobby: int) -> void:
	asked.append(["join", lobby])


func leaveLobby(lobby: int) -> void:
	asked.append(["leave", lobby])


func getLobbyData(_lobby: int, key: String) -> String:
	return lobby_data.get(key, "")


func inviteUserToLobby(lobby: int, friend: int) -> bool:
	asked.append(["invite", lobby, friend])
	return true


func getFriendCount(_flags: int) -> int:
	return people.size()


func getFriendByIndex(i: int, _flags: int) -> int:
	return people.keys()[i]


func getFriendPersonaName(id: int) -> String:
	return people[id]["name"]


func getFriendPersonaState(id: int) -> int:
	return people[id]["state"]


func getFriendGamePlayed(id: int) -> Dictionary:
	return people[id]["game"]
