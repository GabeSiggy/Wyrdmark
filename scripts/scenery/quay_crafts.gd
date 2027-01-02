extends RefCounted
## One trade per stopping place. Everything sits outside the running line.
const U := LayoutMixes.UPPER
const OAK := Props.DARK_WOOD
const ASH := Props.PALE_WOOD
const BRASS := Props.BRONZE
const TWINE := Props.ROPE
const GREEN := Color("247774")
const RED := Color("993f31")
const LINEN := Color("dfc99a")
var s := Sculpt.new(401)

func build(root: Node3D) -> void:
	_creel(Vector3(-7.62,0,203.2),28,1.02)
	_creel(Vector3(-7.91,0,202.39),-15,0.77)
	_creel(Vector3(-3.5,0,200.65),-32,0.85)
	s.commit(root,0.33,2.0,false)
	s = Sculpt.new(402)
	_keys()
	s.commit(root,0.33,2.0,false)
	s = Sculpt.new(403)
	_gauge()
	s.commit(root,0.33,2.0,false)
	s = Sculpt.new(404)
	_ferry()
	s.commit(root,0.33,2.0,false)
	s = Sculpt.new(405)
	_scales()
	s.commit(root,0.33,2.0,false)
	s = Sculpt.new(406)
	# A long copper speaking trumpet at the last gate.
	s.begin(Vector3(154,U,-23.6),-36)
	s.cyl(0.46,0.22,0.18,Vector3.ZERO,OAK)
	s.cyl(0.11,0.09,1.22,Vector3.UP*0.18,BRASS)
	s.cyl(0.07,0.43,1.13,Vector3(0,1.29,-0.36),BRASS,16,Vector3(74,0,0))
	s.cyl(0.36,0.36,0.02,Vector3(0,1.61,0.73),OAK,16,Vector3(74,0,0))
	s.end()
	s.commit(root,0.33,2.0,false)

func _line(a: Vector3,b: Vector3,r: float,c: Color) -> void:
	s.tube([a,b],r,r,c,6)

func _rim(at: Vector3,r: float,width: float,c: Color,flat:=false) -> void:
	var path := []
	for j in 21:
		var a := TAU*j/20
		path.append(at+r*(Vector3(cos(a),0,sin(a)) if flat else Vector3(cos(a),sin(a),0)))
	s.tube(path,width,width,c,5)

func _creel(at: Vector3,turn: float,size: float) -> void:
	s.begin(at,turn,size)
	for j in 18:
		var a := TAU*j/18
		var v := Vector3(cos(a),0,sin(a))
		s.tube([0.43*v,0.47*v+Vector3.UP*0.38,0.29*v+Vector3.UP*0.79,0.16*v+Vector3.UP*0.55],0.019,0.012,ASH,5)
	for j in 12:
		var h := 0.03+j*0.068
		_rim(Vector3.UP*h,0.43+0.105*minf(h,0.38)-0.44*maxf(0,h-0.38),0.024 if j%5==0 else 0.014,TWINE,true)
	_rim(Vector3.UP*0.79,0.29,0.03,ASH,true)
	s.tube([Vector3(-0.27,0.76,0),Vector3(-0.17,1.05,0),Vector3(0.14,1.07,0),Vector3(0.28,0.76,0)],0.022,0.022,TWINE)
	s.ball(Vector3(0.12,0.17,0.12),Vector3(0.4,0.61,0.1),RED)
	s.end()

func _keys() -> void:
	s.begin(Vector3(-11.55,0.72,193.54),0)
	s.box(Vector3(1.88,1.83,0.32),Vector3(0,1.7,-0.09),OAK)
	for row in 3:
		var h := 1.25+row*0.54
		s.box(Vector3(1.95,0.066,0.12),Vector3(0,h+0.25,0.1),ASH)
		for i in 6:
			if (i+row*3)%5==1:
				continue
			var top := Vector3((i-2.5)*0.3,h+0.14,0.16)
			_rim(top,0.074,0.019,BRASS)
			var end := top-Vector3.UP*(0.21+0.05*((i+row)%3))
			_line(top-Vector3.UP*0.06,end,0.022,BRASS)
			for j in 2:
				s.box(Vector3(0.09,0.028,0.034),end+Vector3(0.04,j*0.058,0),BRASS)
	s.end()
	# Sealed pigeonholes under the stairside window.
	s.begin(Vector3(-6.61,0.72,193.65),-9)
	s.box(Vector3(1.84,2.24,0.39),Vector3.UP*1.12,OAK)
	for i in 4:
		for j in 7:
			var at := Vector3((i-1.5)*0.445,j*0.305+0.19,0.21)
			at.z += 0.17 if (i+j*4)%9==0 else 0.0
			s.box(Vector3(0.415,0.27,0.35),at,Props.WOOD)
			s.box(Vector3(0.2,0.092,0.016),at+Vector3.BACK*0.18,LINEN)
			s.ball(Vector3.ONE*0.043,at+Vector3(0,-0.049,0.2),RED)
	s.end()

