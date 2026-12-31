extends Node3D
## Non-editable Hawmoor preview. Nothing is inserted into the active draft.
const Kit = preload("kit.gd")
const Overlook = preload("overlook.gd")
const ARCH := Vector3(32,0,-34)
var inner := Node3D.new()
var outer := Node3D.new()
var age := 0.
var approaching := false

func _ready() -> void:
	var arch := Kit.build("Thorn arch",self)
	arch.position = ARCH
	arch.scale = Vector3.ONE*.93
	var wind := preload("autumn.gd").new()
	wind.position = Vector3(33,0,-24)
	wind.rotation.y = PI*.43
	wind.scale = Vector3(.91,.8,.57)
	add_child(wind)
	var rng := RandomNumberGenerator.new()
	rng.seed = 932
	for i in 26:
		var u := i/25.
		var center := 37.-5.*smoothstep(.44,.87,u)
		var piece := Kit.build("Leaf drift",self)
		piece.position = Vector3(center+rng.randf_range(-1.65,1.65),.018,-2.-u*32.)
		piece.rotation.y = rng.randf_range(0.,TAU)
		piece.scale = Vector3.ONE*rng.randf_range(.25,.65)
	for side in [-1,1]:
		var bowl := Kit.build("Votive bowl",self)
		bowl.position = ARCH+Vector3(side*3.2,0,1.6)
		bowl.scale = Vector3.ONE*.72
	for stones in [inner,outer]:
		add_child(stones)
		Overlook._stones(stones)
	inner.position = ARCH+Vector3(0,0,-200)
	outer.position = ARCH+Vector3(0,0,-400)
	inner.scale = Vector3.ONE*1.625
	outer.scale = Vector3.ONE*2
	animate(0.)

func animate(dt: float) -> void:
	age += dt
	Overlook.lift_pair(inner,outer,age,0,.42,-.08,9.)

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not is_visible_in_tree(): return
	var p := cam.global_position
	if not get_tree().has_meta("glassmere_seen"):
		inner.hide()
		outer.hide()
		return
	if not approaching and p.x>26 and p.z < -8:
		approaching = true
		age = maxf(age,6.)
	elif approaching and (p.x<21 or p.z>0):
		approaching = false
	animate(dt if approaching else 0.)
	inner.visible = approaching
	outer.visible = approaching
