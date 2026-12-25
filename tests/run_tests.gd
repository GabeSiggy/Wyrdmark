extends SceneTree
## Runs the unit tests in tests/unit_tests.gd. From the project folder:
##   godot --headless --path . -s tests/run_tests.gd
## Exit code 0 means every test passed and no script error happened on the way.
##
## The tests are loaded here, not named directly, because Godot reads this file before the
## autoloads (Game, Net and so on) exist. Any script that uses one would fail to load.


## Counts script errors. Godot stops the broken function and carries on, so without this a test
## that crashes halfway would skip its remaining checks and still look like a pass.
class ErrorCounter extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1


func _initialize() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var tests := load("res://tests/unit_tests.gd") as GDScript
	if tests == null or not tests.can_instantiate():
		printerr("The unit tests could not be loaded. See the errors above.")
		quit(1)
		return
	var failed := int(tests.new().run())
	if errors.count > 0:
		printerr("%d script errors while testing. See SCRIPT ERROR above." % errors.count)
	quit(1 if failed > 0 or errors.count > 0 else 0)
