class_name ClassModel
extends CharacterModel
## The player's model for each class, made in Blender (models spec V13, V18 to V22).
##
## Each class has its own body in its own scene (ClassData.model, made by tools/blender/heroes.py): the
## knight is human, the Seer a stag-folk druid and the Stormcaller a floating wizard whose
## hands and feet have turned into lightning. A scene
## holds one skeleton and every wearable part. build() keeps the parts that fit the look and throws the rest away:
## outfit, head and weapon from the wardrobe, plus hair, beard and face paint (cosmetics spec
## K3, K8, K10). A part is named after its key, so a new hat only needs a part called
## "head_<its model_key>" in the Blender script.
##
## Movement is a mix of animations: run in any direction, jump, rest and cast, with a one-off
## action (swing, throw, guard) on top. Capes, long hair, braids and beards sway by themselves.
##
## Standing still has its own file for each class, made by tools/blender/idles.py: one long idle, and
## little gestures (fidgets) that a hero left alone makes now and then (V48). HeadLook turns the head.

## The speed at which the running feet don't slide, in metres per second.
const RUN_SPEED := 4.3
## Choices that add no part: bald, clean-shaven, and hair that doesn't hang below a hood.
const NOTHING_TO_SHOW: Array[String] = ["hair_0", "beard_0", "mark_0", "hang_0", "hang_1", "hang_4", "hang_5", "body_legs"]
const GLOW := 1.6
const GLOW_CASTING := 5.0
## Seconds between two flashes of the lightning a Stormcaller holds.
const FLICKER := 0.07
## The colour of hands and feet that are made of lightning, and how much they glow without and with
## a full charge.
const VOLT := Color(0.07, 0.27, 0.54)
const VOLT_GLOW := Vector2(0.58, 2.2)
## Limbs that dissolve into the ball during an Overload (V32), and the middle of the ball.
const LIMBS: Array[String] = ["fore_r", "fore_l", "shin_r", "shin_l"]
const BALL_AT := Vector3(0, 1.72, 0)
## Where the idles are, and what the library of them is called.
const IDLES := "res://assets/models/heroes/idles/%s.glb"
const STAND := &"stand"
## Seconds a hero stands still before the first fidget, and then between two of them.
const FIRST_FIDGET := Vector2(4.0, 8.0)
const NEXT_FIDGET := Vector2(9.0, 18.0)
## Seconds to ease in and out of a fidget.
const FIDGET_FADE := Vector2(0.35, 0.6)
## How fast a hero settles into standing, and how fast they start to run (share per second).
const SETTLE := 4.0
const SET_OFF := 9.0
## How far a breeze leans hanging cloth and hair while standing: sideways, and away from the front.
const BREEZE := Vector2(0.16, 0.14)
## Bones that follow the action while the legs keep running.
const UPPER_BODY: Array[String] = ["spine", "chest", "neck", "head", "pauldron_r", "pauldron_l",
	"upper_r", "upper_l", "fore_r", "fore_l", "hand_r", "hand_l", "weapon"]
## Bones that sway (see Sway).
const SWAY: Array[Array] = [
	["cape_1", "cape_4", 2.2, 0.5, 2.6, 0.05, true],
	["lock_1", "lock_2", 2.4, 0.5, 1.6, 0.03, true],
	["braid_r", "braid_r", 2.0, 0.45, 1.6, 0.02, false],
	["braid_l", "braid_l", 2.0, 0.45, 1.6, 0.02, false],
	["beard", "beard", 3.0, 0.5, 0.8, 0.035, true],
	["chain_a_wreck_cleaver", "chain_b_wreck_cleaver", 0.4, 0.25, 6.0, 0.03, false],
]
## What the cape, hair and beard can't pass through.
const SOLID: Array[Array] = [["chest", 0.17, 0.42], ["hips", 0.17, 0.36], ["thigh_r", 0.11, 0.5], ["thigh_l", 0.11, 0.5],
	["shin_r", 0.10, 0.45], ["shin_l", 0.10, 0.45]]

