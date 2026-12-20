class_name MeterBoard
extends RefCounted
## The Dummy Yard meter board (hub spec H18 to H20). Pure logic: feed it damage and healing with
## the game clock, call tick(), and read the numbers. A fight ends after out_of_combat_seconds
## with no new hits. A trial is a fixed-length fight that starts with the first hit after arming.

signal fight_finished(result: Dictionary)
signal trial_finished(result: Dictionary)

var out_of_combat_seconds: float = 5.0
var trial_seconds: float = 60.0
var recent_kept: int = 5

var damage: float = 0.0
var healing: float = 0.0
var start_time: float = -1.0
var last_time: float = -1.0
var recent: Array[Dictionary] = []
## Best trial DPS by "<class>|<gear level>" (saved by Game).
var best_trials: Dictionary = {}

var trial_armed: bool = false
var trial_running: bool = false
var _trial_start: float = 0.0
var _trial_damage: float = 0.0
## Who and what gear the current numbers belong to, for the results.
var class_title: String = ""
var gear_name: String = ""


func in_fight() -> bool:
	return start_time >= 0.0


func record(now: float, dmg: float, heal: float = 0.0) -> void:
	if trial_armed and dmg > 0.0:
		trial_armed = false
		trial_running = true
		_trial_start = now
		_trial_damage = 0.0
	if not in_fight():
		start_time = now
		damage = 0.0
		healing = 0.0
	damage += dmg
	healing += heal
	last_time = now
	if trial_running:
		_trial_damage += dmg


func seconds(now: float) -> float:
	if not in_fight():
		return 0.0
	return maxf(now - start_time, 1.0)


func dps(now: float) -> float:
	return damage / seconds(now) if in_fight() else 0.0


func hps(now: float) -> float:
	return healing / seconds(now) if in_fight() else 0.0


func trial_left(now: float) -> float:
	return maxf(trial_seconds - (now - _trial_start), 0.0) if trial_running else trial_seconds


func arm_trial() -> void:
	trial_armed = true
	trial_running = false


func tick(now: float) -> void:
	if trial_running and now - _trial_start >= trial_seconds:
		trial_running = false
		var d := _trial_damage / trial_seconds
		var key := "%s|%s" % [class_title, gear_name]
		var best := maxf(float(best_trials.get(key, 0.0)), d)
		var new_best := d >= best and d > float(best_trials.get(key, 0.0))
		best_trials[key] = best
		trial_finished.emit({"dps": d, "best": best, "new_best": new_best, "class": class_title, "gear": gear_name})
	if in_fight() and not trial_running and now - last_time > out_of_combat_seconds:
		var result := {"class": class_title, "gear": gear_name, "dps": damage / maxf(last_time - start_time, 1.0),
			"hps": healing / maxf(last_time - start_time, 1.0), "seconds": last_time - start_time, "damage": damage}
		recent.push_front(result)
		while recent.size() > recent_kept:
			recent.pop_back()
		start_time = -1.0
		fight_finished.emit(result)


func best_for(cls: String, gear: String) -> float:
	return float(best_trials.get("%s|%s" % [cls, gear], 0.0))
