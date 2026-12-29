extends Node3D
## A travelling crest above each draining half. The cast clock drives every
## segment, including late joins. No colliders, independent clocks or damage.
const PIECES:=48
var banks:Array[MultiMeshInstance3D]=[]

func _ready() -> void:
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

func rebound(at:Vector3,room:Node3D) -> void:
	for bank in banks: bank.hide()
	var spot:=at+Vector3.UP*.7
	Fx.spray(room,spot,Fx.WATER_COLOR,36,8.0)
	Fx.ring(room,spot,Color("a3ceca"),4.2,.8)