var player_class: StringName = &""
var skeleton: Skeleton3D
var player: AnimationPlayer
var tree: AnimationTree
var _stance: String = "staff"
var _mix: AnimationNodeBlendTree
var _focus_mats: Array[StandardMaterial3D] = []
var _arc_mats: Array[StandardMaterial3D] = []
var _next_flash: float = FLICKER
var weapon: WeaponFx
const RelicKit := preload("res://scripts/models/forged_swords.gd")
var relic_index := -1
const MarrowWake := preload("res://scripts/models/marrow_wake.gd")
var marrow_wake: MarrowWake
## Seconds the swing still sticks in what it hit.
var _stuck: float = 0.0
var _volt: StandardMaterial3D
## How charged a Stormcaller is: 0 to 1, where 1 is a ready Overload.
var _charge: float = 0.0
var _ball: OverloadBall
var _sway: SpringBoneSimulator3D
var _casting: bool = false
var _glow_tween: Tween
var _heading: Vector2 = Vector2.ZERO
var _garment: MeshInstance3D
var _hem_drag := Vector2.ZERO
var _hem_impulse := 0.0
var _amount: Dictionary[StringName, float] = {&"air": 0.0, &"rest": 0.0, &"cast": 0.0, &"overload": 0.0}
var _last_position: Vector3
var _fallen: bool = false
var _swing: int = 0
var _idle: AnimationNodeBlendTree
var _air_time: float = randf() * 60.0
var _fidgets: Array[StringName] = []
var _last_fidget: StringName = &""
var _fidget_in: float = 6.0
var _fidget_left: float = 0.0
const OfficerArms := preload("res://scripts/models/officer_arms.gd")
var officer: OfficerArms
var sword_guard: SwordGuard

# Lift the forearm and its attached hand together. Leave the authored swing alone.
class SwordGuard extends SkeletonModifier3D:
	var raised_guard := true
	var weight := 1.0

	func _process_modification_with_delta(delta: float) -> void:
		weight = move_toward(weight, 1.0 if raised_guard else 0.0, delta * (4.0 if raised_guard else 10.0))
		var rig := get_skeleton()
		if weight <= 0.0:
			return
		var upper := rig.find_bone("upper_r")
		var fore := rig.find_bone("fore_r")
		var weapon_bone := rig.find_bone("weapon")
		if upper < 0 or fore < 0 or weapon_bone < 0:
			return
		# Move the elbow clear of the breastplate before raising the long guard.
		var shoulder := rig.get_bone_global_pose(upper)
		shoulder.basis = Basis(Vector3.RIGHT,.58*weight)*Basis(Vector3.BACK,.55*weight)*shoulder.basis
		rig.set_bone_global_pose(upper,shoulder)
		var blade := rig.get_bone_global_pose(weapon_bone).basis.y.normalized()
		var raised := Vector3(.16,.98,-.12).normalized()
		var lift := Quaternion.IDENTITY.slerp(Quaternion(blade,raised),weight)
		var elbow := rig.get_bone_global_pose(fore)
		elbow.basis = Basis(lift)*elbow.basis
		rig.set_bone_global_pose(fore,elbow)

var head_look: HeadLook
const LivingFace := preload("res://scripts/models/living_face.gd")
var _face: LivingFace
## Something to look at when there is no enemy to watch.
var watching: Node3D


