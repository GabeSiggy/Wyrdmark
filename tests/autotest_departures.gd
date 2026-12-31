extends "res://tests/autotest_coop.gd"
## N7: keep the leader alive while four friends close their connections.

var ready_guests: Dictionary = {}
var released := false


@rpc("any_peer", "call_remote", "reliable")
func _loaded() -> void:
	if Net.is_host():
		ready_guests[multiplayer.get_remote_sender_id()] = true


@rpc("authority", "call_remote", "reliable")
func _release_guests() -> void:
	released = true


func _meet() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() == 5, 20.0), "full party")
	if "--city" in OS.get_cmdline_user_args():
		if Net.is_host():
			await wait(1.0)
			StartWindow.show_in(get_tree()).go(&"ship")
		check(await wait_until(_party_loaded, 60.0), "four live remote players in Salt Court")
	# A later guest may otherwise see both the fifth join and the first
	# departure in one poll, before its test has observed the full party.
	if Net.is_host():
		check(await wait_until(func() -> bool: return ready_guests.size() == 4, 15.0), "all guests confirmed")
		_release_guests.rpc()
	else:
		_loaded.rpc_id(1)
		check(await wait_until(func() -> bool: return released, 15.0), "host confirmed")


func _party_loaded() -> bool:
	if Net.current_scene_path() != Game.SALT_COURT or Net.local_player() == null:
		return false
	var players := Party.members(get_tree())
	return players.size() == 5 and players.all(func(p: Player) -> bool: return not (p is RemotePlayer) or (p as RemotePlayer)._has_state)


func run_host() -> void:
	await _meet()
	if "--together" in OS.get_cmdline_user_args():
		# Make the host poll all departures at once, even on a fast machine.
		await wait(0.15)
		OS.delay_msec(1400)
	check(await wait_until(func() -> bool: return Net.roster.size() == 1, 10.0), "all guests left")
	await wait(0.3)
	check(Game.party_size == 1, "leader alone")


func run_friend() -> void:
	await _meet()
	if "--drop" in OS.get_cmdline_user_args() and Net.player_name == "Friend1":
		# Close immediately, bypassing the planned departure handshake.
		Net.leave(false)
		return
	if "--together" not in OS.get_cmdline_user_args():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--name=Friend"):
				var ahead := arg.right(1).to_int() - 1
				check(await wait_until(func() -> bool: return Net.roster.size() == 5 - ahead, 7.0), "received previous departures")
