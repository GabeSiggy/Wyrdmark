class_name NpcModel
extends Node3D
## A person of Runewick, modelled in Blender by tools/blender/npcs.py (hub spec H22).
## They breathe, shift their weight and look around, and nod when you talk to them.

const FOLDER := "res://assets/models/npcs/"
const BLEND := 0.4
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


func build(who: String) -> NpcModel:
	var body := (load(FOLDER + who + ".glb") as PackedScene).instantiate() as Node3D
	add_child(body)
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			var masked: bool = piece.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0
			var m := _material(who, piece.mesh.surface_get_material(i).resource_name, masked)
			if m:
				piece.set_surface_override_material(i, m)
	player = body.find_child("AnimationPlayer") as AnimationPlayer
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	player.play(&"idle")
	# Neighbours shouldn't breathe in step.
	player.seek(randf() * player.current_animation_length, true)
	return self


func talk() -> void:
	player.play(&"talk", BLEND)
	player.queue(&"idle")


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
			m.set_shader_parameter("picture", load(RealSurfaces.FOLDER + "wool_c.jpg"))
			m.set_shader_parameter("bumps", load(RealSurfaces.FOLDER + "wool_n.jpg"))
		"Hair":  # the shared hair, dyed brighter like the clothes
			m = RealSurfaces.dress(id, HAIR_DYE, masked)
		_:
			return RealSurfaces.dress(id, DYE if id in DYED else Color.WHITE, masked)
	return m
