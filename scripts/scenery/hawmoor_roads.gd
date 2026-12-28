extends RefCounted

const BELL := Vector3(-99,0,-23)
const ROUTE := [Vector3(-25,0,0),Vector3(-45,0,0),Vector3(-57,0,-2),Vector3(-68,0,2),Vector3(-80,0,4),Vector3(-91,0,1),Vector3(-99,0,-7),Vector3(-99,0,-23)]
const STONE:=Color("565454")
const TURF:=Color("555936")

static func distance(x:float,z:float) -> float:
	var p:=Vector3(x,0,z)
	var d:=INF
	for i in range(1,ROUTE.size()):
		d=minf(d,p.distance_to(Geometry3D.get_closest_point_to_segment(p,ROUTE[i-1],ROUTE[i])))
	return d

static func level(x:float,z:float) -> float:
	var d:=distance(x,z)
	var lift:=smoothstep(3.3,14,d)
	var bank:=smoothstep(-44,-55,x)*smoothstep(-122,-107,x)*smoothstep(19,10,z)
	var inlet := smoothstep(-100,-116,x)*smoothstep(18,5,absf(z))
	return -3.8*inlet + (1-inlet)*lift*bank*(4.0+1.75*sin(x*.31+z*.27)+1.3*cos(z*.41-x*.12))

static func path_color(x:float,z:float) -> Color:
	var d:=distance(x,z)+.44*sin(x*.7+z*1.4)
	return Color("82684e").lerp(TURF,smoothstep(1.3,2.2,d)).lerp(STONE,smoothstep(6,13,d))

static func ground(root:Node3D) -> void:
	var s:=Sculpt.new(801)
	s.floor_dark=0
	var opening:=GateSizes.of(&"salt_court").way_in
	opening.position+=Vector2(BELL.x,BELL.z)
	s.ground(Rect2(-122,-40,77,60),.5,level,path_color,opening)
	s.commit(root,.18,1.8,false)
	Scenery.grass(root,Rect2(-110,-33,65,46),1.3,func(x:float,z:float)->float:
		var d:=distance(x,z)
		return smoothstep(1.7,2.6,d)*smoothstep(9,4,d)*.62,Color("82783f"),991,.47,level)
	var rock:=Sculpt.new(883)
	var rng:=RandomNumberGenerator.new()
	rng.seed=328
	for i in range(1,ROUTE.size()):
		var a:Vector3=ROUTE[i-1]
		var b:Vector3=ROUTE[i]
		var normal:=(b-a).normalized().cross(Vector3.UP)
		var turn:=rad_to_deg(atan2(a.z-b.z,b.x-a.x))
		var length:=a.distance_to(b)
		if i>1:
			Scenery.block(root,Vector3(length+2,1,11),(a+b)*.5-Vector3.UP*.5,turn)
			for side in [-1,1]:
				var edge:=normal*float(side)
				var clearance:=5.5 if i==ROUTE.size()-1 else 4.3
				Scenery.block(root,Vector3(length+3.7,6,.6),(a+b)*.5+edge*clearance+Vector3.UP*2.5,turn)
				for j in range(4):
					var at:=a.lerp(b,(j+.5)/4)+edge*rng.randf_range(7.5,10)
					if at.x>-47 or distance(at.x,at.z)<6: continue
					var h:=rng.randf_range(5,12)
					if i>=3: h*=.27 if at.z<3 else .55
					if i==2 and at.z<0: h*=.63
					if at.x < -101 and absf(at.z)<10: h*=.1
					Props.boulder(rock,at,Vector3(6.5,h,7.0),rng.randf_range(0,360),STONE)
		for j in range(ceili(length*3)):
			var p:=a.lerp(b,rng.randf())+normal*rng.randf_range(-1.6,1.6)
			if p.distance_to(BELL)<4: continue
			rock.stuff=Sculpt.Stuff.FLAGS
			rock.box(Vector3(rng.randf_range(.38,1.04),.1,rng.randf_range(.3,.75)),p-Vector3.UP*.027,Color("776c5c"),Vector3(0,turn+rng.randf_range(-15,15),0))
		if i==1: continue
		for j in 25:
			var sign_side:=1 if j%2 else -1
			var p:=a.lerp(b,rng.randf())+normal*sign_side*rng.randf_range(2.2,4.7)
			if distance(p.x,p.z)<2 or p.distance_to(BELL)<5: continue
			p.y=level(p.x,p.z)
			Props.rock(rock,p,rng.randf_range(.2,.54),STONE,.67)
			if j%3==0: Props.heather(rock,p+Vector3.RIGHT*.26,rng.randf_range(.7,1.35))
		var post:=a.lerp(b,.22)+normal*(2.65 if i%2==0 else -2.65)
		var heading:=rad_to_deg(atan2(-post.x+a.lerp(b,.22).x,-post.z+a.lerp(b,.22).z))
		Props.lantern_post(rock,post,heading)
		Scenery.post_glow(root,post,heading,Props.LANTERN)
	Scenery.block(root,Vector3(13,6,1),BELL+Vector3(0,2,-1.8))
	# The arch is cut into the cliff. Keep the rock behind the stair opening.
	for i in 9:
		var x:float=(i-4)*2.6
		var wall:=BELL+Vector3(x,-1,-9.5+absf(x)*.39)
		Props.boulder(rock,wall,Vector3(5.2,8+3*cos(i*1.3),4.8),i*37,STONE)
	for side in [-1,1]:
		for i in 7:
			var p:=BELL+Vector3(side*(4.2+rng.randf()),0,i*.94)
			rock.stuff=Sculpt.Stuff.ROCK
			rock.ball(Vector3(1, .85, 1.1)*rng.randf_range(.7,1.3),p,STONE,.14,2)
			Props.heather(rock,p+Vector3(-side*.62,.18,0),1.25)
	Scenery.mist(root,BELL+Vector3(0,.65,-2),Vector3(4,.9,2),15,Color(.4,.56,.59,.24),Vector2(2,5))

	rock.commit(root,.28)
	var whale:=preload("res://assets/sleeper/island.gd").new()
	whale.distant=true
	whale.name="WestSleeper"
	whale.position=Vector3(-427,1,106)
	whale.rotation.y=PI/2
	whale.scale=Vector3.ONE*1.95
	root.add_child(whale)
	Scenery.sea(root,Vector3(-322,-.85,-117),Vector2(430,286),Color(.06,.13,.22),Color(.3,.3,.4),false)
	_wreck(root)


