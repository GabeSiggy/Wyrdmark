class_name RealTrashModel
extends RiggedTrashModel
## A semi-realistic trash enemy (models spec V35 to V45), made by tools/blender/folk.py.
## It moves like every other Blender enemy. Its materials are real scans (RealSurfaces), so the tells work
## differently: a hot light at the business end of the weapon, and a tint over the whole body when Soaked.

const EYES := Color(0.12, 0.9, 0.7)
## Materials that keep the colour and glow they got in Blender, instead of a scanned surface.
const KEPT: Array[String] = ["EyesGlow", "Eyes", "Detail", "Horn", "Name"]
const HOT := Color(1.0, 0.42, 0.16)

static var _glow_picture: GradientTexture2D = null

var _body: MeshInstance3D
var _color: Color
var _lamp: OmniLight3D
var _spark: MeshInstance3D
var _shine: StandardMaterial3D
var _heating: Tween = null


func _own_materials(mesh: MeshInstance3D, d: EnemyData) -> void:
	_body = mesh
	_color = d.body_color
	# EnemyBase colours this one. _process hands the difference on to the real materials.
	body_material = CharacterModel.mat(d.body_color)
	for i in mesh.mesh.get_surface_count():
		var id := mesh.mesh.surface_get_material(i).resource_name
		var worn: Material = _eyes() if id == "EyesGlow" else RealSurfaces.dress(id, Color.WHITE, mesh.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0)
		if worn != null:
			mesh.set_surface_override_material(i, worn)
	ShadowTwin.give(mesh.get_parent())
	_hang_warning(mesh.get_parent() as Skeleton3D, d.weapon_tip)


static func _eyes() -> StandardMaterial3D:
	var m := CharacterModel.mat(EYES, 2.0)
	m.albedo_color = Color.BLACK
	return m


## The light that warns of a special. It rides on the weapon (on the body of a wisp, which has none) and
## is dark until a cast starts.
func _hang_warning(bones: Skeleton3D, tip: float) -> void:
	var hold := BoneAttachment3D.new()
	hold.bone_name = "weapon" if bones.find_bone("weapon") >= 0 else "hips"
	bones.add_child(hold)
	_lamp = OmniLight3D.new()
	_lamp.position.y = tip
	_lamp.light_color = HOT
	_lamp.omni_range = 3.0
	_lamp.light_energy = 0.0
	_lamp.visible = false
	hold.add_child(_lamp)
	if _glow_picture == null:
		_glow_picture = GradientTexture2D.new()
		_glow_picture.fill = GradientTexture2D.FILL_RADIAL
		_glow_picture.fill_from = Vector2(0.5, 0.5)
		_glow_picture.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.42))
		g.add_point(0.6, Color(1, 1, 1, 0.09))
		_glow_picture.gradient = g
	_shine = StandardMaterial3D.new()
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # adds light, so the weapon stays visible inside it
	_shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_shine.albedo_texture = _glow_picture
	_shine.albedo_color = Color(HOT, 0.0)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 0.9
	card.material = _shine
	_spark = MeshInstance3D.new()
	_spark.mesh = card
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spark.position.y = tip
	_spark.visible = false
	hold.add_child(_spark)


func _process(delta: float) -> void:
	super._process(delta)
	var c := body_material.albedo_color
	_body.set_instance_shader_parameter(&"aura", Vector3(maxf(c.r - _color.r, 0.0), maxf(c.g - _color.g, 0.0), maxf(c.b - _color.b, 0.0)))


func _heat(seconds: float) -> void:
	_stop_heating()
	_lamp.visible = true
	_spark.visible = true
	_heating = create_tween().set_parallel()
	_heating.tween_property(_lamp, "light_energy", 3.0, maxf(seconds, 0.1))
	_heating.tween_property(_shine, "albedo_color:a", 0.8, maxf(seconds, 0.1))


func _cool() -> void:
	if _lamp == null or not _lamp.visible:
		return
	_stop_heating()
	_heating = create_tween().set_parallel()
	_heating.tween_property(_lamp, "light_energy", 0.0, 0.2)
	_heating.tween_property(_shine, "albedo_color:a", 0.0, 0.2)
	_heating.chain().tween_callback(func() -> void:
		_lamp.visible = false
		_spark.visible = false)


func _stop_heating() -> void:
	if _heating != null:
		_heating.kill()
