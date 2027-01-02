extends RefCounted
## From the Shingle to the Great Sluice. Use an independent seed so the rest
## of the city keeps its layout, enemy rolls and shared scenery batches.
const U := LayoutMixes.UPPER
const WOOD := Props.DARK_WOOD
const COPPER := Props.BRONZE
const RUST := Color(0.62,0.16,0.09,2+Sculpt.Stuff.CLOTH)
const TEAL := Color(0.06,0.33,0.31,2+Sculpt.Stuff.CLOTH)
const HONEY := Color(1,0.52,0.15)
const SALT := Color(0.6,0.57,0.45)
const WET := Color(0.17,0.23,0.21,2+Sculpt.Stuff.PEBBLES)
var kit: LayoutKit
var s := Sculpt.new(271)
var root: Node3D


func build(layout: LayoutKit) -> void:
	kit = layout
	root = Node3D.new()
	root.name = "LanternQuay"
	kit.root.add_child(root)
	_shingle()
	_locks()
	_cistern()
	_press()
	_sluice()
	s.commit(root,0.47,2.0)
	kit.commit()


func _solid(at: Vector3, size: Vector3, color: Color, turn := 0.0) -> void:
	s.box(size, at, color, Vector3.UP*turn)
	Scenery.block(root,size,at,turn)


func _lamp(at: Vector3, hue := HONEY, reach := 8.5) -> void:
	s.cyl(0.22,0.19,0.08,at-Vector3.UP*0.3,COPPER)
	s.cyl(0.28,0.065,0.17,at+Vector3.UP*0.24,COPPER)
	for i in 5:
		s.cyl(0.018,0.018,0.55,at+Vector3(0.18*cos(i*TAU/5),-0.28,0.18*sin(i*TAU/5)),WOOD,5)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.16,0.26,0.16),at,hue)
	s.layer = Sculpt.Layer.SOLID
	var light := Scenery.lamp(root,at,hue,2.6,reach,0.5)
	light.shadow_enabled = false


func _wire(a: Vector3, b: Vector3, dip: float, lamps: int) -> void:
	var cord := []
	for j in 25:
		var f := j/24.0
		cord.append(a.lerp(b,f)-Vector3.UP*dip*4*f*(1-f))
	s.tube(cord,0.036,0.036,Props.ROPE,5)
	for j in range(1,lamps+1):
		var hook: Vector3 = cord[roundi(24.0*j/(lamps+1))]
		s.cyl(0.025,0.025,0.35,hook-Vector3.UP*0.35,WOOD)
		_lamp(hook-Vector3.UP*0.72,HONEY,6 if lamps > 1 else 10)


func _wash(at: Vector3, r: float) -> void:
	# Tidal wrack at the foot of an object, with the larger stones on the inside.
	s.ball(Vector3(r,0.04,0.58*r),at-Vector3.UP*0.018,WET,0.08)
	for i in 13:
		var a := i*2.4
		var size := s.rng.randf_range(0.045,0.2)
		var p := at + Vector3(cos(a),0,sin(a)*0.68)*r*(1.1-size*2)
		s.ball(Vector3(size,0.64*size,1.4*size),p,Props.MOSS if i%3==0 else SALT,0.18,0)


