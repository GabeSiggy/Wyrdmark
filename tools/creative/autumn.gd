extends MultiMeshInstance3D
## One local clock drives drift, fall and tumble. Pauses never advance hidden phases.
const COUNT := 290
const TINT := [Color("e99927"),Color("bf4218"),Color("f6bb4f"),Color("91301a")]
var clock := 0.0
var cycle := 0.0
var mode := 0 # automatic, hold, continuous, off
var seeds: Array[Vector4] = []

func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var widths := [.001,.003,.024,.035,.029,.045,.054,.043,.056,.049,.038,.044,.032,.019,.021,.009,.001]
	for j in 16:
		var x := (j-8)*.014
		var mid := Vector3(x,x*x,0)
		var tip := Vector3(x+.014,(x+.014)*(x+.014),0)
		for side in [-1,1]:
			var a := mid+Vector3(0,widths[j]*.39,side*widths[j])
			var b := tip+Vector3(0,widths[j+1]*.39,side*widths[j+1])
			for v in [mid,a,b,mid,b,tip]:
				st.set_color(Color.WHITE if side==1 else Color(.69,.58,.5))
				st.set_uv(Vector2(v.x,v.z))
				st.add_vertex(v)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("autumn.gdshader")
	st.set_material(mat)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = st.commit()
	multimesh.instance_count = COUNT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-16,-2,-14),Vector3(32,13,28))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3147
	for i in COUNT:
		seeds.append(Vector4(rng.randf(),rng.randf_range(-10,10),rng.randf_range(6,12),rng.randf()*TAU))
		multimesh.set_instance_color(i,TINT[i%4].srgb_to_linear())
	_pose()

func toggle() -> String:
	mode = (mode+1)%4
	visible = mode != 3
	return ["Auto","Frozen","Flow","Off"][mode]

func _process(dt: float) -> void:
	if mode == 1 or mode == 3: return
	if mode == 0:
		cycle = fmod(cycle+dt,10.)
		if cycle >= 5. and cycle < 7.2: return
	clock += dt
	_pose()

func _pose() -> void:
	for i in COUNT:
		var seed := seeds[i]
		var u := fmod(seed.x + clock/seed.z,1.)
		var wave := seed.w+clock*(1.12+.14*(seed.z-6.))
		var x := lerpf(-13,13,u)+1.6*sin(wave*.64)
		var y := (1.-u)*5.6+.36*sin(wave*1.4)+.7*cos(seed.w)+.6
		var z := seed.y+1.4*cos(wave*.71)
		if i%3 == 0:
			# Lower crosswind curls up the arch, then settles on the far side.
			y = 1.6+.72*sin(wave*.83)+.49*sin(2.*wave)+.08*x
			z = .52*seed.y+2.1*cos(wave*.62)-1.
		var size := (.78+.36*sin(seed.w)) * smoothstep(0,.12,u) * smoothstep(1,.89,u)
		var spin := Basis.from_euler(Vector3(wave*1.8,seed.w+clock,1.2*sin(wave)+u*TAU))
		multimesh.set_instance_transform(i,Transform3D(spin.scaled(Vector3.ONE*size),Vector3(x,y,z)))
