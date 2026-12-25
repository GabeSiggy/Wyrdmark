class_name CharacterStore
extends RefCounted
## The save files of all characters, and what they share (specs/character-select).
##   characters/<number>.cfg   one character: progress, loadouts and look
##   wyrdmark_account.cfg      shared by every character, plus who was played last
## Only files here, no game state: Game decides what goes in them.

const ACCOUNT_FILE := "wyrdmark_account.cfg"
const FOLDER := "characters/"
const ENDING := ".cfg"
const DELETED := ".deleted"
## The two files from when the game had a single character (CH5).
const OLD_PROGRESS := "wyrdmark_save.cfg"
const OLD_LOOK := "wyrdmark_character.cfg"

var root: String
## Shared values. Change them, then call save_account().
var account: ConfigFile


func _init(p_root: String = "user://") -> void:
	root = p_root
	DirAccess.make_dir_recursive_absolute(root + FOLDER)
	account = SaveFile.read(root + ACCOUNT_FILE)
	_import_old_save()


func path(id: int) -> String:
	return root + FOLDER + str(id) + ENDING


## Every saved character's number, oldest first. A save whose main file was lost in a crash still
## counts while its backup is there.
func ids() -> Array[int]:
	var out: Array[int] = []
	for file in DirAccess.get_files_at(root + FOLDER):
		var id := _number(file)
		if id > 0 and id not in out and file in [str(id) + ENDING, str(id) + ENDING + SaveFile.BACKUP]:
			out.append(id)
	out.sort()
	return out


## A number no character has had, so a new one can't replace a deleted or damaged file (CH7).
func next_id() -> int:
	var top := 0
	for file in DirAccess.get_files_at(root + FOLDER):
		top = maxi(top, _number(file))
	return top + 1


func read(id: int) -> ConfigFile:
	return SaveFile.read(path(id))


func write(id: int, cfg: ConfigFile) -> bool:
	return SaveFile.write(cfg, path(id))


func save_account() -> bool:
	return SaveFile.write(account, root + ACCOUNT_FILE)


## The character to start on: the one played last, else the first, else 0 for none (CH1).
func last_played() -> int:
	var all := ids()
	var last: int = SaveFile.value(account, "account", "last_played", 0)
	if last in all:
		return last
	return all[0] if not all.is_empty() else 0


## Takes a character off the list. The file is only renamed, so it can be rescued by hand (CH7).
func remove(id: int) -> bool:
	var file := path(id)
	if not FileAccess.file_exists(file):
		file += SaveFile.BACKUP
	var err := DirAccess.rename_absolute(file, path(id) + DELETED)
	if err != OK:
		push_error("Couldn't delete character %d (%s)." % [id, error_string(err)])
		return false
	if FileAccess.file_exists(path(id) + SaveFile.BACKUP):
		DirAccess.remove_absolute(path(id) + SaveFile.BACKUP)
	return true


static func _number(file: String) -> int:
	return file.get_slice(".", 0).to_int()


## CH5: turns the single save from older versions into the first character, once. The old files
## stay. A crash part-way is safe: with no character file yet, the next start does it again.
func _import_old_save() -> void:
	if SaveFile.value(account, "account", "old_save_imported", false):
		return
	if ids().is_empty():
		var progress := SaveFile.read(root + OLD_PROGRESS)
		var looks := SaveFile.read(root + OLD_LOOK)
		if progress.get_sections().is_empty() and looks.get_sections().is_empty():
			return
		account.set_value("account", "fusions", SaveFile.value(progress, "account", "fusions", {}))
		account.set_value("account", "collection", SaveFile.value(looks, "character", "collection", {}))
		var look: Dictionary = SaveFile.value(looks, "character", "look", {})
		if str(look.get("name", "")) == "":
			# Saves from before character creation have no name. The Mirror can change it.
			var c := StringName(SaveFile.value(progress, "progress", "player_class", ""))
			look["name"] = ClassData.of(c if c in ClassData.IDS else ClassData.IDS[0]).title
		if progress.has_section("account"):
			progress.erase_section("account")
		progress.set_value("character", "look", look)
		if not save_account() or not write(1, progress):
			return
	account.set_value("account", "old_save_imported", true)
	save_account()
