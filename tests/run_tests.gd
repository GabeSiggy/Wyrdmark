extends SceneTree
## Runs the unit tests in tests/unit_tests.gd. From the project folder:
##   godot --headless --path . -s tests/run_tests.gd
## Exit code 0 means every test passed.
##
## The tests are loaded here, not named directly, because Godot reads this file before the
## autoloads (Game, Net and so on) exist. Any script that uses one would fail to load.


func _initialize() -> void:
	var tests := load("res://tests/unit_tests.gd") as GDScript
	if tests == null or not tests.can_instantiate():
		printerr("The unit tests could not be loaded. See the errors above.")
		quit(1)
		return
	quit(1 if int(tests.new().run()) > 0 else 0)