func build(p_class: StringName, look: Dictionary) -> ClassModel:
	var original := p_class
	if p_class == &"wreck_captain":
		p_class = &"barrow_knight" # Trial uses the sword rig and equipment.
	if original == &"grief_binder":
		p_class = &"stormcaller"
	player_class = p_class
	var knight := p_class == &"barrow_knight"
	_stance = "sword" if knight else "staff"
	var body := (load(ClassData.of(original).model) as PackedScene).instantiate() as Node3D
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D")[0] as Skeleton3D
	player = body.find_child("AnimationPlayer") as AnimationPlayer
	var carried: StringName = look.get("weapon", &"class")
	relic_index = RelicKit.LOOKS.get(carried,-1)
	if relic_index>=0:
		# Retain the rig and grip source used by the first-person arms.
		look = look.duplicate()
		look["weapon"] = &"class"
		if not RelicKit.fits(relic_index,original):
			relic_index = -1
			carried = &"class"
	weapon = WeaponFx.new()
	add_child(weapon)
	weapon.setup(skeleton, WeaponLook.of(original, carried), String(p_class if carried == &"class" else carried))
	var is_captain := original == &"wreck_captain"
	var is_binder := original == &"grief_binder"
	var clothes := look.duplicate()
	if is_captain or is_binder:
		if look.get("head", &"class") == &"class":
			clothes["head"] = &"bare"
			if is_captain and int(clothes.get("hair_style",1))==1:
				clothes["hair_style"] = 2
			if is_captain and int(clothes.get("beard",0)) == 0:
				clothes["beard"] = 2
			if is_binder:
				clothes["hair_style"] = 0
				clothes["beard"] = 0
		if is_captain and look.get("weapon",&"class") == &"class":
			clothes["weapon"] = &"bare"
	_dress(clothes, original)
	if is_captain or original in [&"stormcaller",&"ogham_seer"]:
		var head := skeleton.find_child("body_head",true,false) as MeshInstance3D
		if head:
			_face = LivingFace.new()
			_face.fit(head,is_captain or original==&"stormcaller",is_captain)
	_garment = preload("res://scripts/models/body_armor.gd").new().fit(skeleton,original,look)
	if is_captain or is_binder:
		preload("res://scripts/models/tidebound.gd").new().dress(skeleton, is_captain, look)
	if relic_index>=0:
		var old := skeleton.find_child("weapon_"+String(p_class),true,false) as MeshInstance3D
		if old:
			old.hide()
		_mount_relic("weapon",false)
		if is_captain:
			_mount_relic("hand_l",true)
	if is_captain:
		officer = OfficerArms.new()
		if look.get("weapon",&"class")==&"class":
			officer.equip(skeleton,relic_index,weapon)
		else:
			officer.plume = skeleton.find_child("ScarletPlume",true,false)
	ShadowTwin.give(skeleton)
	_add_idles()
	_make_movement()
	# Before the springs, so that hair and beard feel the head turn.
	head_look = HeadLook.new()
	skeleton.add_child(head_look)
	if relic_index in [RelicKit.LOOKS[&"sunshard"],RelicKit.LOOKS[&"ember_sentence"]] or RelicKit.study_axe(relic_index):
		sword_guard = SwordGuard.new()
		skeleton.add_child(sword_guard)
	if officer:
		skeleton.add_child(officer)
	# Only some weapons have a chain.
	_sway = Sway.add(skeleton, SWAY.filter(func(chain: Array) -> bool: return skeleton.find_bone(chain[0]) >= 0), SOLID)
	var bulk: float = float(look.get("bulk", 1.0))
	scale = Vector3(bulk, 1.0, bulk) * 0.90 * float(look.get("height", 1.0))
	if can_overload():
		_ball = OverloadBall.new()
		_ball.position = BALL_AT
		add_child(_ball)
	return self


func _mount_relic(bone: String, offhand: bool) -> void:
	if skeleton.find_bone(bone)<0:
		return
	var socket := BoneAttachment3D.new()
	skeleton.add_child(socket)
	socket.bone_name = bone
	var part := MeshInstance3D.new()
	part.name = "RelicPistol" if offhand else "RelicWeapon"
	part.mesh = RelicKit.new().forge(relic_index,offhand)
	if relic_index==RelicKit.MARROW:
		part.rotate_x(.48)
	elif RelicKit.study_axe(relic_index):
		part.rotate_y(PI)
	if (relic_index in [RelicKit.MARROW,RelicKit.EMBER,RelicKit.SUN] or RelicKit.study_axe(relic_index)) and DisplayServer.get_name()!="headless":
		marrow_wake = MarrowWake.new()
		marrow_wake.world_mount = true
		RelicKit.configure_wake(marrow_wake,relic_index)
		part.add_child(marrow_wake)
	socket.add_child(part)


# ------------------------------------------------------------ the look

## The names of the parts this look wears.
static func parts_for(p_class: StringName, look: Dictionary) -> Array[String]:
	var head: StringName = look.get("head", &"class")
	# The Seer's shaggy legs. The others' legs are part of the outfit.
	var out: Array[String] = ["body_legs"]
	for slot: String in ["outfit", "weapon", "head"]:
		var key: StringName = look.get(slot, &"class")
		if key != &"bare":
			out.append("%s_%s" % [slot, p_class if key == &"class" else key])
	var hair := int(look.get("hair_style", 1))
	var beard := int(look.get("beard", 0))
	var closed_helm := head == &"class" and p_class == &"barrow_knight"
	# Under a helm or hood only hair that hangs below it shows (K8). A crown or circlet hides nothing.
	if head in [&"bare", &"circlet", &"unwritten_crown"] or (head == &"class" and ClassData.of(p_class).hair_shows):
		out.append("hair_%d" % hair)
	out.append("hang_%d" % hair)
	if closed_helm:
		# The face plate covers everything but a long beard.
		if beard >= 2:
			out.append("beard_%d" % beard)
	else:
		out.append("body_head")
		out.append("beard_%d" % beard)
		out.append("mark_%d" % int(look.get("markings", 0)))
	return out


