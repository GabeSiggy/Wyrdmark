class_name RealSurfaces
extends RefCounted
## Scanned materials for the semi-realistic look. Each line says what a Blender material is made of.

## The characters share these scans with the scenery, so the game stores each picture once.
const SCANS := "res://assets/scans/"
## Scans that only the characters wear.
const FOLDER := "res://assets/pbr/"
const OWN: Array[String] = ["leather", "mail", "brushed"]
const SHADER := preload("res://assets/real/worn.gdshader")
const AVERAGE: Dictionary[String, Color] = {"steel": Color(.376, .382, .383), "brushed": Color(.744, .745, .745), "mail": Color(.329, .333, .341),
	"leather": Color(.1, .095, .098), "hide": Color(.317, .178, .063), "linen": Color(.57, .671, .805), "wool": Color(.474, .46, .442), "planks": Color(.313, .264, .23),
	"rock": Color(.513, .412, .315), "bronze": Color(.557, .484, .419), "ashlar": Color(.244, .18, .116)}
## scan, tiles per metre, metal, least and most rough, bump, wear, dirt, fuzz, brightness
const WEARS: Dictionary[String, Array] = {
	"BluePlate": ["steel", 3.1, 1.0, .22, .49, .92, .68, .41, 0.0, 1.09],
	"BrightSilver": ["brushed", 3.7, 1.0, .18, .39, .54, .34, .2, 0.0, 1.05],
	"OldGold": ["bronze", 4.1, 1.0, .28, .54, .74, .52, .32, 0.0, .98],
	"Saddle": ["leather", 4.0, 0.0, .34, .68, 1.16, .58, .38, .02, .96],
	"Suede": ["hide", 5.2, 0.0, .57, .87, 1.02, .27, .34, .16, 1.04],
	"FineLinen": ["linen", 8.0, 0.0, .62, .88, .93, .12, .23, .09, .87],
	"MossWool": ["wool", 6.4, 0.0, .74, .95, 1.12, .09, .32, .23, .78],
	"CaptainGlove": ["leather", 3.5, 0.0, .38, .71, 1.5, .55, .44, .04, 1.12],
	"CaptainCuff": ["hide", 4.8, 0.0, .38, .73, .86, .43, .42, .04, .88],
	"CaptainBrass": ["bronze", 5.0, 1.0, .23, .52, .68, .46, .35, 0.0, 1.0],
	"CaptainHemp": ["linen", 11.0, 0.0, .62, .91, 1.1, .08, .36, .12, .72],
	"Plate": ["steel", 2.2, 1.0, 0.2, 0.62, 1.7, 1.1, 0.9, 0.0, 1.0],
	"Metal": ["steel", 2.6, 1.0, 0.24, 0.7, 1.5, 1.0, 1.0, 0.0, 0.7],
	"Iron": ["steel", 2.6, 1.0, 0.3, 0.7, 1.2, 0.8, 1.0, 0.0, 0.6],
	"Weapon": ["brushed", 2.0, 1.0, 0.16, 0.6, 1.2, 1.0, 0.9, 0.0, 0.8],
	"Verdigris": ["bronze", 1.6, 0.35, 0.34, 0.85, 1.4, 0.8, 0.9, 0.0, 0.8],
	"Mail": ["mail", 5.5, 0.75, 0.38, 0.8, 2.4, 0.3, 1.0, 0.0, 1.0],
	"Main": ["wool", 5.0, 0.0, 0.75, 0.98, 1.3, 0.0, 0.7, 0.25, 0.55],
	"Trim": ["linen", 4.0, 0.0, 0.7, 0.95, 1.2, 0.0, 0.7, 0.2, 0.6],
	"Cloth": ["linen", 4.0, 0.0, 0.7, 0.95, 1.2, 0.0, 0.7, 0.2, 0.8],
	"Leather": ["hide", 3.0, 0.0, 0.42, 0.8, 1.3, 0.35, 0.8, 0.0, 0.7],
	"Wood": ["planks", 1.6, 0.0, 0.6, 0.95, 1.2, 0.3, 0.9, 0.0, 0.8],
	"Bone": ["rock", 2.4, 0.0, 0.45, 0.8, 0.9, 0.25, 1.0, 0.0, 0.75],
	"Rope": ["wool", 6.0, 0.0, 0.75, 1.0, 1.5, 0.0, 1.0, 0.1, 0.75],
	"Stone": ["rock", 1.8, 0.0, 0.7, 0.95, 1.3, 0.3, 1.0, 0.0, 0.7],
	"Crown": ["brushed", 2.0, 1.0, 0.2, 0.55, 0.8, 0.6, 0.8, 0.0, 0.8],
	"Blade": ["brushed", 2.0, 1.0, 0.16, 0.5, 0.8, 0.6, 0.6, 0.0, 0.8],
	"Hide": ["hide", 2.6, 0.0, 0.5, 0.85, 1.0, 0.2, 0.8, 0.1, 0.7],
	"Skin": ["leather", 3.5, 0.0, 0.42, 0.68, 0.5, 0.0, 0.35, 0.15, 0.8],
	"Weed": ["leather", 5.0, 0.0, 0.12, 0.42, 0.9, 0.0, 0.25, 0.0, 1.0],
	"Drowned": ["leather", 3.0, 0.0, 0.2, 0.5, 0.6, 0.0, 0.3, 0.05, 1.0],
	"Fur": ["wool", 4.0, 0.0, 0.75, 1.0, 0.6, 0.0, 0.7, 0.4, 0.7],
	"Hair": ["wool", 4.0, 0.0, 0.5, 0.85, 0.5, 0.0, 0.5, 0.35, 0.75],
	"Mane": ["wool", 3.0, 0.0, 0.7, 1.0, 0.4, 0.0, 0.8, 0.5, 0.7],
	"Leaf": ["leather", 5.0, 0.0, 0.42, 0.75, 0.8, 0.0, 0.5, 0.1, 0.95],
	"Hairy": ["wool", 3.0, 0.0, 0.7, 1.0, 0.4, 0.0, 0.8, 0.5, 0.6],
}
const FUR := preload("res://assets/real/fur.gdshader")
const THIN: Array[String] = ["Fur", "Leaf"]
const HAIR := preload("res://assets/real/hair.gdshader")
const CARDS := preload("res://assets/real/hair_cards.png")
const WISP := preload("res://assets/real/wisp.gdshader")
static var _made: Dictionary = {}