func _shingle() -> void:
	# Cracked counting house with an open ground floor and a loft pitched into the wind.
	var a := Vector3(-9,0,196)
	kit.deck(a+Vector3.UP*0.72,Vector2(8,6),0,0.85,LayoutKit.STREET)
	kit.stairs(a+Vector3(0,0.72,3),a+Vector3(0,0,5),3.6,0.5)
	for side in [-1,1]:
		_solid(a+Vector3(side*3.7,2.1,0),Vector3(0.48,3.9,5.9),SALT)
		_solid(a+Vector3(side*2.6,2.2,2.8),Vector3(2.35,3.5,0.36),WOOD)
		_solid(a+Vector3(side*1.45,2.2,2.94),Vector3(0.23,3.4,0.32),Props.PALE_WOOD)
	_solid(a+Vector3(0,2.1,-2.85),Vector3(7.8,4,0.32),SALT)
	_solid(a+Vector3(0,3.98,0),Vector3(8.3,0.24,6.6),WOOD)
	s.begin(a+Vector3(0,4,0),0,1,Vector2(0,-6))
	s.box(Vector3(7.4,2,5.8),Vector3.UP,SALT)
	Props.gable_roof(s,Vector3.UP*2,Vector3(8.5,2.7,7.1),WOOD,true)
	for x in [-2.6,0,2.6]:
		s.box(Vector3(0.95,1.35,0.1),Vector3(x,1,2.95),WOOD)
		for j in [-1,1]:
			s.layer = Sculpt.Layer.GLOW
			s.box(Vector3(0.26,1,0.08),Vector3(x+0.19*j,1,3.02),HONEY*0.58)
			s.layer = Sculpt.Layer.SOLID
	s.end()
	Props.table(s,a+Vector3(0,0.72,-1),0)
	Props.candles(s,a+Vector3(0,1.62,-1),7)
	Props.bench(s,a+Vector3(2.7,0.72,0),90)
	_lamp(a+Vector3(0,2.83,1.7))
	Props.fish_rack(s,a+Vector3(2.9,0,4),-10)
	_wash(a+Vector3(2.7,0,4),1.4)
	# Leaning houses across the stair and the remains of a fish auction.
	for i in 2:
		var at := Vector3(-13+i*7,-0.12,181+(i%2)*4)
		s.begin(at,24-i*17,1.18-i*0.12,Vector2(0,3-i*4))
		CourtProps.round_house(s,Vector3.ZERO,0)
		s.end()
		Scenery.block(root,Vector3(6.2,4,4),at+Vector3.UP*2,24-i*17)
	_wash(Vector3(-6,0,188),2.8)
	CourtProps.round_boat(s,Vector3(15,0.06,184),9,10,RUST,true,Vector2(3,18))
	Scenery.block(root,Vector3(2.7,1.3,8.3),Vector3(15,0.58,184),9)
	Props.anchor(s,Vector3(13,0,190),35)
	Props.rope_coil(s,Vector3(15,0,190),0.78)
	_wash(Vector3(14,0,190),2.1)
	for i in 8:
		var p := Vector3(-14.0+0.96*i,0,204.0+0.19*i)
		for j in maxi(1,5-i):
			s.box(Vector3(0.93,0.42,0.85),p+Vector3(0,0.2+0.41*j,0),LayoutKit.STONE,Vector3(0,-11,0))
		Scenery.block(root,Vector3(0.95,0.41*maxi(1,5-i),0.85),p+Vector3.UP*0.205*maxi(1,5-i),-11)
	Props.rubble(s,Vector3(-7,0,205),1.5,16)
	_stall(Vector3(15,0,204),-38,RUST)
	_stall(Vector3(-4,0,191),55,TEAL)
	# A giant broken collar frames the stair, with two suspended lamps.
	for x in [3.35,10.65]:
		var p := Vector3(x,0,202.4)
		_solid(p+Vector3.UP*3,Vector3(0.38,6.1,0.4),WOOD)
		_wash(p,1.25)
		s.cyl(0.46,0.35,0.8,p,LayoutKit.STONE)
		_lamp(p+Vector3(0,3,0.33))
	s.box(Vector3(8.8,0.37,0.47),Vector3(7,5.5,202.4),WOOD)
	CourtProps.torc(s,Vector3(7,5.7,202.4),2.18,Vector3(0,0,180),COPPER)
	_wire(Vector3(-5.5,4.2,199),Vector3(3.4,5.5,202.4),0.98,3)
	_wire(Vector3(3.4,5.5,202.4),Vector3(10.6,5.5,202.4),0.87,1)
	for z in [193,177,165]:
		var at := Vector3(7,(z-202)*23.5/43,z)
		_wire(at+Vector3(-3.24,4.7,0),at+Vector3(3.24,4.7,0),0.62,1)


func _stall(at: Vector3, turn: float, cloth: Color) -> void:
	s.begin(at,turn)
	for x in [-1.8,1.8]:
		for z in [-0.9,0.9]:
			s.cyl(0.085,0.06,3.15-z*0.4,Vector3(x,0,z),WOOD)
	for i in 9:
		var x := (i-4)*0.46
		var tone := cloth if i%3 else Props.CLOTH
		s.box(Vector3(0.47,0.05,2.6),Vector3(x,3,0),tone,Vector3(20,0,0))
		s.box(Vector3(0.46,0.33,0.05),Vector3(x,2.42,1.21),tone)
	Props.table(s,Vector3.ZERO,0,Vector3(3.6,0.86,1.4))
	for i in 3:
		Props.basket(s,Vector3(i-1,0.86,0),SALT,0.85)
	Props.sack(s,Vector3(-2,0,0.6))
	Props.bucket(s,Vector3(-1.5,0,1.25))
	s.end()
	Scenery.block(root,Vector3(3.65,1,1.45),at+Vector3.UP*0.5,turn)
	_wash(at,2.4)


