extends MeshInstance3D
## Short local release accents in grip-space metres. The parent rig places the light first.
var strokes := ImmediateMesh.new()
var source: OmniLight3D
var hero: StringName
var spell: StringName
var phase := 1.0
var opacity := 0.0


const MINT := Color("68d7ba")
const RED := Color("dd6556")
const BONE := Color("e3d5ad")
const GOLD := Color("ebbc64")
const EMBER := Color("ff913c")
const SEA := Color("56e4d3")
const MOSS := Color("a0cf59")
const ROSE := Color("ffae98")
const EARTH := Color("cf9566")
const ICE := Color("87d9ff")
const SPARK := Color("b7bcff")
# Motif, count, rotation in radians, radius in centimetres, dye.
const PATTERNS := {
	# Knight
	&"barrow_chains": [&"chain",7,0,13,MINT],
	&"barrow_cleave": [&"cut",3,-1,16,MINT],
	&"barrow_lantern": [&"rise",8,.7,10,EMBER],
	&"barrow_verdict": [&"rain",5,.4,14,GOLD],
	&"bone_wall": [&"wall",9,0,15,BONE],
	&"bonewhirl": [&"cut",6,2,16,BONE],
	&"cairn_slam": [&"crack",8,0,15,EMBER],
	&"crown_of_the_barrow_king": [&"crown",7,.5,14,GOLD],
	&"deathless_charge": [&"streak",7,0,12,MINT],
	&"deaths_toll": [&"wave",3,0,16,GOLD],
	&"grave_bargain": [&"drain",6,-1.5,12,RED],
	&"grave_call": [&"rise",5,-1,14,MINT],
	&"grave_javelin": [&"lance",3,.5,13,BONE],
	&"grave_volley": [&"lance",7,1,16,MINT],
	&"headsmans_due": [&"cut",2,1.4,18,RED],
	&"hollow_bash": [&"shield",6,.2,13,GOLD],
	&"hungering_blade": [&"drain",5,-2,10,MINT],
	&"leeching_strike": [&"cut",4,-.7,12,RED],
	&"marrow_rend": [&"crack",5,-.3,11,BONE],
	&"raise_thrall": [&"claw",4,.3,12,MINT],
	&"rot_field": [&"spiral",9,-.65,14,MOSS],
	&"shroud_of_the_barrow": [&"veil",6,.4,13,MINT],
	&"turn_the_scale": [&"shield",4,-.3,14,BONE],
	&"unquiet_rest": [&"rise",7,1.3,12,BONE],
	&"wights_grasp": [&"claw",5,-.6,14,MINT],
	# Captain
	&"all_hands": [&"rise",8,.4,12,SEA],
	&"batten_down": [&"shield",8,-.4,14,SEA],
	&"black_broadside": [&"spark",15,.1,17,EMBER],
	&"chain_shot": [&"chain",6,.8,11,GOLD],
	&"dead_reckoning": [&"lance",4,.15,10,SEA],
	&"hold_fast": [&"wall",5,0,13,SEA],
	&"keelbreaker": [&"cut",2,-.9,13,GOLD],
	&"powder_run": [&"spark",11,.25,12,EMBER],
	&"press_gang": [&"cut",3,1,11,SEA],
	&"salt_ration": [&"rise",5,-.7,9,GOLD],
	&"slip_the_line": [&"streak",5,-.2,15,SEA],
	&"weigh_anchor": [&"chain",9,-1,15,SEA],
	# Stormcaller
	&"ball_lightning": [&"spiral",7,2.5,11,SPARK],
	&"breaker": [&"wave",4,.4,15,SEA],
	&"brine_lance": [&"lance",5,.5,12,ICE],
	&"call_the_thunderhead": [&"crown",8,-.3,15,SPARK],
	&"downpour": [&"rain",14,0,16,ICE],
	&"drench": [&"rain",7,.3,11,SEA],
	&"fog_bank": [&"veil",8,.2,15,ICE],
	&"hammerfall": [&"crack",10,.3,14,SPARK],
	&"hanging_storm": [&"rain",9,0,15,SPARK],
	&"lightning_bolt": [&"fork",5,.6,14,SPARK],
	&"maelstrom": [&"spiral",11,-3,16,SEA],
	&"rain_ward": [&"shield",7,.45,13,ICE],
	&"riptide": [&"wave",3,-1,12,SEA],
	&"skyspear": [&"lance",3,1.1,17,SPARK],
	&"squall_step": [&"streak",9,-.5,12,ICE],
	&"static_arc": [&"fork",3,-.6,12,SPARK],
	&"storm_mantle": [&"veil",7,-.8,13,SPARK],
	&"thunder_fist": [&"spark",9,.7,12,SPARK],
	&"thunderbird_form": [&"wing",6,.3,17,GOLD],
	&"thunderclap": [&"wave",2,0,18,SPARK],
	&"tidal_surge": [&"wave",5,.9,14,ICE],
	&"tide_barrier": [&"shield",6,-.2,15,SEA],
	&"undertow": [&"drain",8,-2.2,13,SEA],
	&"waterspout": [&"spiral",6,3,13,ICE],
	# Seer
	&"barkskin_ward": [&"shield",6,.2,11,MOSS],
	&"blackthorn_staff": [&"thorn",7,.2,15,ROSE],
	&"cairn_burst": [&"crack",9,-.1,14,BONE],
	&"dust_scatter": [&"spark",13,.2,14,EARTH],
	&"gravel_storm": [&"rain",12,-.2,15,EARTH],
	&"grind": [&"spiral",8,1.4,11,EARTH],
	&"grove_circle": [&"leaf",10,2,14,MOSS],
	&"hawthorn_hedge": [&"thorn",9,-.3,14,MOSS],
	&"menhir_shot": [&"lance",4,.35,14,EARTH],
	&"pebble_shot": [&"rock",3,.7,8,EARTH],
	&"raise_ogham_stone": [&"wall",4,.1,12,EARTH],
	&"return_from_the_mound": [&"rise",9,1.4,14,ROSE],
	&"root_sweep": [&"cut",4,-1,15,MOSS],
	&"rootbind": [&"claw",6,1,13,MOSS],
	&"rowan_ward": [&"leaf",6,-.7,12,ROSE],
	&"sacred_grove": [&"crown",9,.7,16,MOSS],
	&"seed_pebble": [&"leaf",4,1.2,10,GOLD],
	&"stones_silence": [&"drain",5,-.25,11,EARTH],
	&"thorn_sling": [&"thorn",4,.7,12,MOSS],
	&"thornquake": [&"crack",11,.25,16,MOSS],
	&"walking_grove": [&"leaf",8,-1.2,14,MOSS],
	&"wayfinder_stone": [&"wave",3,.3,13,GOLD],
	&"willow_step": [&"wing",4,-.4,12,MOSS],
}
var contact := false
var lifetime := .0

