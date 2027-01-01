extends MeshInstance3D
## Short local release accents in grip-space metres. The parent rig places the light first.
var strokes := ImmediateMesh.new()
var source: OmniLight3D
var hero: StringName
var spell: StringName
var phase := 1.0
var opacity := 0.0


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


func _process(_delta: float) -> void:
	strokes.clear_surfaces()
	if phase>=1 or not is_instance_valid(source) or not source.is_visible_in_tree():
		hide()
		set_process(false)
		return
	position = (get_parent() as Node3D).to_local(source.global_position)
	# Avoid the near plane when the raised hand passes the camera.
	if position.z>-.16:
		hide()
		return
	show()
	opacity = smoothstep(0,.09,phase)*(1.0-smoothstep(.26,1,phase))
	strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	match hero:
		&"wreck_captain": _salt()
		&"ogham_seer": _leaves()
		&"barrow_knight": _shards()
		&"stormcaller": _storm()
	strokes.surface_end()


func _sliver(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var wing := (b-a).cross(Vector3.BACK).normalized()*width
	var mid := a.lerp(b,.38)
	strokes.surface_set_color(Color(tint,opacity*.78))
	for p: Vector3 in [a,mid+wing,b,b,mid-wing,a]:
		strokes.surface_add_vertex(p)


func _salt() -> void:
	var gun := spell in AbilityData.PISTOL_SHOTS
	var guard := spell in [&"hold_fast",&"batten_down"]
	var count := 12 if spell==&"black_broadside" else 8
	for i in count:
		var a := TAU*i/count
		var dir := Vector3(cos(a),sin(a),0)
		var tint := Color("ffad47") if gun or spell==&"black_broadside" else Color("79e1ce")
		if gun:
			var p := dir*(.02+phase*.135)+Vector3.DOWN*.07*phase*phase
			_sliver(p,p+dir*(.046-.04*phase),.0025,tint)
		elif guard:
			var p := dir*(.165-.094*phase)
			_sliver(p,p+dir.cross(Vector3.BACK)*.055,.006,tint)
		else:
			var p := dir*(.042+.069*phase)+Vector3.UP*(phase-.35)*(.15+.05*(i%3))
			_sliver(p,p+Vector3.UP*.048+dir*.018,.003,tint)


func _leaves() -> void:
	var thorns := spell in [&"thorn_sling",&"blackthorn_staff",&"rootbind"]
	var stone := spell in [&"grind",&"gravel_storm",&"pebble_shot",&"raise_ogham_stone"]
	for i in 7:
		var a := TAU*i/7+phase*(.4 if thorns else 2.3)
		var dir := Vector3(cos(a),sin(a),0)
		var p := dir*(.047+phase*.115)+Vector3.DOWN*(.09*phase*phase if stone else -.06*phase)
		var tip := p+dir*.065 if thorns else p+Vector3(-sin(a),cos(a),0)*(.022 if stone else .044)
		var width := .003 if thorns else .009*(.25+.75*absf(cos(phase*7+i)))
		_sliver(p,tip,width,Color("dfb484") if stone else Color("a0df60"))


func _shards() -> void:
	var chains := spell in [&"barrow_chains",&"long_shackle"]
	for i in 7:
		var p := Vector3((i-3)*.033,.12*phase-.012*absf(i-3),-.025*i)
		if chains:
			p = Vector3(.017*sin(i+phase*6),.01,-.06*i-.22*phase)
		_sliver(p,p+Vector3.UP*(.028+.029*(i%2)),.008,Color("ffd799"))


func _storm() -> void:
	var rain := spell in [&"drench",&"rain_ward",&"downpour",&"brine_lance",&"tidal_surge"]
	for i in 6:
		var a := TAU*i/6+phase*.7
		var dir := Vector3(cos(a),sin(a),0)
		var p := dir*(.05+.07*phase)
		if rain:
			p.y += .075-.17*phase*phase
			_sliver(p,p+Vector3.DOWN*.048,.004,Color("80d9ff"))
		else:
			var kink := p+dir*.027+dir.cross(Vector3.BACK)*.019*sin(i+phase*32)
			_sliver(p,kink,.0025,Color("a4ceff"))
			_sliver(kink,p+dir*.055,.002,Color("e0faff"))
