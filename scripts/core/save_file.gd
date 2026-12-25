class_name SaveFile
extends RefCounted
## Reads and writes the player's save files so that a crash, a power cut or a damaged file can't
## wipe their progress. Every save goes through here.
##
## Saving writes a new file next to the old one, then swaps them. The old file is kept as
## "<name>.bak". Loading uses the backup when the main file is missing or damaged, and puts the
## damaged one aside as "<name>.broken" so nothing is thrown away.

const BACKUP := ".bak"
const BROKEN := ".broken"
const PARTIAL := ".partial"


## True while tests run. Tests must never read or change the player's real saves.
static func is_test_run() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			return true
	for arg in OS.get_cmdline_args():
		if arg.ends_with("tests/run_tests.gd"):
			return true
	return false


## Replaces the save file. Returns false, and leaves the old save as it was, if it can't.
static func write(cfg: ConfigFile, path: String) -> bool:
	var err := cfg.save(path + PARTIAL)
	if err == OK and _read_good(path) != null:
		err = DirAccess.rename_absolute(path, path + BACKUP)
	if err == OK:
		err = DirAccess.rename_absolute(path + PARTIAL, path)
	if err != OK:
		push_error("Couldn't save %s (%s)." % [path, error_string(err)])
	return err == OK


## The saved values, or an empty ConfigFile when there is no save yet.
static func read(path: String) -> ConfigFile:
	var cfg := _read_good(path)
	if cfg != null:
		return cfg
	if FileAccess.file_exists(path):
		push_warning("%s is damaged. It was kept as %s, and the last good save was loaded." % [path, path + BROKEN])
		DirAccess.rename_absolute(path, path + BROKEN)
	cfg = _read_good(path + BACKUP)
	return cfg if cfg != null else ConfigFile.new()


## One saved value. Gives `default` when it is missing or is a different kind of value, so a
## hand-edited or old file can't stop the rest from loading.
static func value(cfg: ConfigFile, section: String, key: String, default: Variant) -> Variant:
	var v: Variant = cfg.get_value(section, key, default)
	if typeof(v) == typeof(default):
		return v
	if (v is int or v is float) and (default is int or default is float):
		return type_convert(v, typeof(default))
	return default


## Null when the file is missing, unreadable or empty (a power cut can leave an empty file).
static func _read_good(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or cfg.get_sections().is_empty():
		return null
	return cfg