func _ready() -> void:
	mesh = strokes
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	material_override = mat
	hide()
	set_process(false)


func start(light: OmniLight3D, owner_class: StringName, id: StringName) -> void:
	source = light
	hero = owner_class
	spell = id
	phase = 0
	set_process(true)


func land(id: StringName, at: Vector3, critical: bool) -> void:
	contact = true
	spell = id
	top_level = true
	global_position = at
	lifetime = .32 if critical else .22
	phase = 0
	set_process(true)


func _process(delta: float) -> void:
	strokes.clear_surfaces()
	if contact:
		phase += delta/lifetime
		var lens := get_viewport().get_camera_3d()
		if not lens or not get_parent().is_visible_in_tree() or lens.is_position_behind(global_position):
			phase = 1
		else:
			var extent := minf(3.3,lens.global_position.distance_to(global_position)*.46)
			global_basis = lens.global_basis.orthonormalized().scaled(Vector3.ONE*extent)
	elif is_instance_valid(source) and source.is_visible_in_tree():
		position = (get_parent() as Node3D).to_local(source.global_position)
	else:
		phase = 1
	if phase>=1 or not PATTERNS.has(spell):
		hide()
		set_process(false)
		return
	if not contact and position.z>-.16:
		hide()
		return
	show()
	opacity = smoothstep(0,.09,phase)*(1.0-smoothstep(.26,1,phase))
	strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_draw_pattern(PATTERNS[spell])
	strokes.surface_end()


