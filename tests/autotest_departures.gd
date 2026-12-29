extends "res://tests/autotest_coop.gd"
## N7: keep the leader alive while four friends close their connections.


func run_host() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() == 5, 20.0), "full party")
	if "--together" in OS.get_cmdline_user_args():
		# Make the host poll all departures at once, even on a fast machine.
		await wait(0.15)
		OS.delay_msec(1400)
	check(await wait_until(func() -> bool: return Net.roster.size() == 1, 10.0), "all guests left")
	await wait(0.3)
	check(Game.party_size == 1, "leader alone")


func run_friend() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() == 5, 20.0), "full party")
	if "--stagger" in OS.get_cmdline_user_args():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--name=Friend"):
				var ahead := arg.right(1).to_int() - 1
				check(await wait_until(func() -> bool: return Net.roster.size() == 5 - ahead, 7.0), "received previous departures")