func _dress(look: Dictionary, original: StringName) -> void:
	var worn := ClassModel.parts_for(player_class, look)
	var mats: Dictionary[String, Material] = {}
	var trim: Color = look["trim"]
	var default_skin := Color(0.7, 0.62, 0.55) if player_class == &"barrow_knight" else Color(0.76, 0.64, 0.55)
	var colors := {
		"Skin": look.get("skin", default_skin), "Fur": look.get("skin", default_skin), "Mane": look.get("skin", default_skin), "Hair": look.get("hair_color", Color(0.25, 0.16, 0.1)),
		"Main": look["body"], "Trim": trim, "Plate": trim, "Volt": VOLT, "Woad": look.get("marking_color", Color(0.2, 0.35, 0.85)),
	}
	for node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if String(piece.name) not in worn:
			piece.get_parent().remove_child(piece)
			piece.free()
			continue
		for i in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(i) as StandardMaterial3D
			var id := source.resource_name
			if not mats.has(id):
				mats[id] = weapon.water() if id == "Water" else _own_material(source, colors)
			var real: Material = null
			if true:
				real = RealSurfaces.dress(RealSurfaces.hero_finish(original,id), colors.get(id, Color.WHITE), piece.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0)
				if id == "Veil":
					var w := ShaderMaterial.new()
					w.shader = RealSurfaces.WISP
					w.set_shader_parameter("grain", load("res://assets/scenery/grain.png"))
					real = w
				elif id in ["GlowGrave", "FocusGrave", "GlowStorm", "GlowLeaf"]:
					var g := StandardMaterial3D.new()
					g.albedo_color = Color.BLACK
					g.emission_enabled = true
					g.emission = {"GlowStorm": Color(0.10, 0.45, 1.0), "GlowLeaf": Color(0.30, 0.8, 0.10)}.get(id, Color(0.02, 0.62, 0.44))
					if original == &"grief_binder" and id == "GlowStorm":
						g.emission = Color(0.62,0.17,0.92)
					g.emission_energy_multiplier = 5.0
					real = g
			piece.set_surface_override_material(i, real if real != null else mats[id])
	body_material = mats.get("Main")
	if body_material == null:
		body_material = CharacterModel.mat(look["body"])


## Dyed and glowing materials are this model's own. The rest is shared by every hero.
func _own_material(source: StandardMaterial3D, colors: Dictionary) -> StandardMaterial3D:
	var id := source.resource_name
	var arc := id.begins_with("Arc")
	if id.begins_with("Slate") or id == "Veil":
		var own := source.duplicate() as StandardMaterial3D
		weapon.take(own)
		return own
	var glows := arc or id.begins_with("Glow") or id.begins_with("Focus")
	if not glows and not colors.has(id):
		if source.albedo_texture == null:
			Surfaces.dress(source)
		return source
	var m := source.duplicate() as StandardMaterial3D
	Surfaces.dress(m, "Cloth" if id in ["Main", "Trim"] else "")
	if glows:
		m.albedo_color = Color.BLACK
		m.emission_energy_multiplier = GLOW
		if id == "FocusStorm" or arc:  # brighter than white, so that it blooms
			m.emission = Color(0.35, 1.15, 2.6)
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		if id.begins_with("Focus") or arc:
			_focus_mats.append(m)
		if arc:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color.a = 1.0 if _arc_mats.is_empty() else 0.0
			_arc_mats.append(m)
	else:
		m.albedo_color = colors[id]
		if id == "Volt":
			m.emission_enabled = true
			m.emission = VOLT
			m.emission_energy_multiplier = VOLT_GLOW.x
			m.rim_enabled = true
			m.rim = 0.8
			m.rim_tint = 0.3
			_volt = m
			var veins := ShaderMaterial.new()
			veins.shader = load("res://assets/real/volt.gdshader")
			veins.set_shader_parameter("grain", load("res://assets/scenery/grain.png"))
			m.next_pass = veins
	return m


