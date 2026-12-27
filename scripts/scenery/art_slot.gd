class_name ArtSlot
extends RefCounted
## Finished art drops in here without touching any code (specs/salt-court/art-slots.md). Each thing in
## the Salt Court has a name. If a file with that name is there, the game uses it. If not, you see the
## rough stand-in.
##   models   assets/salt_court/models/<name>.glb     bosses and enemies, with animations
##   props    assets/salt_court/props/<name>.glb      things in a room, in metres, standing on y = 0
##   effects  assets/salt_court/effects/<name>.tscn   what an attack looks like, made and thrown away

const HOME := "res://assets/salt_court/"
## An effect without a script or a timer of its own is taken away after this long.
const EFFECT_SECONDS := 4.0


static func _find(kind: String, id: String, ends: Array[String]) -> String:
	for end in ends:
		var path := HOME + kind + "/" + id + end
		if ResourceLoader.exists(path):
			return path
	return ""


## The finished model, or null if there isn't one yet.
static func model(id: String, coat: Color) -> CharacterModel:
	var path := _find("models", id, [".glb", ".tscn"])
	return ArtModel.new().open(path, coat) if path != "" else null


## Adds the finished prop to `parent`, or calls `stand_in` to build the rough one there.
static func prop(parent: Node3D, id: String, stand_in: Callable) -> void:
	var path := _find("props", id, [".glb", ".tscn"])
	if path == "":
		stand_in.call()
		return
	parent.add_child((load(path) as PackedScene).instantiate())


## Shows an attack's own effect at a place, if there is one. `size` stretches it (1 = as made).
static func effect(level: Node, id: String, at: Vector3, turn: float = 0.0, size: Vector3 = Vector3.ONE) -> bool:
	var path := _find("effects", id, [".tscn", ".glb"])
	if path == "" or level == null:
		return false
	var e := (load(path) as PackedScene).instantiate() as Node3D
	level.add_child(e)
	e.global_position = at
	e.global_rotation.y = turn
	e.scale = size
	for n in e.find_children("*", "AnimationPlayer"):
		var names := (n as AnimationPlayer).get_animation_list()
		if not names.is_empty():
			(n as AnimationPlayer).play(names[0])
	e.get_tree().create_timer(EFFECT_SECONDS).timeout.connect(func() -> void:
		if is_instance_valid(e):
			e.queue_free())
	return true
