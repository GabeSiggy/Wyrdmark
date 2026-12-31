extends RefCounted
## Modular Glassmere ruins. All measurements in metres. Compound parts share a placement key.
const TYPES := ["Wall","Floor","Steps","Column","Bridge","Low wall"]
const FINISHES := ["Stone","Timber","Bronze"]
const DETAILS := ["Thorn arch","Crown pier","Leaf drift","Still leaves","Votive bowl","Root span","Mist pool"]
const ROCK:=Color("6b7169")
const WOOD:=Color("614938")
const METAL:=Color("997048")
const GOLD:=Color("dd9137")
const JADE:=Color("446457")

static func keys() -> Array:
	var list:=DETAILS.duplicate()
	for part in TYPES:
		for finish in FINISHES:
			list.append(part+" / "+finish)
	return list

static func build(key:String,parent:Node) -> MeshInstance3D:
	if key=="Mist pool":
		var pool:=MeshInstance3D.new()
		pool.mesh=Scenery.water_mesh(Vector2(8,8))
		pool.material_override=Scenery.water_material(Vector2(8,8),Color("143331"),Color("416056"))
		pool.set_meta("bounds",AABB(Vector3(-4,-.035,-4),Vector3(8,.07,8)))
		parent.add_child(pool)
		return pool
	var s:=Sculpt.new(651)
	var parts:=key.split(" / ")
	var finish:=FINISHES.find(parts[1]) if parts.size()>1 else 0
	var hue:Color=[ROCK,WOOD,METAL][finish]
	s.stuff=[Sculpt.Stuff.FLAGS,Sculpt.Stuff.PLANKS,Sculpt.Stuff.BRONZE][finish]
	match parts[0]:
		"Floor","Bridge":
			var width:=4.0 if parts[0]=="Floor" else 2.0
			var n:=8 if finish==1 else 4
			for j in n:
				var cut:=4.0/n
				s.box(Vector3(width-.005,.24,cut-.008),Vector3(0,.12,-2+cut*(j+.5)),s.vary(hue,.05))
			if width==2:
				for side in [-.94,.94]:
					s.box(Vector3(.12,.2,4),Vector3(side,.25,0),hue)
		"Wall","Low wall":
			var count:=6 if parts[0]=="Wall" else 2
			for j in count:
				var x:=-2.0
				while x<1.999:
					var width:=minf(2-x,.5 if x==-2 and j%2 else 1)
					s.box(Vector3(width-.012,.49,.58),Vector3(x+width*.5,j*.5+.25,0),s.vary(hue,.1))
					x+=width
			s.box(Vector3(4,.15,.72),Vector3(0,count*.5+.075,0),hue)
		"Steps":
			for i in 8:
				var h:=(i+1)*.25
				s.box(Vector3(3,h,.5),Vector3(0,h*.5,1.75-i*.5),hue)
		"Column","Crown pier":
			for i in 6:
				s.cyl(.59-i*.023,.56-i*.023,.82,Vector3.UP*i*.82,hue,12)
			s.cyl(.48,.72,.44,Vector3.UP*4.92,hue,12)
			if key=="Crown pier":
				s.stuff=Sculpt.Stuff.BRONZE
				for j in 9:
					var v:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/9)
					s.tube([v*.6+Vector3.UP*5.3,v*.79+Vector3.UP*5.8,v*.55+Vector3.UP*6.25],.115,.008,METAL)
				s.cyl(.7,.7,.15,Vector3.UP*5.29,METAL,12)
		"Thorn arch":
			for side in [-1,1]:
				for j in 6:
					s.box(Vector3(.92,.76,1.18),Vector3(3*side,.39+.78*j,0),ROCK)
				for i in 12:
					var a:=(i+.5)*PI/24
					var p:=Vector3(side*3*cos(a),4.68+3*sin(a),0)
					s.box(Vector3(.92,.399,1.16),p,ROCK,Vector3(0,0,side*rad_to_deg(a)))
				s.stuff=Sculpt.Stuff.BARK
				for j in 4:
					var path:=[]
					for i in 18:
						var a:=i*.52+j*1.54
						var t:=i/17.0
						path.append(Vector3(side*(3+.6*cos(a)-2.4*pow(t,4)),t*8,.7*sin(a)))
					s.tube(path,.24,.025,WOOD,7)
				s.stuff=Sculpt.Stuff.FLAGS
			s.stuff=Sculpt.Stuff.BRONZE
			s.box(Vector3(.64,1.25,1.48),Vector3(0,7.55,0),METAL,Vector3.ZERO,Vector2(1.42,1))
		"Votive bowl":
			s.lathe([Vector2(.68,0),Vector2(.54,.17),Vector2(.32,.82),Vector2(.84,1.18),Vector2(.92,1.32),Vector2(.74,1.32),Vector2(.08,.99)],Vector3.ZERO,METAL,16)
			Props.candles(s,Vector3.UP*1.18,6)
		"Leaf drift","Still leaves":
			s.stuff=Sculpt.Stuff.CLOTH
			for i in 120:
				var angle:=s.rng.randf()*TAU
				var r:=sqrt(s.rng.randf())*1.65
				var h:=s.rng.randf_range(.01,.12) if key=="Leaf drift" else s.rng.randf_range(.1,4.6)
				var tilt:=11.0 if key=="Leaf drift" else 78.0
				s.begin(Vector3(cos(angle)*r,h,sin(angle)*r),s.rng.randf_range(0,360),s.rng.randf_range(.56,1.08),Vector2(s.rng.randf_range(-tilt,tilt),s.rng.randf_range(-tilt,tilt)))
				var shade:Color=[Color("b17929"),Color("953f20"),Color("782b11"),Color("906532")][i%4]
				var widths:=[.002,.031,.024,.054,.039,.061,.035,.045,.019,.025,.001]
				for j in 10:
					var x:=(j-5)*.02
					var mid:=Vector3(x,x*x*1.1,0)
					var end:=Vector3(x+.02,(x+.02)*(x+.02)*1.1,0)
					for side in [-1,1]:
						var a:=mid+Vector3(0,widths[j]*.32,side*widths[j])
						var b:=end+Vector3(0,widths[j+1]*.32,side*widths[j+1])
						var c:=shade.lightened(.07) if side==1 else shade
						s.quad(mid,a,b,end,c)
						s.quad(end,b,a,mid,c.darkened(.12))
				s.tube([Vector3(-.14,.019,.004),Vector3(-.1,.012,0),Vector3(0,.001,0)],.002,.0007,shade.lightened(.2),3)
				s.end()
		"Root span":
			s.stuff=Sculpt.Stuff.BARK
			for i in 9:
				var x:=(i-4)*.32
				s.tube([Vector3(x,0,3),Vector3(x+.14,.32,1),Vector3(x-.1,.4,-1),Vector3(x,0,-3)],.26,.19,WOOD,8)
	return s.commit(parent)
