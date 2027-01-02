extends Sculpt
## Local material slots for the armory, independent of shared scenery.
enum Pass { ORIGINAL, CLEAN, WORN }
const ENAMEL := 40
const HONED := 41
const CORD := 42
const STOCK := 43
const BLUED := 44
const WRAP := 45
const BRASS := 46
const PROFILES := {
	# Scan, linear sample scale, metalness, roughness, normal strength, base tint.
	HONED: ["brushed", 1.8, 1.0, .31, 1.0, "98a3aa"],
	ENAMEL: ["brushed", 1.6, 0.0, .49, .24, "0a3846"],
	CORD: ["linen", 5.0, 0.0, .70, 1.35, "815931"],
	STOCK: ["planks", 1.8, 0.0, .42, .88, "5f3320"],
	BLUED: ["steel", 2.3, 1.0, .33, .82, "687680"],
	WRAP: ["leather", 3.5, 0.0, .57, 1.5, "472316"],
	BRASS: ["bronze", 2.0, 1.0, .36, 1.05, "c59a62"],
}
static var cache := {}
var pistol := false
var worn := true
var design := 15
var family := 5
var palette: Array = []

static func selected() -> Pass:
	var args := OS.get_cmdline_user_args()
	if "--captain-original" in args:
		return Pass.ORIGINAL
	if "--captain-clean" in args:
		return Pass.CLEAN
	return Pass.WORN

static func standard(seed_value: int, kind: int, gun := false) -> Sculpt:
	var gear := new(seed_value)
	gear.design = -1-kind
	gear.family = kind
	gear.pistol = gun
	gear.worn = selected()==Pass.WORN
	gear.floor_dark = 0
	gear.worn_edges = false
	gear.continuous_tubes = true
	return gear


func _material(slot: int) -> ShaderMaterial:
	var key := Vector3i(slot,design,int(pistol)+2*int(worn))
	if cache.has(key):
		return cache[key]
	var profile: Array = PROFILES[slot]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/player/captain_metal.gdshader")
	mat.set_shader_parameter("grain",RealSurfaces.scan_picture(profile[0],"color"))
	mat.set_shader_parameter("relief",RealSurfaces.scan_picture(profile[0],"normal"))
	mat.set_shader_parameter("orm",RealSurfaces.scan_picture(profile[0],"orm"))
	mat.set_shader_parameter("flecks",RealSurfaces.scan_picture("rust","orm"))
	mat.set_shader_parameter("scale_m",profile[1])
	mat.set_shader_parameter("metal",profile[2])
	mat.set_shader_parameter("rough",profile[3])
	mat.set_shader_parameter("depth",profile[4])
	var tint := Color(profile[5])
	if design!=15 and not palette.is_empty():
		match slot:
			BLUED: tint = tint.lerp(Color(palette[0]),.47)
			ENAMEL: tint = Color(palette[1]).darkened(.25)
			BRASS: tint = tint.lerp(Color(palette[2]),.72)
			HONED: tint = tint.lerp(Color(palette[3]),.38)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("family",family)
	mat.set_shader_parameter("standard_kit",design<0)
	mat.set_shader_parameter("slot",slot)
	mat.set_shader_parameter("pistol",pistol)
	mat.set_shader_parameter("worn",worn)
	cache[key] = mat
	return mat

func mesh(_wet: float = 0.0, _energy: float = 1.8) -> ArrayMesh:
	var result := ArrayMesh.new()
	for kind in _solids:
		var slot: int = {Stuff.IRON:BLUED,Stuff.BRONZE:BRASS,Stuff.WOOD:STOCK,Stuff.CLOTH:WRAP}.get(kind,kind)
		if PROFILES.has(slot):
			_surface(result,_solids[kind],_material(slot))
		else:
			_surface(result,_solids[kind],solid_material(kind as Stuff,_wet))
	_surface(result,_buffers[Layer.GLOW],material(Layer.GLOW,_energy))
	return result
