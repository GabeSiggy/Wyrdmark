extends Node3D
## Separate art layer on the existing street colliders. No navigation bodies or RNG changes.
const E=preload("res://tools/creative/eaves.gd")
const C=preload("res://tools/creative/courses.gd")
var pieces:={}
var wall_ids:=[]
var paving_ids:=[]
var rain:=0
var lines:=0
var rng:=RandomNumberGenerator.new()

func _init()->void:
	rng.seed=61422

func add(key:String,pose:Transform3D)->MeshInstance3D:
	var obj:MeshInstance3D
	if pieces.has(key):
		obj=MeshInstance3D.new()
		obj.mesh=pieces[key]
		add_child(obj)
	else:
		obj=E.build(key,self) if key in E.KEYS else C.build(key,self)
		pieces[key]=obj.mesh
	obj.name=key
	obj.transform=pose
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_end=44.
	return obj

func variant_id(ids:Array)->int:
	# Pick every pattern once before refilling the bag. No repeated neighbours.
	var choices:=[]
	for i in 5:
		if i not in ids.slice(ids.size()-ids.size()%5) and (ids.is_empty() or ids.back()!=i):choices.append(i)
	var next:int=choices[rng.randi_range(0,choices.size()-1)]
	ids.append(next)
	return next

func frontage(front:Node3D,row:Array)->void:
	var pose:=front.transform
	var style:=variant_id(wall_ids)
	add(C.WALL[style],pose.translated_local(Vector3(0,0,.053)))
	var side:=int(row[2])
	var x:=int(row[0])
	var lower:bool=row[1]==14
	var canopy:bool=lower and x in [-10,-9] or not lower and x==-14
	if canopy:
		add("Fish awning" if x==-10 else "Wine awning",pose.translated_local(Vector3(0,3.06,.18)))
	if lower and x==-10 or x==-8 and side==1 or not lower and x==-14:
		add("Running gutter",pose.translated_local(Vector3(2.68,0,.08)))
		rain+=1
	var level:=4.08 if not canopy else 4.5
	var off:=rng.randf_range(-.68,.68)
	if style==3 or x==-9 and side==1:
		add("Drying rail",pose.translated_local(Vector3(0,4.68,.23)))
	else:
		add("Herb balcony" if (side==-1)==lower else "Rope balcony",pose.translated_local(Vector3(off,level,.16)))
	if x%2==0:
		add("Drying rail",pose.translated_local(Vector3(-off,7.27,.15)))
	if lower and side==-1 and x in [-9,-7]:
		var item:=add("Alley clothesline",pose.translated_local(Vector3(-2.48,4.07 if x==-9 else 4.66,0)))
		var b:=item.get_aabb()
		item.scale.z=absf(98.-front.position.z)*2./b.size.z
		item.position.z-=b.position.z*item.scale.z
		lines+=1

func pave()->void:
	for area:Vector2 in [Vector2(-73.5,98),Vector2(-108.5,-56)]:
		var start:=area.x
		# Change bonds independently of the seven metre buildings. Keep the curb running.
		for length:float in [5.,7.,4.,6.,6.]:
			var s:=Sculpt.new(714+paving_ids.size())
			var style:=variant_id(paving_ids)
			C.road(s,style,length,3.,paving_ids.size())
			var deck:=s.commit(self,.37,1.,false)
			deck.position=Vector3(start+length*.5,-13.991,area.y)
			deck.name="Course"+str(paving_ids.size())
			start+=length
		assert(is_equal_approx(start-area.x,28.))
	print("UPPER ",wall_ids," roads ",paving_ids," flows ",rain," lines ",lines)