func _wheel(at: Vector3, radius: float, yaw: float) -> void:
	s.begin(at,yaw)
	for z in [-0.17,0.17]:
		var rim := []
		for j in 25:
			rim.append(Vector3(cos(j*TAU/24),sin(j*TAU/24),0)*radius+Vector3.BACK*z)
		s.tube(rim,0.095,0.095,COPPER,7)
	for j in 12:
		var turn := Vector3(0,0,j*30)
		var v := Vector3(cos(j*PI/6),sin(j*PI/6),0)
		s.box(Vector3(radius,0.1,0.17),v*radius*0.5,WOOD,turn)
		s.box(Vector3(0.22,radius*0.31,0.55),v*radius,Props.WOOD,turn)
		s.ball(Vector3.ONE*0.065,v*radius+Vector3.BACK*0.29,Props.GOLD)
	s.cyl(0.32,0.22,0.78,Vector3.FORWARD*0.37,COPPER,12,Vector3(90,0,0))
	s.end()


func _locks() -> void:
	# Overflow race with narrow plank crossings to the old sluice levers.
	kit.pool(Vector3(4.36,U+0.05,122),Vector2(1.48,62),false)
	for z in range(93,154,3):
		s.box(Vector3(0.21,0.19,2.97),Vector3(5.13,U+0.04,z),WET)
		if z%2:
			_wash(Vector3(9.91,U,z),0.52)
	for z in [146,131,107]:
		for j in 7:
			s.box(Vector3(1.93,0.12,0.215),Vector3(4.56,U+0.085,z+j*0.23),Props.WOOD)
		Scenery.block(root,Vector3(1.93,0.14,1.62),Vector3(4.56,U+0.07,z+0.68))
	for z in [137,113]:
		_wheel(Vector3(4.16,U+1.89,z),1.64,90)
		Scenery.block(root,Vector3(0.6,3.6,3.3),Vector3(4.13,U+1.8,z))
		kit.waterfall(Vector3(3.94,U+3.5,z-1.6),0.6,3.5,Vector3.RIGHT)
	for z in [151,134,108,95]:
		_wire(Vector3(3.78,U+4.89,z),Vector3(10.23,U+4.89,z),0.65,1)
	for z in [139,120,99]:
		Props.barrel(s,Vector3(9.67,U,z))
		Props.rope_coil(s,Vector3(9.4,U,z+1.15))
		if z == 120:
			Props.fish_rack(s,Vector3(9.73,U,z-2),-90)
		else:
			Props.crate(s,Vector3(9.68,U,z-1),0.73,8)
		Scenery.block(root,Vector3(1,1,1),Vector3(9.67,U+0.5,z))
	# Old winch knocked off its mount at the turn.
	_wheel(Vector3(6.5,U+1.32,81.72),1.1,-12)
	Props.rubble(s,Vector3(6.5,U,81.72),1.15,12)
	_lamp(Vector3(4.9,U+1.1,81.7))


func _cistern() -> void:
	# The last ferry was hoisted above the rising tide. Counterweights hang below the bridge.
	var boat := Vector3(-15,-22.9,72)
	CourtProps.round_boat(s,boat,0,9,Color.TRANSPARENT,true,Vector2(4,10))
	for z in [69,75]:
		for x in [-16.3,-13.7]:
			Props.chain(s,Vector3(x,-16.74,z),Vector3(x,-22.92,z))
		_lamp(Vector3(-13.7,-21.15,z),HONEY,11)
	for z in [79,63]:
		s.box(Vector3(15,0.35,0.45),Vector3(-10.6,-17.5,z),WOOD)
		_wire(Vector3(-18,-17.5,z),Vector3(-3.2,-17.5,z),1.35,3)
		Props.chain(s,Vector3(-11,-17.5,z),Vector3(-11,-26,z))
		s.box(Vector3(0.8,1.35,0.8),Vector3(-11,-26.65,z),COPPER)
	# Landing below the bridge, reachable from the existing stairs.
	kit.deck(Vector3(-25,-31.73,74),Vector2(5,8),0,1.0,LayoutKit.WOOD)
	kit.stairs(Vector3(-25,-31.73,78),Vector3(-25,-32.5,80),3,0.6,LayoutKit.WOOD)
	Props.cart(s,Vector3(-26,-31.73,72),21)
	Props.sack(s,Vector3(-24,-31.73,73))
	Props.lantern_post(s,Vector3(-23,-31.73,76))
	_lamp(Vector3(-23,-29.7,76))
	for z in [76,59]:
		Props.rope_coil(s,Vector3(-9.32,U,z))
		Props.bucket(s,Vector3(-9.34,U,z-0.87))
	CourtProps.torc(s,Vector3(-7,-19.44,53.4),1.1,Vector3(0,0,180),COPPER)
	_wire(Vector3(-10.4,-18.67,53.4),Vector3(-3.6,-18.67,53.4),0.26,1)


