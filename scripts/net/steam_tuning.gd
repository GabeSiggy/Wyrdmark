class_name SteamTuning
extends Resource
## Settings for playing through Steam (online co-op spec N31 to N36). Values live in data/net/steam.tres.

## The number Steam knows the game by. 480 is Valve's sample game, Spacewar, used until Wyrdmark has its own.
@export var app_id: int = 480
## Written on our lobbies. Every developer who tests with 480 shares it, so this tells ours apart.
@export var game_tag: String = "wyrdmark"
## Seconds to wait for the host to answer before giving up.
@export var join_timeout: float = 30.0
## Seconds between looks at the friends list while the Party panel is open.
@export var friends_refresh: float = 3.0
