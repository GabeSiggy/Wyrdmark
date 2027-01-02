class_name GlassmereFlip
extends Node3D
## The queen turns the world over and you fall up into the other forest (LF30). The last stand that
## follows is hers: scripts/bosses/still_queen.gd.
## You really fall towards it. Half way the camera has rolled over, and in that one frame the whole forest
## turns round with you, so nothing on screen jumps. From then on down is down again, and everything that
## builds on "up" (jumping, spells, red circles) keeps working.

signal landed

## The axis everything turns about: this puts the other forest's lake at height 0.
const AXIS := 69.0
const SKY_LAKE := 138.0
const TURN_AT := 0.56
const LAND_AT := Vector3(0, 0, -30)
const EYE := 1.65
const ARENA := 46.0
## Where her foot stands on the other lake.
const FOOT_AT := Vector3(-3, 0, 17)

var w: Node3D
var player: Player
var life := ForestLife.load_default()
var turned: bool = false
var clock: float = 0.0
var eye := Camera3D.new()
var _falls: bool = true
var _her_start: Transform3D
var _from: Vector3
var _from_view: Basis
var _from_yaw: float


func _init(forest: Node3D, who: Player) -> void:
	w = forest
	player = who


func _ready() -> void:
	_from = player.global_position
	_from_view = player.camera.global_basis.orthonormalized()
	_from_yaw = player.camera_yaw
	eye.top_level = true
	eye.far = 1500.0
	eye.fov = 74.0
	add_child(eye)
	eye.global_transform = player.camera.global_transform
	if w.camera_eye == Vector3.INF or player.camera.current:
		eye.make_current()
	_her_start = w.queen_above.transform
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	_show_player(false)
	# Time stands still down there for good.
	for pack: ForestPack in w.people.packs:
		pack.process_mode = Node.PROCESS_MODE_DISABLED
	w.wildlife.stopped = true
	w.drop_watch.process_mode = Node.PROCESS_MODE_DISABLED
	# Trees further off than usual: you are about to see all of them at once.
	for m in w.find_children("*", "MultiMeshInstance3D", false, false):
		(m as GeometryInstance3D).visibility_range_end = 0.0
	_lay_lake()
	Game.announce("The world lets go of you.", Color("cfe6e2"))


func _show_player(on: bool) -> void:
	player.model.visible = on
	for plate in player.find_children("*", "Label3D", true, false):
		(plate as Node3D).visible = on


## The lake that left: a sheet of black water on the forest above, hard enough to stand on.
func _lay_lake() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(180, 180)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("071417")
	look.roughness = 0.06
	look.metallic = 0.6
	look.metallic_specular = 0.8
	var grain := FastNoiseLite.new()
	grain.frequency = 0.012
	var ripple := NoiseTexture2D.new()
	ripple.noise = grain
	ripple.seamless = true
	ripple.as_normal_map = true
	ripple.bump_strength = 2.0
	look.normal_enabled = true
	look.normal_texture = ripple
	look.normal_scale = 0.18
	look.uv1_scale = Vector3.ONE * 9.0
	sheet.material = look
	var shown := MeshInstance3D.new()
	shown.mesh = sheet
	shown.layers |= 2
	w.add_child(shown)
	shown.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, SKY_LAKE, 0))
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = EnemyBase.LAYER_WORLD
	var slab := CylinderShape3D.new()
	slab.radius = 90.0
	slab.height = 4.0
	var shape := CollisionShape3D.new()
	shape.shape = slab
	floor_body.add_child(shape)
	w.add_child(floor_body)
	floor_body.position = Vector3(0, SKY_LAKE + 2.0, 0)


static func turn_point(p: Vector3) -> Vector3:
	return Vector3(p.x, 2.0 * AXIS - p.y, -p.z)


## Where you are on the way, as if the world had never turned.
func _path(t: float) -> Vector3:
	var goal := turn_point(LAND_AT + Vector3.UP * EYE)
	var start := _from + Vector3.UP * EYE
	# A breath of floating first, then faster and faster, as falling is.
	var rise := clampf((t - 0.12) / 0.88, 0.0, 1.0)
	var p := start.lerp(goal, smoothstep(0.1, 1.0, t))
	p.y = lerpf(start.y, goal.y, rise * rise) + 1.4 * sin(minf(t / 0.2, 1.0) * PI * 0.5) * (1.0 - t)
	return p


func _process(delta: float) -> void:
	clock += delta
	if _falls:
		_fall(clock / life.fall_seconds)
	if w.awakening != null:
		w.awakening.shine(eye.global_position if _falls else player.global_position, 4.0)


func _fall(t: float) -> void:
	t = minf(t, 1.0)
	# Look: up at the black lake, then level with the shore as it comes near.
	var yaw := lerp_angle(_from_yaw, _old_yaw(), smoothstep(0.1, 0.5, t))
	var pitch := lerpf(0.0, 1.25, smoothstep(0.02, 0.3, t))
	pitch = lerpf(pitch, -0.12, smoothstep(0.66, 1.0, t))
	var roll := PI * smoothstep(0.2, TURN_AT - 0.01, t)
	var view := Basis.from_euler(Vector3(pitch, yaw, 0)) * Basis(Vector3.BACK, roll)
	view = _from_view.slerp(view, smoothstep(0.0, 0.14, t))
	var at := _path(t)
	# She goes back to the lake and turns her whole body to you, for the first time.
	var goal := Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 3.0 * 20.0 / 15.3), turn_point(Vector3(0, 0, 40)))
	(w.queen_above as Node3D).transform = _her_start.interpolate_with(goal, smoothstep(0.05, 0.5, t))
	if t >= TURN_AT and not turned:
		_turn()
	if turned:
		view = Basis(Vector3.RIGHT, PI) * view
		at = turn_point(at)
	eye.global_transform = Transform3D(view.orthonormalized(), at)
	player.global_position = at - Vector3.UP * EYE
	if w.camera_eye != Vector3.INF:
		w.camera_eye = at
	if t >= 1.0:
		_land()


## You land looking at her (+Z after the turn). Before the turn that is the same yaw mirrored.
func _old_yaw() -> float:
	return 0.0


## The one frame in which the world turns.
func _turn() -> void:
	turned = true
	w.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 2.0 * AXIS, 0)) * w.global_transform
	# Her sky light now shines on everyone who stands there.
	w.bounce.light_cull_mask = 0xFFFFF
	w.bounce.shadow_enabled = true


func _land() -> void:
	_falls = false
	player.global_position = LAND_AT + Vector3.UP * 0.1
	player.camera_yaw = PI
	player.camera_pitch = 0.0
	player.look_offset = 0.0
	player.respawn_point = LAND_AT + Vector3.UP * 0.3
	player.rescue_below = -30.0
	player.velocity = Vector3.ZERO
	_show_player(true)
	player.set_physics_process(true)
	if eye.current and w.camera_eye == Vector3.INF:
		player.camera.make_current()
		player.pivot.global_position = player.global_position + Vector3.UP * EYE
	for k in 4:
		_ripple(LAND_AT, 5.0 + k * 7.0, 0.7 + k * 0.35)
	Fx.spray(get_parent(), LAND_AT + Vector3.UP * 0.3, Color("a9d3cf"), 60, 8.0, false, 1.1)
	landed.emit()


func _ripple(at: Vector3, wide: float, seconds: float) -> void:
	Fx.ring(get_parent(), at + Vector3.UP * 0.06, Color("9fd8d2"), wide, seconds)
