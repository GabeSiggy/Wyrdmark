class_name ZoneWeather
extends RefCounted
## The Clear / Squall loop (zone spec Z5). Pure logic: tick it and read is_squall().

signal squall_started
signal squall_ended

var clear_seconds: float = 90.0
var squall_seconds: float = 30.0
var squall: bool = false
var time_left: float = 90.0


func setup(p_clear: float, p_squall: float) -> void:
	clear_seconds = p_clear
	squall_seconds = p_squall
	squall = false
	time_left = clear_seconds


func is_squall() -> bool:
	return squall


func tick(delta: float) -> void:
	time_left -= delta
	while time_left <= 0.0:
		squall = not squall
		time_left += squall_seconds if squall else clear_seconds
		if squall:
			squall_started.emit()
		else:
			squall_ended.emit()


## Co-op: take the host's weather, announcing a change like tick() does.
func sync(p_squall: bool, p_time_left: float) -> void:
	time_left = p_time_left
	if p_squall == squall:
		return
	squall = p_squall
	if squall:
		squall_started.emit()
	else:
		squall_ended.emit()


## Testing and autotests: jump straight to the next weather.
func skip() -> void:
	tick(time_left + 0.001)