## kind: color, normal (the bumps) or orm (shade, roughness and metal in one picture).
static func scan_picture(scan: String, kind: String) -> Texture2D:
	return load("%s%s/%s.jpg" % [FOLDER if scan in OWN else SCANS, scan, kind])


const HERO_SURFACES := {
	&"barrow_knight": {"Metal":"BluePlate","Plate":"BluePlate","Leather":"Saddle","Trim":"MossWool"},
	&"stormcaller": {"Skin":"Complexion","Metal":"BrightSilver","Leather":"Saddle","Cloth":"FineLinen","Main":"FineLinen"},
	&"ogham_seer": {"Metal":"OldGold","Leather":"Suede","Main":"MossWool","Cloth":"MossWool"},
	&"wreck_captain": {"Skin":"Complexion","Metal":"CaptainBrass","Leather":"CaptainCuff","Rope":"CaptainHemp","Cloth":"FineLinen"}
}

static func hero_finish(hero: StringName, id: String) -> String:
	return HERO_SURFACES.get(hero,{}).get(id,id)


static func dress(name: String, tint: Color, masked: bool) -> ShaderMaterial:
	if not WEARS.has(name) and name!="Complexion":
		return null
	var key := "%s%s%s" % [name, tint, masked]
	if _made.has(key):
		return _made[key]
	var m := ShaderMaterial.new()
	if name=="Complexion":
		m.shader = preload("res://scripts/models/complexion.gdshader")
		m.set_shader_parameter("dye",tint)
		m.set_shader_parameter("masked",masked)
		m.set_shader_parameter("pores",preload("res://assets/scenery/grain.png"))
		_made[key] = m
		return m
	var w: Array = WEARS[name]
	if name in ["Hair", "Hairy", "Mane"]:
		if name == "Mane":  # deer brown, never pink in firelight
			tint = Color(tint.r * 0.92, tint.g, tint.b * 0.64)
		m.set_shader_parameter("dye", 0.75 if name == "Hair" else 0.55)
		m.shader = HAIR
		m.set_shader_parameter("hairs", CARDS)
		m.set_shader_parameter("tint", Color(tint.r * float(w[9]), tint.g * float(w[9]), tint.b * float(w[9])))
		_made[key] = m
		return m
	m.shader = FUR if name in THIN else SHADER
	m.set_shader_parameter("picture", scan_picture(w[0], "color"))
	m.set_shader_parameter("bumps", scan_picture(w[0], "normal"))
	m.set_shader_parameter("orm", scan_picture(w[0], "orm"))
	m.set_shader_parameter("grime", scan_picture("rust", "orm"))
	if name == "Fur":  # deer brown, never pink in firelight
		tint = Color(tint.r * 0.92, tint.g, tint.b * 0.64)
	var a: Color = AVERAGE[w[0]].srgb_to_linear()
	m.set_shader_parameter("average", Vector3(a.r, a.g, a.b))
	m.set_shader_parameter("dents", scan_picture("rock", "normal"))
	m.set_shader_parameter("dented", 0.22 if w[0] == "steel" else 0.0)
	m.set_shader_parameter("tint", Color(tint.r * float(w[9]), tint.g * float(w[9]), tint.b * float(w[9])))
	m.set_shader_parameter("tile", w[1])
	m.set_shader_parameter("metal", w[2])
	m.set_shader_parameter("rough", Vector2(w[3], w[4]))
	m.set_shader_parameter("bump", w[5])
	m.set_shader_parameter("worn_amount", w[6])
	m.set_shader_parameter("dirt_amount", w[7])
	m.set_shader_parameter("fuzz", w[8])
	m.set_shader_parameter("masked", masked)
	if name == "Verdigris":  # rubbed edges show the bronze under the green
		m.set_shader_parameter("worn_color", Color(0.72, 0.5, 0.26))
	elif float(w[2]) < 0.5:
		m.set_shader_parameter("worn_color", Color(tint.lightened(0.25), 1.0))
	_made[key] = m
	return m
