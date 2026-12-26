class_name Surfaces
extends RefCounted
## What each material of a Blender model is made of (models spec V27).
## tools/blender/ names the materials, and tools/make_surfaces.py draws the pictures.
## A picture's colours lighten and darken the paint under it, and its alpha is how rough the surface is.

const FOLDER := "res://assets/textures/surfaces/"
## The surface each material name wears: [picture, tile size in metres, metal, bump depth].
const WEARS: Dictionary[String, Array] = {
	"Cloth": ["cloth", 0.36, 0.0, 0.9],
	"Leather": ["leather", 0.38, 0.0, 1.2],
	"Wood": ["wood", 0.55, 0.0, 1.4],
	"Hide": ["hide", 0.42, 0.0, 0.9],
	"Bone": ["bone", 0.40, 0.0, 1.0],
	"Rope": ["rope", 0.22, 0.0, 1.4],
	"Iron": ["metal", 0.55, 0.45, 1.0],
	"Hairy": ["hair", 0.30, 0.0, 1.2],
	"Stone": ["stone", 0.55, 0.0, 1.4],
	"Mail": ["mail", 0.20, 0.4, 1.4],
	"Skin": ["skin", 0.40, 0.0, 0.5],
	"Fur": ["fur", 0.30, 0.0, 0.9],
	"Volt": ["skin", 0.40, 0.0, 0.3],
	"Hair": ["hair", 0.24, 0.0, 1.0],
	"Metal": ["metal", 0.55, 0.45, 1.0],
	"Plate": ["steel", 0.45, 0.65, 1.3],
	"Weapon": ["steel", 0.45, 0.65, 1.1],
	"Crown": ["steel", 0.50, 0.5, 0.7],
}


## Lay a surface over `m`. `like` names another material to copy, such as "Mail" for a body in mail.
static func dress(m: StandardMaterial3D, like: String = "") -> void:
	var id := m.resource_name if like == "" else like
	if not WEARS.has(id):
		return
	var wears: Array = WEARS[id]
	var tile: float = wears[1]
	var path := FOLDER + String(wears[0])
	var picture := load(path + ".png") as Texture2D
	m.albedo_texture = picture
	m.roughness_texture = picture
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
	m.roughness = 1.0
	m.metallic = wears[2]
	m.metallic_specular = 0.5
	m.normal_enabled = true
	m.normal_texture = load(path + "_n.png") as Texture2D
	m.normal_scale = wears[3]
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