func _gauge() -> void:
	s.begin(Vector3(4.04,U,131.7),90)
	s.box(Vector3(0.65,3.9,0.14),Vector3.UP*1.95,OAK)
	for i in 22:
		s.box(Vector3(0.42 if i%4==0 else 0.18,0.043,0.035),Vector3(-0.06,0.23+0.151*i,0.087),LINEN if i<15 else RED)
	s.box(Vector3(0.94,0.13,0.18),Vector3(0,2.52,0.12),BRASS)
	_rim(Vector3(0,3.6,0.12),0.27,0.047,BRASS)
	s.end()
	# A stopped float under a bronze pulley, with a heavy stone counterweight.
	_line(Vector3(3.61,U+4,130.4),Vector3(5.02,U+4,130.4),0.09,OAK)
	_rim(Vector3(4.54,U+3.68,130.4),0.29,0.062,BRASS)
	for side: int in [-1,1]:
		var base := Vector3(4.54+side*0.29,U+(2.1 if side==1 else 0.34),130.4)
		_line(base,Vector3(base.x,U+3.71,base.z),0.026,TWINE)
		s.ball(Vector3(0.19,0.29,0.19),base,GREEN if side==1 else RED)
		_rim(base,0.2,0.028,BRASS,true)

func _ferry() -> void:
	# Toll chimes cut to unequal lengths, hung over the drop.
	var beam := Vector3(-10.44,U+3.85,72.5)
	_line(beam+Vector3.FORWARD*2,beam+Vector3.BACK*2,0.11,OAK)
	for side: int in [-1,1]:
		var hook := beam+Vector3.BACK*1.86*side
		_line(hook,hook+Vector3.UP*2.86,0.038,TWINE)
	for i in 9:
		var hook := beam+Vector3.BACK*(i-4)*0.41
		var at := hook-Vector3.UP*(0.71+0.44*sin(i*1.5))
		_line(hook,at,0.02,TWINE)
		s.cyl(0.156,0.061,0.33,at-Vector3.UP*0.32,BRASS,10)
		s.ball(Vector3.ONE*0.048,at-Vector3.UP*0.352,ASH)
		if i%2==0:
			_line(at-Vector3.UP*0.36,at-Vector3.UP*0.66,0.014,TWINE)
			s.box(Vector3(0.03,0.23,0.135),at-Vector3.UP*0.77,LINEN,Vector3(0,i*9,9))
	for i in 3:
		var p := Vector3(-9.96,U,69.4-i*0.44)
		_line(p,p+Vector3(0,2.58+i*0.21,0.54),0.04,ASH)
		s.ball(Vector3(0.055,0.46,0.143),p+Vector3(0,0.47,0.1),GREEN if i==1 else RED,0,1,Vector3(11,0,0))

func _scales() -> void:
	s.begin(Vector3(16.32,U+0.88,32.64),-29)
	s.cyl(0.24,0.13,0.12,Vector3.ZERO,BRASS)
	s.cyl(0.052,0.034,1.14,Vector3.UP*0.11,BRASS)
	_rim(Vector3.UP*1.25,0.118,0.027,BRASS)
	_line(Vector3(-0.62,1.07,0),Vector3(0.62,0.91,0),0.038,BRASS)
	for side: int in [-1,1]:
		var pan := Vector3(0.6*side,0.39-0.08*side,0)
		s.cyl(0.11,0.248,0.067,pan,BRASS,18)
		for i in 3:
			_line(pan+Vector3.UP*0.6,pan+Vector3(cos(i*TAU/3)*0.245,0.064,sin(i*TAU/3)*0.245),0.01,TWINE)
		if side==1:
			s.cyl(0.11,0.074,0.14,pan+Vector3.UP*0.064,OAK)
	s.end()
	# Coloured skeins hung on a drying frame beyond the scales.
	for j in 2:
		_line(Vector3(18.7,U+2.3+j*1.26,31.84),Vector3(23.7,U+2.3+j*1.26,31.84),0.062,OAK)
	for i in 13:
		var p := Vector3(18.95+i*0.364,U+3.58,31.88)
		var h := 0.92+0.26*sin(i*4.0)
		s.tube([p,p+Vector3(0.02,-h,0.19),p+Vector3(0.08,-h-0.18,0.2),p+Vector3(0.19,-h,0.18),p+Vector3(0.2,0,0)],0.072,0.067,[RED,LINEN,GREEN][i/4%3],7)