## A broken mast and a torn stretch of broadside, separated by open water.
static func _wreck(root: Node3D) -> void:
	var s := Sculpt.new(171)
	var timber := Color("593d2a")
	var tar := Color("221b1a")
	var rope := Color("78543a")
	var iron := Color("342d2a")
	s.begin(Vector3(-176,-2,-17),90,1,Vector2(7,8))
	s.stuff = Sculpt.Stuff.WOOD
	s.tube([Vector3.ZERO,Vector3(0,28,0)],1.65,.86,timber,14)
	for i in 12:
		var p := Vector3(.65,26,0).rotated(Vector3.UP,i*TAU/12)
		s.tube([p,p+Vector3(.15,s.rng.randf_range(2,5),.2)],.32,.025,s.vary(timber,.18),5)
	s.stuff = Sculpt.Stuff.IRON
	for h in [4,5,13,21,22,26]:
		var r: float = 1.81-.029*h
		s.tube([Vector3(0,h,0),Vector3(0,h+.39,0)],r,r,iron,14)
	s.stuff = Sculpt.Stuff.WOOD
	var left := Vector3(-10,17,1.2)
	var right := Vector3(7,23,1.2)
	s.tube([left,right],.38,.24,timber,9)
	s.stuff = Sculpt.Stuff.ROPE
	var knot := Vector3(0,26,0)
	for tip in [left,right,Vector3(-13,-1,3),Vector3(19,-1,-4)]:
		s.tube([knot,knot.lerp(tip,.5)-Vector3.UP*2,tip],.105,.09,rope,5)
	for h in [12.0,19.0,24.0]:
		for j in 4:
			var a := Vector3(0,h+j*.18,0)
			s.tube([a,a+Vector3.UP*.17],1.8-h*.029,1.8-h*.029,rope,12)
	s.stuff = Sculpt.Stuff.CLOTH
	for i in 21:
		if i in [4,5,10,11,12,18]: continue
		var a := left.lerp(right,i/21.)
		var b := left.lerp(right,(i+1)/21.)
		var fall := Vector3(1.2,-s.rng.randf_range(2,9),.85)
		var dye := Color("812f22") if i%7<3 else Color("ae9168")
		s.quad(a,a+fall,b+fall*.75,b,dye)
		s.quad(b,b+fall*.75,a+fall,a,dye)
	s.end()

	# Bowed ribs continue above planks ripped away by the sea.
	s.begin(Vector3(-191,1,-51),78,1,Vector2(-14,17))
	for i in 18:
		var x := i*3.0-25.5
		var z := -.006*x*x
		s.stuff = Sculpt.Stuff.WOOD
		var rib := Vector3(x,10,z)
		s.tube([Vector3(x,-8,z-6),Vector3(x,2,z-1),rib,rib+Vector3(.4,s.rng.randf_range(.25,5),.3)],.75,.38,tar,7)
		s.stuff = Sculpt.Stuff.PLANKS
		for row in range(-15,11):
			if i < 4 and row > [0,4,3,7][i]: continue
			if i > 15 and row > 7 and (i+row)%3 == 1: continue
			if row in [5,6] and i%2 == 0: continue
			if row>7 and s.rng.randf()<.18: continue
			var y := row*1.06
			var plank := Color("352322") if row in [3,8] else s.vary(timber,.19)
			var offset := Vector3(x,y,z+.62-minf(0,y-5)**2*.018)
			s.box(Vector3(3.12,1.08,.51),offset,plank,Vector3(0,x*.69,0))
			if row in [3,8]:
				s.box(Vector3(3.16,.34,.83),offset+Vector3(0,.1,.27),rope,Vector3(0,x*.69,0))
	s.end()
	s.commit(root,.8,1.8,false)
