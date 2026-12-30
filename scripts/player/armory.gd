extends RefCounted
## Local first-person studies, built in the existing socket's metre coordinates.
const IRON := Color(0.12,0.17,0.19,2 + Sculpt.Stuff.IRON)
const SILVER := Color(0.65,0.73,0.72,2 + Sculpt.Stuff.IRON)
const BRASS := Color(0.62,0.36,0.13,2 + Sculpt.Stuff.BRONZE)
const WOOD := Color(0.22,0.075,0.034,2 + Sculpt.Stuff.WOOD)
const HIDE := Color(0.065,0.035,0.021,2 + Sculpt.Stuff.CLOTH)
var s := Sculpt.new(411)


func _init() -> void:
	s.floor_dark = 0.0
	s.worn_edges = false


func heavy(kind: String) -> ArrayMesh:
	_wrap(-0.337,0.108)
	s.ball(Vector3(0.038,0.04,0.038),Vector3.DOWN*0.367,BRASS,0,2)
	var h := 0.345 if kind=="sword" else 0.845
	s.cyl(0.027,0.031,h-0.106,Vector3.UP*0.106,WOOD,16)
	for i in 6:
		var y := lerpf(0.12,h-0.02,i/5.0)
		s.cyl(0.036,0.035,0.013,Vector3.UP*y,BRASS,16)
	var root := Vector3.UP*h
	if kind=="hammer":
		s.box(Vector3(0.39,0.24,0.18),root+Vector3.UP*0.10,IRON)
		for i in 5:
			s.cyl(0.042+i*0.007,0.049+i*0.007,0.025,root+Vector3.UP*(i*0.025-0.14),BRASS if i%2==0 else IRON,12)
		for side: float in [-1,1]:
			for j in 4:
				s.tube([root+Vector3(side*0.028,-0.08,0.018*j),root+Vector3(side*0.096,-0.024,0.018*j),root+Vector3(side*0.17,-0.017,0.018*j)],0.009,0.005,BRASS,8)
			for i in 3:
				s.box(Vector3(0.033,0.26-i*0.03,0.20-i*0.022),root+Vector3(side*(0.19+i*0.031),0.10,0),BRASS if i==0 else SILVER)
	elif kind=="axe":
		for side: float in [-1,1]:
			for i in 16:
				var t := i/15.0
				var a := root+Vector3(0,0.2*t,0)
				var b := root+Vector3(side*(0.305-0.068*sin(t*PI)),0.48*t-0.17,0)
				s.tube([a,b],0.039,0.017,IRON,8)
				if i>0:
					var u := (i-1)/15.0
					s.tube([root+Vector3(side*(0.305-0.068*sin(u*PI)),0.48*u-0.17,0),b],0.018,0.018,SILVER,7)
	else:
		var length := 1.36-h
		for side: float in [-1,1]:
			var edge := []
			for i in 25:
				var t := i/24.0
				var bend := 0.115*t*t if kind=="glaive" else 0.0
				var width := (0.064+0.035*sin(PI*t))*(1.0-pow(t,5))
				var at := root+Vector3(bend,length*t,0)
				edge.append(at+Vector3.RIGHT*side*width)
				if i>0:
					for face: float in [-1,1]:
						var spine := Vector3.BACK*face*0.023
						var prev: Vector3 = (edge[i-1] as Vector3)
						var u := (i-1)/24.0
						var center := root+Vector3(0.115*u*u if kind=="glaive" else 0.0,length*u,0)
						s.quad(prev,edge[i],at+spine,center+spine,IRON)
			s.tube(edge,0.009,0.003,SILVER,7)
			s.tube([root,root+Vector3(side*0.16,0.015,0),root+Vector3(side*0.23,0.13,0)],0.027,0.004,BRASS,9)
	# A hollow bronze death mask with a row of iron teeth and hooked horns.
	var mask := root+Vector3(0,0.035 if kind=="hammer" else 0.086,0.105 if kind=="hammer" else 0.043)
	s.ball(Vector3(0.086,0.092,0.036),mask,BRASS,0.035,2)
	for side: float in [-1,1]:
		var eye := mask+Vector3(side*0.033,0,0.028)
		s.ball(Vector3(0.023,0.016,0.009),eye,HIDE,0,2,Vector3(0,0,side*22))
		s.tube([eye,eye+Vector3(side*0.055,0.054,0),eye+Vector3(side*0.088,0.13,-0.03),eye+Vector3(side*0.062,0.18,-0.036)],0.019,0.001,BRASS,9)
	for i in 7:
		s.cyl(0.003,0.009,0.048+0.012*(i%2),mask+Vector3((i-3)*0.013,-0.098,0.026),SILVER,7)
	return s.mesh(0.10)


