extends Node3D
## City comparison only. All coordinates refer to existing open alley cells.
const D = preload("res://tools/creative/dressings.gd")
const Remains = preload("remains.gd")
# x, z, side of lane (north = -1), two hangings, left and right doorstep groups.
const FRONTS := [
	[-10,14,-1,"Fishmonger sign","Smoked fish line","Oak barrel","Catch tray","Crab pot","Glass float"],
	[-10,14,1,"Fishing net","Float garland","Tackle chest","Rope bucket","Open brine barrel","Beach pebbles"],
	[-9,14,-1,"Shutter planter","Courtyard laundry","Wash tub","Mended boots","Dyers bench","Chipped ewer"],
	[-9,14,1,"Drying herbs","Copper pan rack","Baker basket","Supper for two","Soup kettle","Kindling stack"],
	[-8,14,-1,"Ferry sign","Tide gauge","Passenger trunk","Tied luggage","Seated ferryman","Pilgrim bag"],
	[-8,14,1,"Flood tally","Patchwork cover","Quilt pallet","Toy sailboat","Rocking cradle","Tide lantern"],
	[-7,14,-1,"Wall chains","Iron grille","Chained wrist","Open coin bag","Stripped ribs","Scattered bones"],
	[-7,14,1,"Bone shrine","Torn tapestry","Kneeling mourner","Candle stubs","Skull cairn","Broken flagstones"],
	[-15,-8,1,"Hanging tools","Boarded opening","Broken cart wheel","Mossy rocks","Fallen masonry","Scattered bones"],
	[-14,-8,1,"Book shelf","Debt slate","Book stack","Open book","Ledger book","Scroll bundle"],
	[-13,-8,1,"Narrow pennant","Votive shelf","Lost pilgrim skeleton","Candle stubs","Skull","Chipped ewer"],
	[-12,-8,1,"Hooded coat","Family keepsakes","Reed hamper","Pilgrim bag","Tied luggage","Mended boots"],
	[-13,-8,-1,"Cargo pulley","Bell bracket","Quay capstan","Rope bucket","Barrel on its side","Beach pebbles"],
]
var library:={}
var placed:=0
var errors:=0
var upper:=preload("upper.gd").new()

func _ready()->void:
	build.call_deferred()

func build()->void:
	var city:=get_parent()
	city.add_child(upper)
	for row:Array in FRONTS:
		var cell:=Vector2i(row[0],row[1])
		var side:=int(row[2])
		var house:=cell+Vector2i(0,side)
		var m:LayoutMixes=city.mixes
		if m._maze.is_point_solid(cell) or not m._maze.is_point_solid(house) or m._taken_here(Vector2(house)*LayoutMixes.CELL):
			push_warning("Missing frontage at "+str(house))
			errors+=1
			continue
		var center:=LayoutMixes.spot(house,LayoutMixes.street())
		var half:=LayoutMixes.CELL*.5+LayoutMixes.FRONT*(.9 if posmod(house.x+house.y,2)==0 else 1.1)
		if m._under_planks(center)<90.:half=3.55
		var front:=Node3D.new()
		add_child(front)
		front.transform=Transform3D(Basis(Vector3.UP,PI if side>0 else 0.),center-Vector3.BACK*side*half)
		upper.frontage(front,row)
		hang(front,row[3],-1.78,1.79)
		hang(front,row[4],1.79,1.94)
		for i in 2:
			var sign_x:=1. if i else -1.
			place(front,row[5+i*2],sign_x*1.8,.13,1.13,-sign_x*9.)
			place(front,row[6+i*2],sign_x*.85,.37,.65,sign_x*17.)
		if side==-1 or row[0]==-13:
			var lamp:=OmniLight3D.new()
			front.add_child(lamp)
			lamp.position=Vector3(-.9,2.2,1.45)
			lamp.light_color=Color("ffd698")
			lamp.light_energy=2.35
			lamp.omni_range=5.8
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=15
			lamp.distance_fade_length=5
			hang(front,"Candle sconce",-.96,2.29)
	upper.pave()
	print("STREET pieces ",placed," meshes ",library.size()," errors ",errors)

func piece(parent:Node,key:String)->MeshInstance3D:
	var item:MeshInstance3D
	if not library.has(key):
		item=Remains.build(key,parent) if key in Remains.KEYS else D.build(key,parent)
		library[key]=item.mesh
	else:
		item=MeshInstance3D.new()
		item.mesh=library[key]
		parent.add_child(item)
	item.name=key
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.visibility_range_end=32
	item.visibility_range_end_margin=3
	placed+=1
	return item

func hang(front:Node3D,key:String,x:float,y:float)->void:
	var item:=piece(front,key)
	var b:=item.get_aabb()
	item.scale=Vector3.ONE*minf(1.,1.57/b.size.x)
	item.position=Vector3(x,y,.262)-item.basis*Vector3(b.get_center().x,b.get_center().y,b.position.z)

func place(front:Node3D,key:String,x:float,back:float,width:float,yaw:float)->void:
	var item:=piece(front,key)
	item.rotation_degrees.y=yaw
	var b:=item.transform*item.get_aabb()
	item.scale*=minf(1.,minf(width/b.size.x,(1.21-back)/b.size.z))
	b=item.transform*item.get_aabb()
	item.position=Vector3(x-b.get_center().x,-b.position.y,back-b.position.z)
