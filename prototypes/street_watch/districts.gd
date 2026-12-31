extends RefCounted
## Street Watch only. Build solids before WalkMap and batch the trim with the street.
const TIMBER := Color(.29,.16,.095,2 + Sculpt.Stuff.WOOD)
const ROPE := Color(.64,.48,.29,2 + Sculpt.Stuff.ROPE)
const BRASS := Color(.91,.54,.19,2 + Sculpt.Stuff.BRONZE)
const IRON := Color(.16,.21,.22,2 + Sculpt.Stuff.IRON)
const CLOTH := [Color(.06,.56,.51,2 + Sculpt.Stuff.CLOTH), Color(.68,.13,.075,2 + Sculpt.Stuff.CLOTH), Color(.53,.17,.74,2 + Sculpt.Stuff.CLOTH)]
# Centre of the alley, rotation about Y. Open at both ends.
const REFUGES := [Vector3(-48.5,0,-2), Vector3(15,90,-48.5), Vector3(15,90,48.5)]

const EXIT_OFFSET := 1.18
const TURN := 3.35

static func inward(p: Vector3) -> Vector3:
	return Vector3.RIGHT if p.y==0 else Vector3.FORWARD * signf(p.z)


static func build(kit: LayoutKit, seals: Array, weather) -> void:
	for p: Vector3 in REFUGES:
		var centre := Vector3(p.x,-14,p.z)
		_alley(weather,kit,centre,p.y,5.,11.,-1)
		# Turn behind the shutter. A straight tunnel leaves the player in sight.
		var along := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(p.y))
		for side: float in [-1.,1.]:
			var end := centre + along * side * TURN
			kit.wall(end - inward(p)*.31, end + inward(p)*2.1, 4.15, .48,0)
			# A return wall masks the inner recess from a pursuer at the mouth.
			var corner := end - inward(p)*.13
			kit.wall(corner,corner-along*side*2.,4.15,.36,0)
			kit.s.begin(end + inward(p)*.9,p.y)
			for h in [.35,2.85,4.1]:
				kit.s.box(Vector3(2.45,.18,.53),Vector3.UP*h,TIMBER)
			for j in [-1.,1.]:
				kit.s.box(Vector3(.15,3.9,.54),Vector3(float(j)*1.11,2.,0.),TIMBER)
			kit.s.box(Vector3(1.5,.18,.51),Vector3.UP*1.85,Color("7ee6cd"))
			kit.s.end()
	# Narrow the approach to the market and the open northern cloth walk.
	_alley(weather,kit,Vector3(-91,-14,29),-45.,5.8,10.,0)
	_alley(weather,kit,Vector3(42,-14,-98),90.,5.6,15.,2)
	for i in 3:
		_alley(weather,kit,seals[i],0. if i==0 else 90.,6.9,13.,i)
	# Existing tenements already enclose this cut. Only dress the span overhead.
	for z in [-77.,-86.,-95.]:
		_span(weather,kit.s,Vector3(-70,-14,z),0.,6.2,1,false)


