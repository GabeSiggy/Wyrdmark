class_name NpcModel
extends Node3D
## A person of Runewick, modelled in Blender by tools/blender/npcs.py (hub spec H22).
## They shift their weight, look around, watch whoever comes close and nod when you talk to them. Now and
## then they do something of their own (H24). How they move is made by tools/blender/npc_moves.py.

const FOLDER := "res://assets/models/npcs/"
## The library of movements, one file per person.
const MOVES := "res://assets/models/npcs/moves/%s.glb"
const STAND := &"stand"
## Seconds to ease from one movement into the next.
const BLEND := 0.5
## Seconds before the first little gesture, and then between two of them.
const FIRST_FIDGET := Vector2(3.0, 9.0)
const NEXT_FIDGET := Vector2(9.0, 18.0)
## They look at a player who is closer than this, in metres.
const NOTICES := 6.5
## Cloth and leather are dyed brighter than on fighters, so people stand out in the evening light.
const DYE := Color(1.7, 1.7, 1.7)
const HAIR_DYE := Color(1.55, 1.55, 1.55)
const DYED: Array[String] = ["Main", "Trim", "Leather", "Rope"]
const SKIN := preload("res://assets/real/skin.gdshader")
const CHECK := preload("res://assets/real/check.gdshader")
const EYE := preload("res://assets/real/eye.gdshader")
## Colour of the iris, and how yellowed the white of the eye is.
const EYES: Dictionary[String, Array] = {"muirne": [Color(0.27, 0.33, 0.22), 0.5], "cathal": [Color(0.33, 0.42, 0.48), 1.0],
	"goban": [Color(0.24, 0.14, 0.07), 0.8]}

var player: AnimationPlayer
var head_look: HeadLook
var _fidgets: Array[StringName] = []
var _last_fidget: StringName = &""
var _fidget_in: float = 5.0


func build(who: String) -> NpcModel:
	var body := (load(FOLDER + who + ".glb") as PackedScene).instantiate() as Node3D
	add_child(body)
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			var masked: bool = piece.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0
			var m := _material(who, piece.mesh.surface_get_material(i).resource_name, masked)
			if m:
				piece.set_surface_override_material(i, m)
	ShadowTwin.give(body)
	player = AnimationPlayer.new()
	body.add_child(player)
	player.add_animation_library(STAND, _moves(who))
	player.playback_default_blend_time = BLEND
	for id in player.get_animation_library(STAND).get_animation_list():
		if id.begins_with("fidget"):
			_fidgets.append(StringName("%s/%s" % [STAND, id]))
	player.play(&"stand/idle")
	# Neighbours shouldn't breathe in step.
	player.seek(randf() * player.current_animation_length, true)
	_fidget_in = randf_range(FIRST_FIDGET.x, FIRST_FIDGET.y)
	head_look = HeadLook.new()
	head_look.wander = false  # their idle already looks around
	(body.find_child("Skeleton3D") as Skeleton3D).add_child(head_look)
	return self


func _process(delta: float) -> void:
	var guest := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := guest != null and global_position.distance_to(guest.global_position) < NOTICES
	head_look.target = guest if near else null
	var idle := player.current_animation == "stand/idle"
	# A gesture moves the head itself, so the look only helps a little then.
	head_look.amount = 1.0 if idle else 0.35
	if idle:
		_fidget_in -= delta
		if _fidget_in <= 0.0:
			fidget()


## A small gesture of their own. `id` is one of fidgets(), or empty for any but the last one.
func fidget(id: StringName = &"") -> void:
	if id == &"":
		id = _fidgets.filter(func(f: StringName) -> bool: return f != _last_fidget).pick_random()
	_last_fidget = id
	_fidget_in = randf_range(NEXT_FIDGET.x, NEXT_FIDGET.y)
	_once(id)


func fidgets() -> Array[StringName]:
	return _fidgets


func talk() -> void:
	_once(&"stand/talk")


func _once(id: StringName) -> void:
	player.clear_queue()
	player.play(id, BLEND)
	player.queue(&"stand/idle")


## The movements, without the model they were made on.
static func _moves(who: String) -> AnimationLibrary:
	var library := load(MOVES % who) as AnimationLibrary
	library.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	return library


static func _material(who: String, id: String, masked: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	match id:
		"Face", "Limb":
			var at := FOLDER + who + "_" + id.to_lower()
			m.shader = SKIN
			m.set_shader_parameter("picture", load(at + "_c.jpg"))
			m.set_shader_parameter("bumps", load(at + "_n.jpg"))
		"Eye":
			m.shader = EYE
			m.set_shader_parameter("iris", EYES[who][0])
			m.set_shader_parameter("age", EYES[who][1])
		"Check":
			m.shader = CHECK
			m.set_shader_parameter("picture", RealSurfaces.scan_picture("wool", "color"))
			m.set_shader_parameter("bumps", RealSurfaces.scan_picture("wool", "normal"))
		"Hair":  # the shared hair, dyed brighter like the clothes
			m = RealSurfaces.dress(id, HAIR_DYE, masked)
		_:
			var shared := RealSurfaces.dress(id, DYE if id in DYED else Color.WHITE, masked)
			if id != "Leather" or shared == null:
				return shared
			m = shared.duplicate()  # old leather rubs pale brown, not bright like metal
			m.set_shader_parameter("worn_color", Color(0.42, 0.29, 0.19))
	return m
