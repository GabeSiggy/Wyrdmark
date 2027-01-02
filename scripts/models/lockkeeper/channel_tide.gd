extends Node3D
## A travelling crest above each draining half. The cast clock drives every
## segment, including late joins. No colliders, independent clocks or damage.
const PIECES:=48
var banks:Array[MultiMeshInstance3D]=[]

func _ready() -> void:
	process_priority=-1
	get_tree().node_added.connect(_watch)
	for node in get_tree().get_nodes_in_group(&"enemies"): _watch(node)
	top_level=true
	global_transform=Transform3D.IDENTITY
	var curl:=SphereMesh.new()
	curl.radial_segments=8
	curl.rings=4
	var foam:=StandardMaterial3D.new()
	foam.albedo_color=Color("a3ceca")
	foam.roughness=.38
	curl.material=foam
	for i in 2:
		var strip:=MultiMeshInstance3D.new()
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=curl
		mesh.instance_count=PIECES*3
		strip.multimesh=mesh
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.visible=false
		add_child(strip)
		banks.append(strip)

func show_draw(halves:Array[SluiceHalf],phase:float,level:float) -> void:
	for i in banks.size():
		var bank:=banks[i]
		bank.visible=phase>=0 and i<halves.size() and halves[i].is_wet
		if not bank.visible: continue
		var h:=halves[i]
		for row in 3:
			var t:=fposmod(phase*2+row/3.0,1.0)
			var height:=sin(PI*t)*(.2+.22*phase)
			for j in PIECES:
				var wave:=sin(j*.87+phase*17+row)
				var pos:=Vector3(h.side*(9.4-18.8*t+.18*wave),level-.04,-17.25+j*.735)
				var size:=Vector3(.43,height*(1+.4*wave)+.01,1.08)
				bank.multimesh.set_instance_transform(row*PIECES+j,h.global_transform*Transform3D(Basis.from_scale(size),pos))

func rebound(_at:Vector3,_room:Node3D) -> void:
	for bank in banks: bank.hide()

const WetHide:=preload("wet_hide.gd")
var finishes:Dictionary={}
var focus:Enemy
var bars:Dictionary={}

func _watch(node:Node) -> void:
	var e:=node as Enemy
	if not e or not e.data or e.data.id not in [&"drowned_thrall",&"drowned_brute"]: return
	if e.is_node_ready(): _register(e)
	else: e.ready.connect(_register.bind(e),CONNECT_ONE_SHOT)

func _register(e:Enemy) -> void:
	if bars.has(e) or not e.model is RealTrashModel: return
	# An entire group can arrive after this frame's focus pass.
	e._name_label.hide()
	for child in e.get_children():
		if child is EnemyHealthBar:
			child.hide()
			bars[e]=child
			e.tree_exiting.connect(_forget.bind(e),CONNECT_ONE_SHOT)
			break
	WetHide.new().dress(e.model as RealTrashModel,finishes)
	if e.data.id==&"drowned_brute":
		protector=e
		BruteGear.new().dress(e.model as RealTrashModel)
		e._name_label.modulate=Color("ffcf82")

func _forget(e:Enemy) -> void:
	bars.erase(e)
	if focus==e: focus=null

# Only the gallery's own Thrall resource. Guests create their local models
# through the regular spawn path. Focus is local to each viewport.
func _process(_delta:float) -> void:
	_links()
	var cam:=get_viewport().get_camera_3d()
	var best:Enemy
	var score:=INF
	var center:=get_viewport().get_visible_rect().size*.5
	for e:Enemy in bars:
		if e.is_dead or not e.model: continue
		if not cam: continue
		e._name_label.hide()
		if not e.is_visible_in_tree() or not cam.is_position_in_frustum(e.center()): continue
		if e.is_heavy(): _plate(e,cam)
		var offset:=cam.unproject_position(e.center())-center
		var rank:=offset.length()/maxf(1,center.y)
		if e==focus: rank-=.09
		if e==protector: rank-=.45
		if e._target_ring.visible: rank-=3.0
		if e._hover_ring.visible: rank-=6.0
		if rank<score:
			score=rank
			best=e
	focus=best

func _plate(best:Enemy,cam:Camera3D) -> void:
	var scale_by:=clampf(cam.global_position.distance_to(best.center())*.132,.15,1)
	var label:=best._name_label
	label.pixel_size=.0044*scale_by
	label.position.y=minf(best.body_height+.34,cam.global_position.y-best.global_position.y+.18+scale_by*1.05)
	label.show()
	var bar:=bars[best] as EnemyHealthBar
	if bar:
		var quad:=bar.mesh as QuadMesh
		quad.size=Vector2(1.22,.108)*scale_by
		quad.center_offset.y=-quad.size.y*.5
		bar.position.y=label.position.y-.13*scale_by
		bar.material_override.set_shader_parameter(&"size",Vector2(1.22,.108))

const BruteGear:=preload("brute_gear.gd")
var protector:Enemy
var links:MultiMesh

func _links() -> void:
	if not is_instance_valid(protector) or protector.is_dead or not protector.model:
		if links: links.visible_instance_count=0
		return
	if not links:
		var batch:=MultiMeshInstance3D.new()
		links=MultiMesh.new()
		links.transform_format=MultiMesh.TRANSFORM_3D
		links.mesh=CharacterModel.ring(.63,1.0)
		links.instance_count=192
		batch.multimesh=links
		batch.material_override=CharacterModel.mat(Color("eeb15d"),.78)
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	var n:=0
	for e:Enemy in bars:
		if e.is_dead or not e.auras.has(&"warded"): continue
		var start:=protector.global_position+Vector3.UP*2.43
		var end:=e.global_position+Vector3.UP*1.5
		var span:=start.distance_to(end)
		var count:=clampi(ceili(span/.32),4,32)
		for j in count:
			if n>=links.instance_count: break
			var t:=(j+.5)/count
			var slope:=(end-start)+Vector3.DOWN*2.4*(1-2*t)
			var aim:=Basis.looking_at(slope.normalized(),Vector3.UP if absf(slope.normalized().y)<.98 else Vector3.RIGHT)
			var basis:=(aim*Basis(Vector3.FORWARD,(j%2)*PI*.5)).scaled_local(Vector3(.064,.07,span*.53/count))
			var point:=start.lerp(end,t)+Vector3.DOWN*2.4*t*(1-t)
			links.set_instance_transform(n,Transform3D(basis,point))
			n+=1
	links.visible_instance_count=n