func _sliver(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var wing := (b-a).cross(Vector3.BACK).normalized()*width
	var mid := a.lerp(b,.38)
	strokes.surface_set_color(Color(tint,opacity*.78))
	for p: Vector3 in [a,mid+wing,b,b,mid-wing,a]:
		strokes.surface_add_vertex(p)


func _draw_pattern(profile: Array) -> void:
	var motif: StringName = profile[0]
	var count: int = profile[1]
	var spin: float = profile[2]
	var radius: float = profile[3]*.01
	var tint: Color = profile[4]
	var t := phase
	var spread := 1.0-pow(1.0-t,2)
	for i in count:
		var u := (i+.5)/count
		var a := TAU*u+spin*t
		var dir := Vector3(cos(a),sin(a),0)
		var side := Vector3(-dir.y,dir.x,0)
		var p := dir*radius*(.33+.68*spread)
		var lift := Vector3.UP*radius
		var w := .0035 if contact else .0028
		if contact:
			# A burst travels outwards from confirmed damage, leaving the centre clear.
			var origin := dir*radius*(.49+.59*spread)
			var trail := origin+dir*radius*(.43-.32*t)
			if motif in [&"fork",&"crack",&"thorn"]:
				var bend := origin.lerp(trail,.4)+side*.019
				_sliver(origin,bend,w,tint)
				_sliver(bend,trail,w*.6,tint)
			elif motif in [&"wave",&"spiral",&"chain",&"shield",&"cut"]:
				_sliver(origin,origin+side*radius*.34,w*1.45,tint)
			else:
				_sliver(origin,trail-lift*t*t*.51,w*(2 if motif==&"rock" else 1),tint)
			continue
		match motif:
			&"rain",&"wall",&"rise":
				var h := .3+.7*absf(sin(i*4.1))
				p = Vector3((u-.5)*radius*2,h*radius*(spread-.58),0)
				if motif==&"rain": p.y = radius*(h-t*1.75)
				if motif==&"rise": p.x += sin(a)*.027
				_sliver(p,p+lift*h*(.78 if motif==&"wall" else .37),.009 if motif==&"wall" else w,tint)
			&"chain":
				p = Vector3(.036*sin(a),.16*(u-.5),-.18*u-.11*t)
				var dx := Vector3.RIGHT*(.005 if i%2 else .012)
				var dy := Vector3.UP*.016
				for sign_x: float in [-1,1]:
					_sliver(p-dy,p+dx*sign_x,.002,tint)
					_sliver(p+dx*sign_x,p+dy,.002,tint)
			&"claw",&"thorn",&"crown":
				var tip := p+dir*radius*.56+lift*.2
				if motif==&"claw": tip = p*.53+lift*.27
				if motif==&"crown": tip = p+lift*(.36+.22*(i%2))
				var bend := p.lerp(tip,.52)+side*.018
				_sliver(p,bend,.006,tint)
				_sliver(bend,tip,w,tint)
			&"cut",&"wave",&"spiral",&"drain",&"shield":
				var angle := a
				var distance := p.length()
				if motif==&"cut":
					angle = spin*(t*2-.8)+u*.38
					distance = radius*(.68+.4*u)
				if motif==&"wave": distance = radius*(.25+fmod(u+spread,1.0))
				if motif==&"drain" or motif==&"shield": distance = radius*(1-.63*spread)
				var arc := TAU/count*.72 if motif==&"shield" else (.91 if motif==&"cut" else 1.34)
				if motif==&"wave": arc = TAU
				var prev := Vector3(cos(angle),sin(angle),0)*distance
				var steps := 20 if motif==&"wave" else 6
				for j in range(1,steps+1):
					var f := float(j)/steps
					var b := angle+arc*f
					var next := Vector3(cos(b),sin(b),0)*distance*(1-.63*f if motif in [&"spiral",&"drain"] else 1.0)
					_sliver(prev,next,w*(1.5-f*.63),tint)
					prev = next
			&"fork",&"crack":
				var bend := p+dir*.026+side*.019*sin(i+phase*32)
				_sliver(p,bend,w,tint)
				_sliver(bend,p+dir*.065,w*.8,tint)
				_sliver(bend,bend+side*.035+dir*.02,w*.45,tint)
			&"wing",&"veil":
				for d: float in [-1,1]:
					var base := Vector3(d*radius*u,(1-u)*.04,0)
					var tip := base+Vector3(d*spread*.06,.11*sin(u*PI+t),0)
					_sliver(base,tip,.006 if motif==&"wing" else .012,tint)
			&"lance",&"streak":
				_sliver(p,p+Vector3.FORWARD*radius*(.55+u)+dir*.034,w,tint)
			&"leaf",&"rock":
				p += lift*(-.73*t*t if motif==&"rock" else .52*t)
				_sliver(p,p+side*.052,.011*(.28+.72*absf(cos(phase*8+i))),tint)
			&"spark":
				_sliver(p,p+dir*radius*(.12+u*.38)-lift*t*t*.61,w,tint)