# ------------------------------------------------------------ movement

## The class's own way to stand, laid over the plain idle that is in the model.
func _add_idles() -> void:
	var file := IDLES % player_class
	if not ResourceLoader.exists(file):
		return
	var library := load(file) as AnimationLibrary
	player.add_animation_library(STAND, library)
	for id in library.get_animation_list():
		if "_fidget_" in id:
			_fidgets.append(StringName("%s/%s" % [STAND, id]))


## Standing still: the idle, with a fidget over it now and then.
func _idle_node() -> AnimationNode:
	_idle = AnimationNodeBlendTree.new()
	var own := StringName("%s/%s" % [STAND, _clip("idle")])
	var stand := AnimationNodeAnimation.new()
	stand.animation = own if player.has_animation(own) else _clip("idle")
	player.get_animation(stand.animation).loop_mode = Animation.LOOP_LINEAR
	_idle.add_node(&"stand", stand)
	var once := AnimationNodeOneShot.new()
	once.fadein_time = FIDGET_FADE.x
	once.fadeout_time = FIDGET_FADE.y
	_idle.add_node(&"fidget", once)
	_idle.add_node(&"fidget_clip", AnimationNodeAnimation.new())
	_idle.connect_node(&"fidget", 0, &"stand")
	_idle.connect_node(&"fidget", 1, &"fidget_clip")
	_idle.connect_node(&"output", 0, &"fidget")
	return _idle


