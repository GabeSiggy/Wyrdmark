extends RefCounted
## Local Barrow Knight meshes. Coordinates in metres, +Y runs along the grip.
const BLUE := Color(0.115, 0.17, 0.21, 2 + Sculpt.Stuff.IRON)
const EDGE := Color(0.69, 0.76, 0.78, 2 + Sculpt.Stuff.IRON)
const STEEL := Color(0.34, 0.42, 0.48, 2 + Sculpt.Stuff.IRON)
const GILT := Color(0.76, 0.46, 0.18, 2 + Sculpt.Stuff.BRONZE)
const DARK := Color(0.047, 0.037, 0.032, 2 + Sculpt.Stuff.CLOTH)
const WRAP := Color(0.20, 0.075, 0.038, 2 + Sculpt.Stuff.CLOTH)
const GLASS := Color(0.045, 0.51, 0.38)
var s := Sculpt.new(310)


func _init() -> void:
	s.floor_dark = 0.0
	s.worn_edges = false


func _boss(at: Vector3, size: float) -> void:
	s.ball(Vector3(size, size, size * 0.44), at, BLUE, 0, 2)
	for i in 3:
		var points := []
		for j in 21:
			var t := j / 20.0
			var a := TAU * i / 3.0
			var p := Vector3(0.43, 0, 0) + Vector3.LEFT.rotated(Vector3.BACK, t * TAU) * (0.5 - t * 0.34)
			points.append(at + size * (p.rotated(Vector3.BACK, a) + Vector3.BACK * 0.43))
		s.tube(points, size * 0.064, size * 0.037, GILT, 6)
	var rim := []
	for j in 33:
		rim.append(at + size * (Vector3.RIGHT.rotated(Vector3.BACK, TAU * j / 32) + Vector3.BACK * 0.16))
	s.tube(rim, size * 0.075, size * 0.075, GILT, 8)


func sword() -> ArrayMesh:
	s.cyl(0.021, 0.024, 0.31, Vector3(0,-0.17,0), DARK, 16)
	for i in 21:
		s.cyl(0.024,0.023,0.013, Vector3(0,-0.17 + i * 0.014,0), WRAP, 16)
	for y: float in [-0.17, -0.14, 0.09, 0.114]:
		s.cyl(0.027, 0.028, 0.008, Vector3(0,y,0), GILT, 20)
	_boss(Vector3(0,-0.193,0), 0.043)
	for sign_x: float in [-1,1]:
		var arc := []
		for i in 17:
			var t := i / 16.0
			arc.append(Vector3(sign_x * t * 0.185, 0.135 + 0.038 * sin(t * PI * 1.35), 0))
		s.tube(arc, 0.029, 0.012, BLUE, 12)
		for i in arc.size():
			arc[i] += Vector3(0,0,0.029 - i * 0.001)
		s.tube(arc, 0.004, 0.002, GILT, 7)
		s.ball(Vector3(0.017,0.024,0.019), arc[-1] - Vector3.BACK * 0.013, GILT)
	# Paired bevels and recessed dark fuller. Leave the polished edges uninterrupted.
	var rows := [Vector2(0.056,0.145), Vector2(0.051,0.26), Vector2(0.039,0.82), Vector2(0.028,1.02), Vector2(0.001,1.17)]
	var cross := [Vector2(-1,0), Vector2(-0.78,0.53), Vector2(-0.32,1), Vector2(-0.24,0.6), Vector2(0.24,0.6), Vector2(0.32,1), Vector2(0.78,0.53), Vector2(1,0)]
	var colors := [EDGE, STEEL, EDGE, BLUE, EDGE, STEEL, EDGE]
	for side: float in [-1,1]:
		for i in rows.size()-1:
			var a: Vector2 = rows[i]
			var b: Vector2 = rows[i+1]
			for j in cross.size()-1:
				var u: Vector2 = cross[j]
				var v: Vector2 = cross[j+1]
				s.quad(_blade(a,u,side), _blade(a,v,side), _blade(b,v,side), _blade(b,u,side), colors[j])
	_boss(Vector3(0,0.151,0.022), 0.05)
	for i in 3:
		var at := Vector3(0,0.24+i*0.042,0.011)
		s.box(Vector3(0.018,0.018,0.006),at,GILT,Vector3(0,0,45))
		s.layer = Sculpt.Layer.GLOW
		s.box(Vector3(0.012,0.012,0.005),at + Vector3.BACK * 0.004,GLASS,Vector3(0,0,45))
		s.layer = Sculpt.Layer.SOLID
	return s.mesh(0.05,1.3)


func _blade(row: Vector2, section: Vector2, side: float) -> Vector3:
	return Vector3(row.x * section.x * side, row.y, side * section.y * row.x * 0.24)


func glove() -> ArrayMesh:
	s.ball(Vector3(0.056,0.077,0.048), Vector3(0.042,-0.003,0.009), DARK,0,2)
	for i in 4:
		# Curl the shorter fingers closer to the pommel and taper their plates.
		var q := Vector3(0.002*i,0.05-0.031*i,-0.001*i)
		var joints := [q + Vector3(0.054,0,-0.013), q + Vector3(0.021,0,-0.043),
			q + Vector3(-0.024,0,-0.038), q + Vector3(-0.042,0,0.002), q + Vector3(-0.02,0,0.034)]
		s.tube(joints,0.019,0.014,DARK,10)
		for j in 4:
			var a: Vector3 = joints[j]
			var b: Vector3 = joints[j+1]
			s.tube([a.lerp(b,0.04),a.lerp(b,0.91)],0.020-i*0.001,0.017-i*0.001,STEEL if j%2 else BLUE,10)
			s.ball(Vector3(0.018,0.016,0.017), b, BLUE,0,1)
			s.ball(Vector3.ONE * 0.004, b + Vector3(-0.009,0,0.014), GILT)
	s.tube([Vector3(0.063,-0.028,0.032),Vector3(0.038,0.019,0.055),Vector3(-0.007,0.048,0.061),Vector3(-0.044,0.033,0.032)],0.032,0.02,DARK,12)
	for i in 3:
		var at := Vector3(0.041-0.031*i,0.016+sin(i*1.25)*0.026,0.063-0.003*i)
		s.ball(Vector3(0.026,0.021,0.016),at,STEEL,0,2,Vector3(0,0,-32+23*i))
		s.ball(Vector3.ONE*0.005,at+Vector3.BACK*0.019,GILT)
	return s.mesh(0.05)


func bracer() -> ArrayMesh:
	# Local +Y goes from wrist to elbow.
	s.cyl(0.058,0.099,0.63,Vector3.ZERO,DARK,20)
	for i in 6:
		var p := Vector3.UP * (0.009+i*0.02)
		s.cyl(0.062+i*0.004,0.069+i*0.004,0.021,p,BLUE,24)
		s.cyl(0.063+i*0.004,0.064+i*0.004,0.003,p,GILT if i%3 == 0 else STEEL,24)
	s.cyl(0.083,0.097,0.245,Vector3.UP*0.13,BLUE,24)
	for y: float in [0.136,0.32]:
		var r := 0.086 + (y-0.136)*0.06
		s.cyl(r,r+0.002,0.029,Vector3.UP*y,WRAP,24)
		for a in 14:
			s.ball(Vector3.ONE*0.0045,Vector3.UP*(y+0.014)+Vector3.BACK.rotated(Vector3.UP,a*TAU/14)*r,GILT)
	_boss(Vector3(0,0.237,0.089),0.049)
	return s.mesh(0.05)