static func _alley(weather,kit: LayoutKit, at: Vector3, yaw: float, width: float, length: float, district: int) -> void:
	var s := kit.s
	var basis := Basis(Vector3.UP,deg_to_rad(yaw))
	var half := length*.5
	var cloth: Color = CLOTH[maxi(0,district)]
	for side: float in [-1.,1.]:
		var foot := at + basis.x * side * width*.5
		var extent := basis.z*half
		kit.wall(foot-extent,foot+extent,4.55,.8,0)
		if district>=0:
			var shelf := foot - basis.x * side * .83
			kit.wall(shelf-extent,shelf+extent,1.,.95,0)
		s.begin(foot,yaw if side<0 else yaw+180.)
		for h in [.25,1.1,3.1,4.42]:
			s.box(Vector3(1.,.21,length),Vector3(0,h,0),TIMBER)
		for j in 5:
			var z := lerpf(.25-half,half-.25,j*.25)
			s.box(Vector3(1.,4.8,.24),Vector3(0,2.4,z),TIMBER)
			s.box(Vector3(1.06,.18,.27),Vector3(0,2.85,z),BRASS)
		for j in 4:
			var z := (j-1.5)*(length-.5)*.25
			s.begin(Vector3(.41,0,z))
			if district<0:
				# Shutters from the old toll booths, barred from the inside.
				for k in 6:
					s.box(Vector3(.1,1.7,.34),Vector3(0,2.,(k-2.5)*.36),TIMBER.lightened(k*.022))
				s.box(Vector3(.13,.21,2.4),Vector3(.1,2,0),IRON,Vector3(28,0,0))
			else:
				_stall(s,district,j,side)
			s.end()
		# A striped, sloping canopy overhangs the lane above head height.
		if district>=0:
			for k in 5:
				var lip := foot - basis.x*side*1.77 + basis.z*((k-2)*length*.185)
				weather.gutter(lip + Vector3.UP*3.08)
		var strips := ceili(length/.72)
		for j in strips:
			var z := (j+.5)*length/strips-half
			var canvas := TIMBER if district<0 else (cloth if j%3 else cloth.lightened(.33))
			s.box(Vector3(2.15,.12,length/strips+.01),Vector3(.72,3.76,z),canvas,Vector3(0,0,-19))
			s.box(Vector3(.08,.30+.07*(j%3),length/strips),Vector3(1.71,3.27,z),canvas)
		s.end()
	for z in [-half+.4,half-.4]:
		_span(weather,s,at + basis.z*z,yaw,width,district,false)
	if district>=0:
		_span(weather,s,at,yaw,width,district,true)


static func _stall(s: Sculpt, district: int, j: int, side: float) -> void:
	s.box(Vector3(1.05,.14,2.25),Vector3(.38,1.,0),TIMBER)
	for z in [-.95,.95]:
		s.box(Vector3(.12,1.,.12),Vector3(.78,.5,z),TIMBER)
	# One interrupted job on each side breaks the rhythm of stocked stalls.
	if (side<0 and j==2) or (side>0 and j==0):
		if district==0:
			# An empty drying frame and a crate abandoned on its side.
			s.begin(Vector3(.42,1.48,0),14.,1.,Vector2(0.,90.))
			for i in 4:
				s.box(Vector3(.75,.13,1.15),Vector3(0,i*.18,0),TIMBER.lightened(.17))
			s.end()
			for k in 3:
				s.tube([Vector3(.3,3.,-.6+k*.6),Vector3(.3,2.1+k*.19,-.6+k*.6)],.035,.035,ROPE)
		elif district==1:
			# A broken bell awaiting its replacement clapper.
			s.begin(Vector3(.36,1.48,-.2),0.,.42,Vector2(90.,0.))
			_bell(s,Vector3.ZERO,1.)
			s.end()
			s.tube([Vector3(.33,1.19,-.9),Vector3(.33,1.19,-.22)],.05,.05,IRON)
			s.ball(Vector3.ONE*.17,Vector3(.33,1.22,-.81),BRASS)
		else:
			# Rolled bolts in the colours of the drying line.
			for k in 4:
				var at := Vector3(.12+(k%2)*.37,1.25+floorf(k*.5)*.37,-.79)
				s.cyl(.18,.18,1.58,at,CLOTH[2].lightened(k*.13),10,Vector3(90,0,0))
		return
	match district:
		0:
			# A deserted fish counter. Split baskets and hanging silver catch.
			for i in 4:
				var z := (i-1.5)*.48
				var y := 1.95+.15*((i+j)%3)
				s.tube([Vector3(.34,3.12,z),Vector3(.34,y+.42,z)],.02,.02,ROPE)
				s.ball(Vector3(.13,.34,.17),Vector3(.34,y,z),Color("89c8c5"))
				s.cyl(.04,.20,.21,Vector3(.34,y+.27,z),Color("337f86"),4)
				s.ball(Vector3.ONE*.036,Vector3(.443,y-.16,z),IRON)
			_tub(s,Vector3(.39,1.07,.6),.31,Color("42655e"))
		1:
			# Spare clappers and bells awaiting repair.
			_bell(s,Vector3(.46,1.09,.4),.43)
			for i in 3:
				s.tube([Vector3(.27,3.,-.42-i*.19),Vector3(.27,1.45+i*.12,-.42-i*.19)],.038,.038,ROPE)
				s.ball(Vector3.ONE*.11,Vector3(.27,1.45+i*.12,-.42-i*.19),BRASS)
		2:
			var dye: Color = [Color("cc4062"),Color("5624aa"),Color("2767b5"),Color("9b36af")][j]
			_tub(s,Vector3(.43,1.07,0),.45,dye)
			for k in 6:
				s.box(Vector3(.1,1.65+.08*k,.30),Vector3(.13+.08*sin(k*2.),2.54,(k-2.5)*.29),dye.lightened(.05*(k%2)))