## Make a small gesture while standing. `id` is one of fidgets(), or empty for any but the last one.
func fidget(id: StringName = &"") -> void:
	if _fidgets.is_empty():
		return
	if id == &"":
		var others := _fidgets.filter(func(f: StringName) -> bool: return f != _last_fidget)
		id = (others if not others.is_empty() else _fidgets).pick_random()
	_last_fidget = id
	(_idle.get_node(&"fidget_clip") as AnimationNodeAnimation).animation = id
	tree.set("parameters/run/idle/fidget/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_fidget_left = player.get_animation(id).length - FIDGET_FADE.y


func fidgets() -> Array[StringName]:
	return _fidgets


## A hero who is left alone makes a small gesture now and then. A fight or a step ends it.
func _fidget_now_and_then(delta: float, at_ease: bool) -> void:
	if not at_ease:
		if _fidget_left > 0.0:
			tree.set("parameters/run/idle/fidget/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		_fidget_left = 0.0
		_fidget_in = randf_range(FIRST_FIDGET.x, FIRST_FIDGET.y)
		return
	_fidget_left = maxf(0.0, _fidget_left - delta)
	_fidget_in -= delta
	if _fidget_in <= 0.0:
		fidget()
		_fidget_in = _fidget_left + randf_range(NEXT_FIDGET.x, NEXT_FIDGET.y)


func _clip(id: String) -> StringName:
	return StringName(id if id == "death" else "%s_%s" % [_stance, id])


func _node_for(id: String, loops: bool) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = _clip(id)
	player.get_animation(n.animation).loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	return n


## Legs: stand or run in any direction, then jump and rest. Upper body: cast. On top: one action.
func _make_movement() -> void:
	var run := AnimationNodeBlendSpace2D.new()
	run.sync = true
	for spot: Array in [["idle", Vector2.ZERO], ["run_f", Vector2.UP], ["run_b", Vector2.DOWN], ["run_r", Vector2.RIGHT], ["run_l", Vector2.LEFT]]:
		# Up on the map is forward.
		var motion: AnimationNode = _idle_node() if spot[0] == "idle" else _node_for(spot[0], true)
		run.add_blend_point(motion, Vector2(spot[1].x, -spot[1].y), -1, StringName(spot[0]))
	_mix = AnimationNodeBlendTree.new()
	_mix.add_node(&"run", run)
	_mix.add_node(&"pace", AnimationNodeTimeScale.new())
	_mix.connect_node(&"pace", 0, &"run")
	var last := &"pace"
	for id: StringName in [&"air", &"rest", &"cast"]:
		var blend := AnimationNodeBlend2.new()
		if id == &"cast":
			_upper_body_only(blend)
			blend.filter_enabled = true
		_mix.add_node(id, blend)
		_mix.add_node(id + "_clip", _node_for(id, true))
		_mix.connect_node(id, 0, last)
		_mix.connect_node(id, 1, id + "_clip")
		last = id
	if can_overload():
		_mix.add_node(&"overload", AnimationNodeBlend2.new())
		_mix.add_node(&"overload_clip", _node_for("overload", true))
		_mix.connect_node(&"overload", 0, last)
		_mix.connect_node(&"overload", 1, &"overload_clip")
		last = &"overload"
	var act := AnimationNodeOneShot.new()
	act.fadein_time = 0.05
	act.fadeout_time = 0.35
	_upper_body_only(act)
	_mix.add_node(&"act", act)
	_mix.add_node(&"act_clip", _node_for("guard", false))
	_mix.connect_node(&"act", 0, last)
	_mix.connect_node(&"act", 1, &"act_clip")
	_mix.connect_node(&"output", 0, &"act")
	tree = AnimationTree.new()
	tree.tree_root = _mix
	# Moved by hand in _process, so a hit can freeze it (game feel spec G2).
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true
	# Friends who stand side by side shouldn't breathe as one.
	tree.advance(randf() * 14.0)


func _upper_body_only(node: AnimationNode) -> void:
	var root := player.get_node(player.root_node)
	var path := String(root.get_path_to(skeleton))
	for bone in UPPER_BODY:
		node.set_filter_path(NodePath("%s:%s" % [path, bone]), true)


## Lightning never holds still: show one of its shapes at a time, sometimes none.
func _flicker(delta: float) -> void:
	if _arc_mats.is_empty():
		return
	_next_flash -= delta
	if _next_flash > 0.0:
		return
	_next_flash = FLICKER * randf_range(0.6, 1.8)
	var shown := randi() % (_arc_mats.size() if _casting else _arc_mats.size() + 1)
	for i in _arc_mats.size():
		_arc_mats[i].albedo_color.a = 1.0 if i == shown else 0.0


func _process(delta: float) -> void:
	_flicker(delta)
	var p := host as Player
	if p != null:
		_watch(p)
	if _fallen:
		player.advance(delta)
		return
	if _face:
		_face.advance(delta)
	var v := Vector3.ZERO
	if host is CharacterBody3D:
		var body := host as CharacterBody3D
		v = body.velocity
		if host is Player and not host is RemotePlayer and body.is_on_floor() and not (host as Player).flying:
			# After slide resolution, a player pushing a wall has no stride.
			v = body.get_real_velocity()
	var flat := Vector3(v.x, 0, v.z)
	if _garment:
		var local_wind := global_basis.orthonormalized().inverse()*(-flat)
		var goal := Vector2(local_wind.x,local_wind.z).limit_length(6.0)*.017
		_hem_drag = _hem_drag.lerp(goal,1.0-exp(-delta*6.5))
		_hem_impulse *= exp(-delta*5.5)
		_garment.set_instance_shader_parameter("hem_motion",Vector3(_hem_drag.x,_hem_impulse,_hem_drag.y))
	if officer:
		var air := global_basis.orthonormalized().inverse()*flat
		officer.draft = Vector2(.065*sin(_air_time*3.4)+air.x*.035,.04*cos(_air_time*4.)-air.z*.047).limit_length(.32)
	var speed := flat.length()
	var want := Vector2.ZERO
	if speed > 0.4:
		var local := global_basis.orthonormalized().inverse() * flat / speed
		want = Vector2(local.x, -local.z) * clampf(speed / 2.0, 0.3, 1.0)
	_heading = _heading.move_toward(want, delta * (SETTLE if want == Vector2.ZERO else SET_OFF))
	tree.set("parameters/run/blend_position", _heading)
	tree.set("parameters/pace/scale", clampf(speed / RUN_SPEED, 0.3, 1.9) if speed > 0.4 else 1.0)
	_ease(&"air", _in_air(v), delta * 8.0)
	_ease(&"rest", p != null and speed < 0.4 and p.auras.has(&"resting"), delta * 3.0)
	_ease(&"cast", _casting, delta * 6.0)
	var foe: Node3D = p.targeting.resolve_enemy() if p != null and p.targeting != null else null
	var busy: bool = speed > 0.4 or _casting or _amount[&"air"] > 0.0 or _amount[&"rest"] > 0.0 or _amount[&"overload"] > 0.0 or tree.get("parameters/act/active")
	_fidget_now_and_then(delta, not busy and foe == null)
	if sword_guard:
		sword_guard.raised_guard = not _casting and not tree.get("parameters/act/active") and _amount[&"rest"] == 0.0 and _fidget_left <= 0.0
	head_look.target = foe if foe != null else watching
	head_look.wander = not busy
	head_look.amount = 0.0 if _fidget_left > 0.0 else 1.0
	# Standing still, the whole body puts its weight into an action. Running, only the upper half.
	(_mix.get_node(&"act") as AnimationNodeOneShot).filter_enabled = speed > 0.4 or _amount[&"air"] > 0.5
	if can_overload():
		_ease(&"overload", _charge >= 1.0, delta * (4.0 if _charge < 1.0 else 2.2))
	# A blow that lands sticks for a moment, so it feels like it bit into something.
	_stuck = maxf(0.0, _stuck - delta)
	tree.advance(delta * (0.08 if _stuck > 0.0 and speed <= 0.4 and not _in_air(v) else 1.0))
	if can_overload():
		_dissolve()
	if weapon.tick(delta, _amount[&"cast"]):
		_stuck = weapon.look.hit_stop_seconds
		if marrow_wake:
			marrow_wake.impact = 1.0
	if marrow_wake and marrow_wake.is_visible_in_tree():
		var part := marrow_wake.get_parent() as MeshInstance3D
		var metal := part.mesh.surface_get_material(0) as ShaderMaterial
		var flare := 1.0-smoothstep(.1,.53,weapon.since_swing)
		marrow_wake.impact = move_toward(marrow_wake.impact,0.,3.6*delta)
		metal.set_shader_parameter("charge",flare)
		marrow_wake.step(delta,Transform3D.IDENTITY,flare>.25,marrow_wake.impact,metal)
	_blow(delta)
	# A respawn or a skip moves the model across the map: don't whip the cape after it.
	if is_inside_tree():
		if global_position.distance_to(_last_position) > 3.0:
			_sway.reset()
		_last_position = global_position


## Air is never quite still: slow gusts of different lengths lean the cape, hair and beard.
func _blow(delta: float) -> void:
	_air_time += delta
	var t := _air_time
	var gust := 0.55 + 0.45 * sin(t * 0.7) * sin(t * 0.31 + 1.0)
	var lean := Vector3(BREEZE.x * sin(t * 1.9 + 2.0 * sin(t * 0.4)) * gust, -1.0, BREEZE.y * gust * (0.6 + 0.4 * sin(t * 2.7))).normalized()
	for i in _sway.setting_count:
		_sway.set_gravity_direction(i, lean)


func _ease(id: StringName, on: bool, step: float) -> void:
	_amount[id] = move_toward(_amount[id], 1.0 if on else 0.0, step)
	tree.set("parameters/%s/blend_amount" % id, smoothstep(0.0, 1.0, _amount[id]))


## A friend's copy has no floor check on this screen, so it goes by how fast it rises or falls.
func _in_air(v: Vector3) -> bool:
	if host is RemotePlayer:
		return absf(v.y) > 2.5
	return host is Player and not (host as Player).is_on_floor()


func _watch(p: Player) -> void:
	if p.is_dead != _fallen:
		if p.is_dead:
			fall_down()
		else:
			stand_up()
	if p.combat != null:
		_show_runes(p.combat)
	if p.combat is StormcallerCombat:
		set_charge((p.combat as StormcallerCombat).charge())
	var casting := false
	if p is RemotePlayer:
		casting = (p as RemotePlayer).cast_name != ""
	elif p.combat != null:
		casting = p.combat.casting != null
	if casting and not _casting:
		begin_cast()
	elif not casting and _casting:
		end_cast()


# ------------------------------------------------------------ the weapon

func _show_runes(combat: ClassCombat) -> void:
	var colors: Array[Color] = []
	for r in combat.slate.runes:
		colors.append(combat.rune_color(r))
	if colors != weapon.runes:
		weapon.set_runes(colors)
		Net.mirror_fx(&"weapon_runes", [colors])


# ------------------------------------------------------------ overload (V32)

## Only a body with the motion for it can turn into the ball.
func can_overload() -> bool:
	return player.has_animation(_clip("overload"))


## How close an Overload is, 0 to 1. Hands and feet burn brighter with it, and at 1 the ball forms.
func set_charge(value: float) -> void:
	if is_equal_approx(value, _charge) or not can_overload():
		return
	if _charge >= 1.0 and value < 1.0 and _ball.is_inside_tree():
		_ball.let_go()
	_charge = value
	if _volt != null:
		_volt.emission_energy_multiplier = lerpf(VOLT_GLOW.x, VOLT_GLOW.y, _charge)
	Net.mirror_fx(&"charge", [_charge])


## Forearms and shins shrink away into the ball. Bolts start where they were.
func _dissolve() -> void:
	var gone := smoothstep(0.0, 0.7, _amount[&"overload"])
	_ball.amount = _amount[&"overload"]
	_ball.roots.clear()
	for limb in LIMBS:
		var bone := skeleton.find_bone(limb)
		skeleton.set_bone_pose_scale(bone, Vector3.ONE * lerpf(1.0, 0.02, gone))
		_ball.roots.append(_ball.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin))


# ------------------------------------------------------------ actions

## A cast bar started: hold a casting pose until it ends.
func begin_cast() -> void:
	_casting = true
	current_pose = &"casting"
	_glow_to(GLOW_CASTING, 0.6)


func end_cast() -> void:
	_casting = false
	current_pose = &"rest"
	_glow_to(GLOW, 0.2)


func _glow_to(energy: float, seconds: float) -> void:
	if _focus_mats.is_empty() or not is_inside_tree():
		return
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_glow_tween = create_tween().set_parallel()
	for m in _focus_mats:
		_glow_tween.tween_property(m, "emission_energy_multiplier", energy, seconds)


## Which motion fits an ability, from how it is aimed.
func action_for(a: AbilityData) -> StringName:
	match a.targeting:
		AbilityData.Targeting.SELF:
			return &"guard"
		AbilityData.Targeting.GROUND:
			return &"slam"
	match player_class:
		&"barrow_knight":
			# From the right, from the left, then up from the ground.
			return _next_of([&"swing_a", &"swing_b", &"swing_c"])
		&"ogham_seer":
			return _next_of([&"throw", &"sling"])
	return _next_of([&"thrust", &"hurl"])


func _next_of(motions: Array[StringName]) -> StringName:
	_swing += 1
	return motions[_swing % motions.size()]


## An ability fired. Play a short motion from how it is aimed.
func use_ability(a: AbilityData) -> void:
	# The Captain borrows the Knight rig. Don't send a sword swing to peers
	# or restart the main-hand swing clock for an offhand discharge.
	if a.id in AbilityData.PISTOL_SHOTS:
		if officer and officer.pistol:
			play_action(&"offhand_shot")
			Net.mirror_fx(&"action", ["offhand_shot"])
		return
	var id := action_for(a)
	play_action(id)
	Net.mirror_fx(&"action", [String(id)])


## Once, over whatever the legs are doing. Friends' copies play the same one (co-op spec N17).
func play_action(id: StringName) -> void:
	if id==&"offhand_shot" and officer and not _fallen:
		officer.shoot()
		return
	if _fallen or not player.has_animation(_clip(id)):
		return
	if officer: officer.draw_time = 1.
	current_pose = id
	if _garment:
		_hem_impulse = .032
	(_mix.get_node(&"act_clip") as AnimationNodeAnimation).animation = _clip(id)
	tree.set("parameters/act/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	for m in _focus_mats:
		m.emission_energy_multiplier = GLOW_CASTING
	_glow_to(GLOW, 0.4)
	weapon.swing(player.get_animation(_clip(id)).length * 0.62)


## Fall over and stay down until stand_up().
func fall_down() -> float:
	if sword_guard: sword_guard.raised_guard = false
	_fallen = true
	if officer: officer.down = true
	if _face:
		_face.shut(true)
	_casting = false
	head_look.active = false
	if can_overload():
		set_charge(0.0)
		_amount[&"overload"] = 0.0
		_dissolve()
	tree.active = false
	player.play(_clip("death"))
	return player.get_animation(_clip("death")).length


func stand_up() -> void:
	_fallen = false
	if officer: officer.down = false
	if _face:
		_face.shut(false)
	head_look.active = true
	player.stop()
	tree.active = true
	_sway.reset()
