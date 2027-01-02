extends "res://scripts/player/relic_armory.gd"
## Preserve the catalog and its attack profiles. Load the surface set only on demand.
const EMBER := 23
const SUN := 24
static var templates := {}

func forge(index: int, offhand := false) -> ArrayMesh:
	if index != EMBER and index != SUN:
		return super.forge(index,offhand)
	if not templates.has(index):
		var folder := "res://assets/models/"+("sunshard" if index==SUN else "ember_sentence")+"/"
		var packed := load(folder+"blade.glb") as PackedScene
		var root := packed.instantiate()
		var part := root.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var mesh := part.mesh as ArrayMesh
		root.free()
		var finish := ShaderMaterial.new()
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
	if index==SUN:
		wake.solar = true
		wake.core_anchor = Vector3(.1,.32,.068)
		wake.tip_anchor = Vector3(0,1.79,0)
	elif index==EMBER:
		wake.core_anchor = Vector3(0,.26,.08)
		wake.tip_anchor = Vector3(.33,1.76,0)