static func _tub(s: Sculpt, at: Vector3, r: float, pigment: Color) -> void:
	s.cyl(r*.84,r,.46,at,TIMBER,12)
	for h in [.07,.37]:
		s.cyl(r,r,.05,at+Vector3.UP*h,IRON,12)
	s.cyl(.85*r,.85*r,.02,at+Vector3.UP*.46,pigment,12)


static func _bell(s: Sculpt, at: Vector3, size: float) -> void:
	s.begin(at,0,size)
	s.lathe([Vector2(.98,0),Vector2(1.04,.14),Vector2(.77,.42),Vector2(.62,1.23),Vector2(.45,1.44),Vector2(.08,1.5)],Vector3.ZERO,BRASS,14)
	s.cyl(.8,.76,.08,Vector3.UP*.36,IRON,14)
	s.cyl(.69,.69,.08,Vector3.UP*1.02,BRASS,14)
	s.ball(Vector3.ONE*.19,Vector3.DOWN*.09,IRON)
	s.end()


static func _span(weather,s: Sculpt, at: Vector3, yaw: float, width: float, district: int, centre: bool) -> void:
	s.begin(at,yaw)
	var h := 4.28 if not centre or district!=1 else 4.7
	s.box(Vector3(width+.5,.26,.34),Vector3.UP*h,TIMBER)
	if district==1:
		var size := 1.22 if centre else .69
		s.tube([Vector3.UP*h,Vector3.UP*(h-.35)],.08,.08,IRON)
		var hinge := Node3D.new()
		weather.add_child(hinge)
		hinge.position = at + Vector3.UP*(h-.3)
		hinge.rotation_degrees.y = yaw
		var casting := Sculpt.new(382)
		_bell(casting, Vector3.DOWN*1.5*size, size)
		casting.commit(hinge)
		weather.chimes.append(hinge)
	elif district==0:
		for k in 2:
			var path := []
			for j in 13:
				var t := j/12.
				var point := Vector3((t-.5)*width,h-.78*sin(t*PI)-.26*k,0)
				path.append(point)
				if k and j%2:
					s.ball(Vector3(.13,.21,.13),point,Color("dc8543"))
				if j: s.tube([point,point+Vector3(-width/12.,.26 if k else -.26,0)],.018,.018,ROPE)
			s.tube(path,.035,.035,ROPE)
	elif district==2:
		for j in 11:
			var length := .85+.47*cos(j*1.19)
			var cloth: Color = CLOTH[2] if j%3 else Color(.83,.19,.47,2+Sculpt.Stuff.CLOTH)
			var pivot := Node3D.new()
			var tip := Node3D.new()
			weather.add_child(pivot)
			pivot.position = at + Vector3.UP*h + Vector3((j-5)*.45,0,.1*sin(j)).rotated(Vector3.UP,deg_to_rad(yaw))
			pivot.rotation_degrees.y = yaw
			pivot.add_child(tip)
			tip.position.y = -length*.52
			var upper := Sculpt.new(j+15)
			upper.box(Vector3(.42,length*.53,.042),Vector3.DOWN*length*.26,cloth)
			upper.commit(pivot,0.,1.,false)
			var lower := Sculpt.new(j+15)
			lower.box(Vector3(.42,length*.48,.042),Vector3.DOWN*length*.24,cloth)
			lower.box(Vector3(.43,.075,.05),Vector3.UP*(.105-length*.48),BRASS)
			lower.commit(tip,0.,1.,false)
			weather.hems.append(pivot)
	else:
		for i: float in [-1.,1.]:
			var x := i*(width*.5-.64)
			s.box(Vector3(.3,.58,.32),Vector3(x,2.22,0),IRON)
			s.box(Vector3(.34,.34,.36),Vector3(x,2.25,0),Color("7ee6cd"))
	s.end()
