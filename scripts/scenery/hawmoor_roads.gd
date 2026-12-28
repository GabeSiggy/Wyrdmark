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
	return lift*bank*(4.0+1.75*sin(x*.31+z*.27)+1.3*cos(z*.41-x*.12))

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
				for j in range(6):
					var at:=a.lerp(b,(j+.5)/6)+edge*rng.randf_range(7.5,10)
					if at.x>-47 or distance(at.x,at.z)<6: continue
					var h:=rng.randf_range(5,12)
					if i>=3: h*=.27 if at.z<3 else .55
					if i==2 and at.z<0: h*=.63
					Props.boulder(rock,at,Vector3(5.2,h,5.7),rng.randf_range(0,360),STONE)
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
			Props.rock(rock,p,rng.randf_range(.2,.89),STONE,.67)
			if j%3==0: Props.heather(rock,p+Vector3.RIGHT*.26,rng.randf_range(.7,1.35))
		var post:=a.lerp(b,.22)+normal*(2.65 if i%2==0 else -2.65)
		var heading:=rad_to_deg(atan2(-post.x+a.lerp(b,.22).x,-post.z+a.lerp(b,.22).z))
		Props.lantern_post(rock,post,heading)
		Scenery.post_glow(root,post,heading,Props.LANTERN)
	Scenery.block(root,Vector3(13,6,1),BELL+Vector3(0,2,-1.8))
	# The arch is cut into the cliff. Keep the rock behind the stair opening.
	for i in 15:
		var x:float=(i-7)*1.8
		var wall:=BELL+Vector3(x,-1,-9.5+absf(x)*.39)
		Props.boulder(rock,wall,Vector3(5.2,8+3*cos(i*1.3),4.8),i*37,Color("39393e"))
	for side in [-1,1]:
		for i in 7:
			var p:=BELL+Vector3(side*(4.2+rng.randf()),0,i*.94)
			Props.rock(rock,p,rng.randf_range(.7,1.7),STONE,.85)
			Props.heather(rock,p+Vector3(-side*.62,.18,0),1.25)
	Scenery.mist(root,BELL+Vector3(0,.65,-2),Vector3(4,.9,2),15,Color(.4,.56,.59,.24),Vector2(2,5))
	# Flagstones branch off the north road and meet the ferry boards.
	rock.stuff=Sculpt.Stuff.FLAGS
	for i in 17:
		var t:=i/16.0
		var p:=Vector3(2+9.2*sin(t*PI*.5),.01,-16-6.6*t*t)
		for side in [-1,0,1]:
			var angle:=atan2(13.2*t,14.45*cos(t*PI*.5))
			var offset: Vector3 = Vector3(sin(angle),0,cos(angle))*.77*side
			rock.box(Vector3(.69,.08,.72),p+offset,Color("726957"),Vector3(0,rad_to_deg(angle)+rng.randf_range(-6,6),0))
	for i in 11:
		var p:=Vector3(11+cos(i*3.7)*(8+i*.65),-.8,-45-i*3)
		Props.gnarled_tree(rock,p,6+i*.52,Color("302826"),Color("233425"),1.3)
	Scenery.mist(root,Vector3(11,1,-57),Vector3(14,1.4,11),35,Color(.32,.52,.47,.36),Vector2(9,17))
	Scenery.fireflies(root,Vector3(11,1.6,-49),Vector3(7,1,6),12,Color(1,.6,.16),Vector2(.19,.35),true)
	rock.commit(root,.28)
	var whale:=preload("res://assets/sleeper/island.gd").new()
	whale.name="WestSleeper"
	whale.position=Vector3(-211,14,27)
	whale.rotation.y=PI/2
	whale.scale=Vector3.ONE*.57
	root.add_child(whale)
	Scenery.mist(root,Vector3(-152,12,-3),Vector3(12,2,88),40,Color(.55,.62,.63,.22),Vector2(14,29))
