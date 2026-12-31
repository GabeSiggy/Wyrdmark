extends RefCounted
## A spout, three breaking strands, beads of spray and a ripple in one GPU surface.
static func vertex(st:SurfaceTool,p:Vector3,u:float,v:float)->void:
	st.set_uv(Vector2(u,v))
	st.set_color(Color.WHITE)
	st.set_normal(Vector3.UP)
	st.add_vertex(p)

static func pour(mesh:ArrayMesh)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 3:
		for i in 20:
			for k in 6:
				for v:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var t:float=(i+v.y)/20.
					var a:float=(k+v.x)*TAU/6.
					var r:float=(.049 if not j else .022)*(1.-.56*t)
					var p:=Vector3((j-1)*(.046+.039*t),2.65-2.61*t*t,.63+.57*t+.043*j*t)
					vertex(st,p+Vector3(cos(a),sin(a)*(1.-t),sin(a)*t)*r,t,j*.28+cos(a)*.1)
	for i in 36:
		var angle:=i*2.4
		for v:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var pos:=Vector3(0,.04,1.24)+Vector3(cos(angle),0,sin(angle))*(v.x-.5)*.026+Vector3.UP*v.y*.045
			vertex(st,pos,i*.327,2.+i*.035)
	for k in 24:
		for v:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var a:float=(k+v.x)*TAU/24.
			vertex(st,Vector3(0,.026,1.24)+Vector3(cos(a),0,sin(a))*.32*v.y,v.y,5.)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("rainfall.gdshader")
	st.set_material(mat)
	st.commit(mesh)