func _wrap(lo: float, hi: float) -> void:
	s.cyl(0.022,0.021,hi-lo,Vector3.UP*lo,HIDE,16)
	for sign_x: float in [-1,1]:
		var braid := []
		for i in 145:
			var t := i/144.0
			var a := sign_x*t*TAU*7.0
			braid.append(Vector3(cos(a)*0.022,lerpf(lo,hi,t),sin(a)*0.022))
		s.tube(braid,0.0017,0.0017,WOOD,5)
	for y: float in [lo,hi]:
		s.cyl(0.026,0.026,0.009,Vector3.UP*y,BRASS,18)


func rapier() -> ArrayMesh:
	_wrap(-0.116,0.112)
	s.ball(Vector3(0.032,0.042,0.032),Vector3.DOWN*0.14,BRASS,0,2)
	s.cyl(0.02,0.001,0.98,Vector3.UP*0.115,SILVER,4)
	for side: float in [-1,1]:
		s.tube([Vector3.ZERO+Vector3.UP*0.125,Vector3(side*0.09,0.13,0),Vector3(side*0.15,0.16,0)],0.014,0.006,BRASS,10)
		for strand in 3:
			var loop := []
			for i in 25:
				var a := PI*i/24.0
				loop.append(Vector3(-0.09*sin(a),0.123*cos(a),side*0.072*sin(a)*(strand*0.5+0.15)))
			s.tube(loop,0.006,0.004,BRASS if strand!=1 else IRON,8)
		var shell := []
		for i in 33:
			var a := TAU*i/32.0
			shell.append(Vector3(0.078*cos(a),0.126+0.024*sin(a),side*0.049*(1+sin(a))))
		s.tube(shell,0.005,0.005,BRASS,8)
	return s.mesh(0.12)


func pistol() -> ArrayMesh:
	_wrap(-0.09,0.08)
	s.tube([Vector3(0,-0.11,0.032),Vector3(0,-0.08,0),Vector3(0,0.088,0),Vector3(0,0.106,-0.23)],0.026,0.019,WOOD,14)
	s.ball(Vector3(0.033,0.024,0.039),Vector3(0,-0.11,0.032),BRASS,0,2)
	s.tube([Vector3(0,0.127,0.045),Vector3(0,0.127,-0.31)],0.025,0.018,IRON,12)
	for z: float in [0.03,-0.047,-0.205,-0.291,-0.31]:
		s.cyl(0.026,0.026,0.009,Vector3(0,0.127,z),BRASS,16,Vector3(-90,0,0))
	s.cyl(0.014,0.014,0.002,Vector3(0,0.127,-0.319),HIDE,16,Vector3(-90,0,0))
	s.tube([Vector3(0.021,0.105,-0.02),Vector3(0.028,0.171,0.025),Vector3(0.028,0.18,-0.02)],0.012,0.008,BRASS,9)
	s.box(Vector3(0.025,0.018,0.03),Vector3(0.028,0.18,-0.025),IRON)
	s.tube([Vector3(0,0.08,-0.084),Vector3(0,0.014,-0.08),Vector3(0,0.014,-0.026)],0.005,0.006,BRASS,8)
	return s.mesh(0.08)


