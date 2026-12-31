extends Node3D
## A transient practice encounter. Nothing here is added to the layout.
var player: Player
var dummy: TrainingDummy
var partner: TrainingAlly
var previous_class: StringName
var previous_trial: bool
var previous_input: bool
var previous_mode: Input.MouseMode
var shapes := {}
var flags:=[]
var pending:=[]
var elapsed:=0.
const BRUTE=preload("res://data/dungeons/salt_court/lockkeeper/drowned_brute.tres")
const THRALL=preload("res://data/dungeons/salt_court/lockkeeper/drowned_thrall.tres")

func begin(w, id: StringName) -> void:
	previous_class = Game.player_class
	previous_trial = Game.class_trial
	previous_input = Game.is_processing_unhandled_input()
	previous_mode = Input.mouse_mode
	Game.player_class = id
	Game.class_trial = false
	w.ui.hide()
	w.zones.hide()
	_solid(w.ground.surface)
	for i in w.actors.size():
		var key: String = w.layout.items[i][0]
		if key.contains(" / ") or key in ["Thorn arch", "Crown pier", "Pillar"]:
			_solid(w.actors[i])
	var start: Vector3 = w.cam.position
	start.x = clampf(start.x, -43, 43)
	start.z = clampf(start.z, -36, 18)
	var yaw: float = w.cam.rotation.y
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var side := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	player = Player.new()
	player.name = "Player"
	player.position = _feet(w, start)
	player.rotation.y = yaw
	add_child(player)
	player.camera_pitch = -.15
	for i in w.actors.size():
		var key:String=w.layout.items[i][0]
		if not key in w.Palette.GROUPS["Arena"]:continue
		var marker:MeshInstance3D=w.actors[i]
		if key=="Arena edge":
			_edge(marker.transform)
			continue
		flags.append(marker)
		marker.hide()
		var when:=0. if key=="Boss spawn" else (3. if key=="Wave one" else 10.)
		pending.append([when,_feet(w,marker.position),key])
	if pending.is_empty():
		dummy = TrainingDummy.new()
		dummy.display_name = "Practice Dummy"
		dummy.position = _feet(w, start + forward * 2.8)
		dummy.spawn_position = dummy.position
		add_child(dummy)
	else:
		release_wave(0.)
	partner = TrainingAlly.new()
	partner.position = _feet(w, start + forward * 3.5 + side * 3)
	add_child(partner)
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, false)
	Game.announce("Practice • F9 returns to Forge", Color("94e2cd"))

func _solid(node: Node) -> void:
	if node is MeshInstance3D and node.mesh and node.mesh.get_surface_count() > 0:
		var mesh: Mesh = node.mesh
		if not shapes.has(mesh):
			shapes[mesh] = mesh.create_trimesh_shape()
		if shapes[mesh]:
			var body := StaticBody3D.new()
			body.collision_layer = EnemyBase.LAYER_WORLD
			body.collision_mask = 0
			var collision := CollisionShape3D.new()
			collision.shape = shapes[mesh]
			body.add_child(collision)
			add_child(body)
			body.global_transform = node.global_transform
	for child in node.get_children():
		_solid(child)

func _feet(w, point: Vector3) -> Vector3:
	point.y = w.ground.height(point.x, point.z)
	for i in w.actors.size():
		var key: String = w.layout.items[i][0]
		if key.get_slice(" / ", 0) not in ["Floor", "Bridge", "Steps"]:
			continue
		var obj: MeshInstance3D = w.actors[i]
		var bounds: AABB = obj.transform * w.footprint(obj)
		if Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z).has_point(Vector2(point.x,point.z)):
			point.y = maxf(point.y, bounds.end.y)
	return point + Vector3.UP * .12

func _edge(pose:Transform3D)->void:
	var body:=StaticBody3D.new()
	body.collision_layer=EnemyBase.LAYER_WORLD
	var shape:=BoxShape3D.new()
	shape.size=Vector3(4.,3.,.14)*pose.basis.get_scale().abs()
	var wall:=CollisionShape3D.new()
	wall.shape=shape
	wall.position.y=shape.size.y*.5
	body.transform=pose.orthonormalized()
	body.add_child(wall)
	add_child(body)

func release_wave(dt:float)->void:
	elapsed+=dt
	for i in range(pending.size()-1,-1,-1):
		var row:Array=pending[i]
		if row[0]>elapsed:continue
		pending.remove_at(i)
		var boss:bool=row[2]=="Boss spawn"
		var mob:=Enemy.from_data(BRUTE if boss else THRALL)
		mob.is_boss=boss
		mob.position=row[1]
		mob.spawn_position=mob.position
		add_child(mob)
		mob.engage()

func _physics_process(_dt: float) -> void:
	if not pending.is_empty():release_wave(_dt)
	if player and player.position.y < -15:
		player.position = player.respawn_point
		player.velocity = Vector3.ZERO

func finish(w) -> void:
	for marker in flags:marker.show()
	Game.player_class = previous_class
	Game.class_trial = previous_trial
	Game.set_process_unhandled_input(previous_input)
	w.cam.make_current()
	w.ui.show()
	w.zones.show()
	Input.mouse_mode = previous_mode
