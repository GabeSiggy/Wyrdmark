extends RefCounted

const STONE := Color("696061")
const WOOD := Color("543c2b")
const THREAD := Color("c7bb9d")
const TREES = preload("res://assets/hawmoor_trees/wood.res")

static func solid(root: Node3D, s: Sculpt, pos: Vector3, size: Vector3, tint: Color) -> void:
	s.box(size,pos,tint)
	Scenery.block(root,size,pos)

static func edge(root: Node3D, half: float) -> void:
	Scenery.block(root,Vector3(half*2,1,half*2),Vector3(0,-.5,0))
	for side in [-1,1]:
		Scenery.block(root,Vector3(1,12,2*half),Vector3(half*side,5,0))
		Scenery.block(root,Vector3(2*half,12,1),Vector3(0,5,half*side))

static func grove(root: Node3D, sites: Array, chosen: int) -> Node3D:
	edge(root,27)
	var s := Sculpt.new(442)
	s.ground(Rect2(-32,-32,64,64),1.,func(_x,_z): return -.025,
		func(x,z): return Color("61472e").lerp(Color("444831"),smoothstep(1.,9.,absf(x)+sin(z))))
	for i in 120:
		var a := i*TAU/120.
		var p := Vector3(cos(a),0,sin(a))*s.rng.randf_range(24,36)
		s.tree(TREES,p,s.rng.randf_range(11,24),WOOD,[Color("943718"),Color("c37124"),Color("d19445")][i%3])
	for i in 27:
		var at := Vector3(s.rng.randf_range(-24,24),0,s.rng.randf_range(-22,23))
		if absf(at.x)<4 or absf(absf(at.x)-15.)<2.5 or at.z < -2: continue
		s.tree(TREES,at,s.rng.randf_range(8,15),WOOD,Color("aa521e"))
		Scenery.block(root,Vector3(.7,5,.7),at+Vector3.UP*2.)
	for i in sites.size():
		var p: Vector3 = sites[i]
		s.stuff = Sculpt.Stuff.STONE
		solid(root,s,p+Vector3(0,1.65,-2),Vector3(9,3.3,.65),STONE)
		for side in [-1,1]:
			solid(root,s,p+Vector3(side*4.2,1.2,1.5),Vector3(.65,2.4,7),STONE)
			solid(root,s,p+Vector3(side*3.,1.48,5),Vector3(3.,2.96,.65),STONE)
			s.stuff = Sculpt.Stuff.BARK
			s.tube([p+Vector3(4*side,3,5),p+Vector3(0,5,5)],.24,.19,WOOD)
			for j in 7:
				if (j+i)%5==0: continue
				s.stuff = Sculpt.Stuff.SHINGLES
				s.box(Vector3(5,.2,1.),p+Vector3(2*side,4,j-1),s.vary(WOOD,.2),Vector3(0,0,-side*26))
			s.stuff = Sculpt.Stuff.STONE
		s.stuff = Sculpt.Stuff.WOOD
		for x in [-1.2,1.2]:
			s.box(Vector3(.2,2.3,.24),p+Vector3(x,1.15,0),WOOD)
		for y in [.4,1.8]:
			s.box(Vector3(2.95,.17,.22),p+Vector3(0,y,0),WOOD)
		s.stuff = Sculpt.Stuff.ROPE
		for j in 23:
			var q := p+Vector3(j*.09-.99,.45,0)
			s.tube([q,q+Vector3.UP*1.3],.013,.013,THREAD,4)
		Scenery.lamp(root,p+Vector3(1,2,1),Color("feae50"),2.,6.)
		if i == chosen:
			s.tube([p+Vector3(0,4.8,5),p+Vector3(0,1.65,5)],.009,.009,THREAD,4)
			s.stuff = Sculpt.Stuff.BRONZE
			s.ball(Vector3(.16,.31,.03),p+Vector3(0,1.53,5),Color("ed801c"),.15,2,Vector3(0,0,30))
			Scenery.halo(root,p+Vector3(0,1.5,5),Color("ffae42"),.65,.8)
	s.stuff = Sculpt.Stuff.STONE
	for i in 8:
		var tread: Vector3 = sites[chosen]+Vector3(0,.035,.61+i*.28)
		s.box(Vector3(2.46,.04,.265),tread,Color("100e14").lightened(.024*i))
	s.commit(root)
	Scenery.lamp(root,Vector3(0,8,3),Color("ffd7a1"),4.,22.)
	var slab := Sculpt.new(56)
	slab.stuff = Sculpt.Stuff.FLAGS
	slab.box(Vector3(2.6,.22,2.3),Vector3(0,.03,0),STONE)
	var lid := slab.commit(root)
	lid.position = sites[chosen]+Vector3(0,0,1.6)
	return lid

static func cellar(root: Node3D, half := 13) -> void:
	edge(root,half)
	var s := Sculpt.new(328)
	s.stuff = Sculpt.Stuff.FLAGS
	for i in half:
		for j in half:
			s.box(Vector3(1.98,.28,1.98),Vector3(i*2-half+1,-.14,j*2-half+1),s.vary(Color("535354"),.18))
	for side in [-1,1]:
		s.stuff = Sculpt.Stuff.STONE
		for j in 4:
			var y := j*2+1
			for i in half:
				var x := i*2-half+1
				s.box(Vector3(2.01,2,.8),Vector3(x,y,side*half),s.vary(STONE,.13))
				s.box(Vector3(.8,2,2.01),Vector3(side*half,y,x),s.vary(STONE,.13))
		for j in 5:
			var p := Vector3(side*(half-1.3),0,j*5-10)
			s.stuff = Sculpt.Stuff.BARK
			s.tube([p,p+Vector3(-side,5,0),p+Vector3(-side*7,8,0)],.72,.44,WOOD,9)
			s.stuff = Sculpt.Stuff.ROPE
			for k in 12:
				s.tube([p+Vector3(0,2+k*.5,0),p+Vector3(-side*3,5+k*.23,1),p+Vector3(-side*7,7,k*.37)],.016,.013,THREAD,4)
			if j%2==0: Scenery.lamp(root,p+Vector3(-side*1.3,3,0),Color("e89045"),5.,12.)
	s.stuff = Sculpt.Stuff.PLANKS
	s.box(Vector3(half*2+1,.65,half*2+1),Vector3(0,8.7,0),WOOD)
	for j in 6: s.box(Vector3(half*2,.5,.5),Vector3(0,8,j*4-10),WOOD)
	for j in 9: s.box(Vector3(3.,.24,.51),Vector3(0,j*.23,half-4.5+j*.5),WOOD)
	s.commit(root)
	Scenery.lamp(root,Vector3(0,5,0),Color("7399b7"),6.,19.)
	Scenery.mist(root,Vector3(0,.45,0),Vector3(10,.2,10),25,Color(.51,.55,.61,.21),Vector2(2.,5.))