func staff() -> ArrayMesh:
	# Keep the focus centred on HandArcs' launch point.
	s.cyl(0.018,0.026,1.25,Vector3.DOWN*0.69,WOOD,16)
	_wrap(-0.13,0.13)
	for y: float in [-0.68,0.16,0.4,0.48,0.515,0.54]:
		s.cyl(0.031,0.029,0.014,Vector3.UP*y,BRASS,16)
	for i in 3:
		var horn := []
		for j in 33:
			var t := j/32.0
			var a := TAU*i/3.0+t*1.25
			var r := 0.024+0.095*sin(PI*t*0.88)
			horn.append(Vector3(r*cos(a),0.49+t*0.39,r*sin(a)))
		s.tube(horn,0.022,0.002,BRASS,10)
		for k in [8,13,18]:
			s.ball(Vector3.ONE*0.016,horn[k],IRON)
	for i in 3:
		var center := Vector3.UP*0.72+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.0)*0.048
		var axis := Vector3.UP.rotated(Vector3.BACK,0.16*(i-1))
		var turn := Vector3(0,0,rad_to_deg(0.16*(i-1)))
		var glass := Color(0.08,0.38+0.09*i,0.52,2 + Sculpt.Stuff.IRON)
		s.cyl(0.002,0.024,0.067,center-axis*0.07,glass,5,turn)
		s.cyl(0.024,0.001,0.105,center+axis*0.003,glass,5,turn)
		s.layer = Sculpt.Layer.GLOW
		s.cyl(0.024,0.024,0.006,center-axis*0.003,Color.WHITE,5,turn)
		s.ball(Vector3.ONE*0.006,center+axis*0.105,Color.WHITE)
		s.layer = Sculpt.Layer.SOLID
	return s.mesh(0.12)


func relic(binder: bool) -> ArrayMesh:
	var bark := Color(0.27,0.15,0.072,2+Sculpt.Stuff.BARK)
	var red := Color(0.47,0.032,0.046,2+Sculpt.Stuff.CLOTH)
	var leaf := Color(0.16,0.33,0.066,2+Sculpt.Stuff.CLOTH)
	var crown := Vector3.UP*0.69
	s.cyl(0.017,0.024,1.14,Vector3.DOWN*0.66,IRON if binder else bark,16)
	_wrap(-0.13,0.13)
	for i in 3:
		var strand := []
		for j in 48:
			var a := TAU*(i/3.0+j/34.0)
			strand.append(Vector3(0.023*cos(a),0.14+j*0.007,0.023*sin(a)))
		s.tube(strand,0.006,0.011,red if binder else WOOD,7)
	for y: float in [0.144,0.427,0.45,0.467]:
		s.cyl(0.035,0.035,0.011,Vector3.UP*y,BRASS,16)
	for side: float in [-1,1]:
		var bow := []
		for j in 33:
			var t := j/32.0
			var width := 0.154*sin(t*PI)
			bow.append(Vector3(side*width,0.46+t*0.41,0.024*sin(TAU*t)))
		s.tube(bow,0.026,0.01,IRON if binder else bark,10)
		for k in [8,13,18,23]:
			var at: Vector3 = bow[k]
			if binder:
				s.ball(Vector3.ONE*0.019,at,BRASS,0,2)
				s.tube([at,at+Vector3(side*0.044,0.048,0)],0.013,0.001,BRASS,8)
			else:
				s.tube([at,at+Vector3(side*0.067,0.042,0.025)],0.008,0.002,WOOD,7)
				s.ball(Vector3(0.022,0.056,0.009),at+Vector3(side*0.058,0.044,0.025),leaf,0.08,1,Vector3(10,k*3,-side*55))
				for m in 3:
					s.ball(Vector3.ONE*0.012,at+Vector3(side*(0.033+m*0.012),0.016*m,0.043),red)
	if binder:
		s.tube([Vector3.UP*0.87,Vector3.UP*0.731],0.007,0.007,red,9)
		s.ball(Vector3.ONE*0.023,Vector3.UP*0.748,BRASS)
		s.cyl(0.087,0.061,0.04,Vector3.UP*0.58,BRASS,22)
		s.cyl(0.061,0.049,0.09,Vector3.UP*0.62,IRON,22)
		s.ball(Vector3(0.05,0.035,0.05),Vector3.UP*0.71,BRASS)
		for i in 14:
			s.ball(Vector3.ONE*0.008,Vector3.UP*0.65+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/14.0)*0.057,BRASS)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3.ONE*0.022,Vector3.UP*0.561,Color(0.98,0.2,0.32))
	else:
		for i in 3:
			var r := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.0)
			s.tube([Vector3.UP*0.475,crown+r*0.068-Vector3.UP*0.045,crown+r*0.061+Vector3.UP*0.022],0.019,0.002,BRASS,9)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3(0.046,0.074,0.046),crown,Color(0.66,0.84,0.16),0.05,2)
	return s.mesh(0.09,0.85)
