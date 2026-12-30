extends RefCounted
## A separate first-open draft. Hang each row against the wall, leaving the coping clear.
const Ferry = preload("ferry.gd")
const Quays = preload("quays.gd")
const Ossuary = preload("ossuary.gd")
const BAYS := [
	[
		["Fishing net","Bell bracket","Gaol keys","Hanging tools"],
		["Quayside barrel pair","Open brine barrel","Oak barrel","Rope bucket","Barrel on its side","Tackle chest"],
	],
	[
		["Narrow pennant","Drying herbs","Book shelf","Apothecary shelf"],
		["Flour bags","Pilgrim bag","Bottle cluster","Book stack","Open book","Scroll bundle"],
	],
	[
		["Torn tapestry","Wall chains","Bone shrine","Votive shelf"],
		["Skull cairn","Fallen masonry","Candle stubs","Lost pilgrim skeleton","Scattered bones","Skull"],
	],
	[
		["Boarded opening","Iron grille","Wall wheel","Candle sconce"],
		["Broken cart wheel","Mossy rocks","Broken flagstones","Open coin bag","Beach pebbles","Ledger book"],
	],
	[Quays.QUAY_WALL,Quays.QUAY],
	[Quays.STREET_WALL,Quays.STREET],
	[Ferry.SIGNS,Ferry.LANDING],
	[Ferry.HOME,Ferry.SHELTER],
	[Ossuary.WALL,Ossuary.GROUND],
]

static func seed_draft(w) -> void:
	for i in BAYS.size():
		var mid:float=[-6.,-2.,2.,6.,-10.,10.,-14.,14.,18.][i]
		w.layout.items.append(["Wall / Stone",Transform3D(Basis.IDENTITY,Vector3(mid,0,-1))])
		for group in 2:
			var keys:Array=BAYS[i][group]
			for j in keys.size():
				var key:String=keys[j]
				var piece:MeshInstance3D=w.make(key)
				var box:AABB=w.footprint(piece)
				piece.free()
				var at:Vector3
				var pivot:=box.get_center()
				var size:=1.0
				if group==0:
					size=minf(1.0,1.42/box.size.y)
					at=Vector3(mid-1+2*(j%2),2.24 if j<2 else .76,-.71)
					pivot.z=box.position.z
				else:
					size=minf(1.0,minf(1.19/box.size.x,1.55/box.size.z))
					at=Vector3(mid+1.31*(j%3-1),0,1.1 if j<3 else 3.15)
					at.y=w.ground.height(at.x,at.z)
					pivot.y=box.position.y
				w.layout.items.append([key,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),at-pivot*size)])