func _press() -> void:
	# The salt tally tables, a stopped cart, then a breach at the turn.
	for x in [6,24,45]:
		_wire(Vector3(x,U+5.13,31.7),Vector3(x,U+5.13,38.3),0.64,2)
	for x in [17,25,48]:
		var z := 32.38 if x != 25 else 37.63
		var at := Vector3(x,U,z)
		Props.table(s,at,0,Vector3(3.3,0.88,1.1))
		Scenery.block(root,Vector3(3.3,0.9,1.05),at+Vector3.UP*0.45)
		Props.candles(s,at+Vector3(0.94,0.88,0),6)
		Props.basket(s,at+Vector3(-0.49,0.88,0),SALT,0.8)
		Props.sack(s,at+Vector3(-2,0,0))
		_wash(at,1.84)
		for i in [-1,1]:
			s.cyl(0.1,0.08,3.3,at+Vector3(1.55*i,0,0),WOOD)
		s.box(Vector3(3.6,0.12,1.68),at+Vector3.UP*3.1,RUST if x==25 else TEAL,Vector3(15 if x!=25 else -15,0,0))
	_wheel(Vector3(58.6,U+2.35,34.6),2.02,-90)
	Props.rubble(s,Vector3(58.5,U,35),0.92,14)
	_lamp(Vector3(57.9,U+3.7,35.8))
	for z in [29,10,-14]:
		_wire(Vector3(52.7,U+4.95,z),Vector3(59.3,U+4.95,z),0.87,1)
	Props.cart(s,Vector3(58.32,U,17),-6)
	Scenery.block(root,Vector3(1.35,1.2,2.4),Vector3(58.4,U+0.6,17))
	for j in 8:
		s.box(Vector3(0.84,0.44,1.07),Vector3(53.2,U+0.22+0.44*(j%3),-8+j/3*1.08),LayoutKit.PAVE,Vector3(0,j*4,0))
	Props.rubble(s,Vector3(53.4,U,-7),0.95,12)
	Scenery.block(root,Vector3(0.92,1.2,3),Vector3(53.2,U+0.6,-7))


func _sluice() -> void:
	# Dry dock marks get closer together as the water pressure rises.
	for x in [67,91,110,127,140,150,158]:
		for side in [-1,1]:
			var p := Vector3(x,U,-21+side*2.94)
			s.box(Vector3(0.38,4.9,0.38),p+Vector3.UP*2.45,WOOD)
			for h in [0.42,2.2,4.23]:
				s.box(Vector3(0.45,0.15,0.45),p+Vector3.UP*h,COPPER)
			_wash(p,0.67)
		s.box(Vector3(0.36,0.32,6.62),Vector3(x,U+4.86,-21),WOOD)
		_wire(Vector3(x,U+4.64,-24.2),Vector3(x,U+4.64,-17.8),0.48,1)
		if x in [91,127,150]:
			CourtProps.torc(s,Vector3(x,U+4.0,-21),1.06,Vector3(0,90,180),COPPER)
	for x in [76,103,133,146]:
		var side := 1 if x in [76,133] else -1
		_wheel(Vector3(x,U+1.93,-21+side*2.94),1.67,180 if side==1 else 0)
		Scenery.block(root,Vector3(3.3,3.4,0.64),Vector3(x,U+1.7,-21+side*2.94))
		kit.waterfall(Vector3(x+2,U+3.5,-21+side*3.24),0.76,3.5,Vector3(0,0,-side))
		_wash(Vector3(x+2,U,-21+side*2.84),1.0)
	Props.anchor(s,Vector3(157,U,-23.75),72)
	Props.rope_coil(s,Vector3(155.2,U,-23.4))
