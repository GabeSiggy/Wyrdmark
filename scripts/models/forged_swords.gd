extends "res://scripts/player/relic_armory.gd"
## Preserve the catalog and its attack profiles. Load the surface set only on demand.
const EMBER := 23
const SUN := 24
static var templates := {}

static func is_king(index: int) -> bool:
	return index==LOOKS[&"twin_regents"] and "--hollow-king" in OS.get_cmdline_user_args() and "--clay" not in OS.get_cmdline_user_args()

static func is_due(index: int) -> bool:
	return index==LOOKS[&"twin_regents"] and "--gravekeepers-due" in OS.get_cmdline_user_args() and "--clay" not in OS.get_cmdline_user_args()

static func study_axe(index: int) -> bool:
	return is_due(index) or is_king(index)

func forge(index: int, offhand := false) -> ArrayMesh:
	if index != EMBER and index != SUN and not study_axe(index):
		return super.forge(index,offhand)
	if not templates.has(index):
		var folder := "res://assets/models/"+("gravekeepers_due" if is_due(index) else "hollow_king" if is_king(index) else "sunshard" if index==SUN else "ember_sentence")+"/"
		var packed := load(folder+"blade.glb") as PackedScene
		var root := packed.instantiate()
		var part := root.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var mesh := part.mesh as ArrayMesh
		root.free()
		var finish := ShaderMaterial.new()
		if is_due(index):
			finish.shader = preload("res://scripts/models/gravekeepers_due.gdshader")
		elif is_king(index):
			finish.shader = preload("res://scripts/models/hollow_king.gdshader")
		else:
			finish.shader = preload("res://scripts/models/forged_swords.gdshader")
			finish.set_shader_parameter("solar",index==SUN)
		for channel in ["albedo","normal","orm","heat"]:
			finish.set_shader_parameter("map_"+channel,load(folder+channel+".png"))
		templates[index] = [mesh,finish]
	var result := (templates[index][0] as ArrayMesh).duplicate() as ArrayMesh
	result.surface_set_material(0,(templates[index][1] as ShaderMaterial).duplicate())
	result.resource_name = NAMES[index]
	return result

static func configure_wake(wake, index: int) -> void:
	wake.sword = index in [SUN,EMBER]
	if is_due(index):
		wake.grave = true
		wake.core_anchor = Vector3(.14,1.07,-.053)
		wake.tip_anchor = Vector3(.415,.83,0)
	elif is_king(index):
		wake.soul = true
		wake.core_anchor = Vector3(0,.947,.10)
		wake.tip_anchor = Vector3(-.45,.96,0)
	elif index==SUN:
		wake.solar = true
		wake.core_anchor = Vector3(.1,.32,.068)
		wake.tip_anchor = Vector3(0,1.79,0)
	elif index==EMBER:
		wake.core_anchor = Vector3(0,.26,.08)
		wake.tip_anchor = Vector3(.33,1.76,0)
