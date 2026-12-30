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
