class_name Player
extends CharacterBody3D
## The player character: movement, camera, health, water and crowd control.
## Combat lives in a ClassCombat child (one per class, picked by Game.player_class),
## targeting in TargetSelector.

signal died
signal respawned
signal damaged(amount: float)
signal jumped

const SPEED := 6.5
const JUMP_VELOCITY := 6.0
## Metres per second while something pulls you.
const PULL_SPEED := 14.0

## Which class this character is. Your own Player takes Game.player_class; a friend's copy
## (RemotePlayer) is told theirs.
var class_id: StringName = &""
## Network id of the machine that controls this character (1 offline and for the host).
var peer_id: int = 1
var tuning: CombatTuning
var max_health: float = 10000.0
var health: float = 10000.0
var auras := AuraSet.new()
var is_dead: bool = false
## What worn gear, enchants and vows add up to (gearing spec R18). A friend's copy keeps an empty
## one: their own machine does their sums.
var gear := GearStats.new()
## The Phoenix bargain's Burning, ember and Rebirth. Null on a friend's copy.
var vows: VowEffects
var water_seconds: float = 0.0
## What the player is holding: &"", &"hunt_rune" or &"name_rune".
var carrying: StringName = &""
var last_damage_time: float = -100.0
var respawn_point: Vector3
var external_velocity: Vector3 = Vector3.ZERO
## A dash moves at a fixed speed for a fixed time, then stops (Riptide, Willow Step).
var _dash_velocity: Vector3 = Vector3.ZERO
var _dash_remaining: float = 0.0
var is_moving: bool = false
## Wispmire's Mire Grip (W5): only ticks in levels with a BogController.
var mire_grip := MireGrip.new()
var _mire_last_position: Vector3
## Set by the HUD each frame: the closest thing F would use.
var nearby_interactable: Interactable = null

# Camera
var camera_yaw: float = 0.0
var camera_pitch: float = -0.3
var zoom: float = 8.0
## Admin panel: flying through walls, unseen by enemies that aren't fighting yet (AP2).
var flying: bool = false
var fly_speed: float = 1.0
var mouselook: bool = false
## Left mouse was pressed on the world (not on a window) and is still down. With the right button
## also held, the character runs forward (settings spec S21).
var left_mouse_held: bool = false
## Left held and dragged: the camera orbits while the character keeps facing camera_yaw (S28).
var free_looking: bool = false
## How far the camera is turned away from the character's facing, in radians.
var look_offset: float = 0.0
## Where left was pressed, and how far the mouse has moved since. The pointer is only hidden after
## a real drag, and comes back to the same spot (S29).
var _left_press_at: Vector2
var _left_travel: float = 0.0
## True while the player's own keys, stick or mouse run are moving the character.
var _steering_feet: bool = false
var framing := CameraFraming.new(load("res://data/tuning/camera_tuning.tres") as CameraTuning)
var action_camera: bool = true
var basic := preload("res://scripts/combat/basic_attack.gd").new()
## Game.time until which an aimed ability keeps the action camera on.
var _aim_camera_until: float = 0.0
var _aim_camera_was_on: bool = false

var pivot: Node3D
var spring: SpringArm3D
var camera: Camera3D
var first_person := false
var _orbit_near := 0.05
const EYE_HEIGHT := 1.65
const EYE_PITCH := 1.43
const EyeWeapon := preload("res://scripts/player/eye_weapon.gd")
var eye_weapon: EyeWeapon
var gait := preload("res://scripts/player/eye_gait.gd").new()
var combat: ClassCombat
var targeting: TargetSelector
var _gravity: float = 20.0
## Fall lower than this and you are put back. A deep place sets it lower.
var rescue_below: float = -15.0
var _pull_point: Vector3
var _pull_remaining: float = 0.0
## While a hook carries you through the air: the height it holds you at. INF = nothing does.
var _haul_height: float = INF
## A slow drift (Morrigh's Devour). Unlike pull_toward it never interrupts casting
## and does not count as moving, so casts keep going.
var _drift_point: Vector3
var _drift_speed: float = 0.0
var _drift_stop: float = 0.0
var _drift_remaining: float = 0.0
## Sideways speed kept while airborne (WoW-style jumps, game feel spec G1).
var _air_lock: Vector3 = Vector3.ZERO
var _body_mat: StandardMaterial3D
## The class model (models spec V13).
var model: ClassModel
var _base_color: Color = Color(0.22, 0.32, 0.5)
var _carry_orb: MeshInstance3D
var _carry_mat: StandardMaterial3D


func _ready() -> void:
	if Settings.first_person:
		camera_pitch = 0.0
	# Hold descending ramps and shallow treads. Godot releases snap on ascent.
	floor_snap_length = 0.22
	add_to_group(&"player")
	# Every party member, local or not, is in "party" (group roles spec: threat, party buffs).
	add_to_group(&"party")
	if class_id == &"":
		class_id = Game.player_class
	peer_id = Net.local_peer_id()
	tuning = load("res://data/tuning/combat_tuning.tres")
	collision_layer = EnemyBase.LAYER_PLAYER
	collision_mask = EnemyBase.LAYER_WORLD | EnemyBase.LAYER_ENEMY
	respawn_point = global_position
	camera_yaw = rotation.y
	_build_camera()
	targeting = TargetSelector.new()
	targeting.name = "TargetSelector"
	add_child(targeting)
	combat = Game.make_combat()
	combat.name = "Combat"
	add_child(combat)
	combat.ability_used.connect(_on_ability_used)
	vows = VowEffects.new(self)
	combat.ability_used.connect(vows.on_cast)
	combat.dealt_damage.connect(func(hit: HitInfo, _target: EnemyBase) -> void: vows.on_hit(hit))
	Feel.attach(self)
	_build_body()
	add_child(Nameplate.new())
	Cosmetics.look_changed.connect(_rebuild_model)
	_apply_gear()
	health = max_health
	Game.gear_changed.connect(_apply_gear)
	Settings.menu_opened.connect(_cancel_primary)
	_update_mouse_mode.call_deferred()


## Colours, body and wardrobe for the model. A friend's copy (RemotePlayer) uses their look, not yours.
func model_look() -> Dictionary:
	return Game.class_look(class_id)


## Model per class (scripts/models/class_model.gd): a hooded Stormcaller with a staff, a broad
## armoured Barrow Knight with a greatsword, or an antlered Ogham Seer in a mantle of leaves.
func _build_body() -> void:
	var look := model_look()
	_base_color = look["body"]
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	model = ClassModel.new().build(class_id, look)
	model.host = self
	add_child(model)
	_body_mat = model.body_material
	# Glowing orb overhead while carrying a rune
	_carry_orb = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.25
	orb.height = 0.5
	_carry_orb.mesh = orb
	_carry_mat = StandardMaterial3D.new()
	_carry_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_carry_mat.albedo_color = Color(0.5, 1.0, 0.6)
	_carry_orb.material_override = _carry_mat
	_carry_orb.position.y = 2.6
	_carry_orb.visible = false
	add_child(_carry_orb)


## The wardrobe or Mirror changed your look (cosmetics spec K7): swap in a new model.
func _rebuild_model() -> void:
	var look := model_look()
	_base_color = look["body"]
	if model != null:
		model.queue_free()
	model = ClassModel.new().build(class_id, look)
	model.host = self
	add_child(model)
	_body_mat = model.body_material


func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.name = "CameraPivot"
	pivot.top_level = true
	add_child(pivot)
	spring = SpringArm3D.new()
	spring.spring_length = zoom
	spring.collision_mask = EnemyBase.LAYER_WORLD
	spring.margin = 0.2
	pivot.add_child(spring)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	spring.add_child(camera)
	# Shift the camera a little to the right, over the shoulder.
	camera.position = Vector3(framing.tuning.shoulder_offset, 0, 0)


## Where spells come from.
func hand_position() -> Vector3:
	return global_position + Vector3(0, 2.0, 0) + global_basis.x * 0.5


func center() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)


func facing() -> Vector3:
	return -global_basis.z


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and _pad_in_window():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and FourSpells.on and action_camera:
			# Aiming already turns you, so right click is free for the hard hit (four-spells FS13).
			combat.right_button(mb.pressed)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			mouselook = mb.pressed
			if mb.pressed:
				_face_camera()
			_update_mouse_mode()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_by(-0.8)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_by(0.8)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_left_button(mb)
	elif event is InputEventMouseMotion and _free_look(event as InputEventMouseMotion):
		pass
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		camera_yaw -= mm.relative.x * Settings.mouse_turn_per_pixel() / combat.zoom_now()
		_pitch_by_mouse(mm)
	elif event.is_action_pressed(&"rest") and not flying:
		start_rest()
	elif event.is_action_pressed(&"interact"):
		if nearby_interactable != null and is_instance_valid(nearby_interactable) and not is_dead:
			nearby_interactable.use(self)
	elif event.is_action_pressed(&"toggle_perspective"):
		if not _keys_are_taken() and not GameWindow.open_count and not Settings.is_menu_open() and camera.current:
			Settings.first_person = not Settings.first_person
			Game.announce("First person" if Settings.first_person else "Third person", Color(0.7, 0.9, 1.0))
	elif event.is_action_pressed(&"toggle_action_camera"):
		basic.stop()
		action_camera = not action_camera
		if action_camera:
			_face_camera()
			framing.settling_pitch = Settings.data.cinematic_action_camera
		_update_mouse_mode()
		Game.announce("Aim with the crosshair. Hold left click to attack." if action_camera else "Cursor free. Press V to steer and attack.", Color(0.7, 0.9, 1.0))
	elif event.is_action_pressed(&"clear_target"):
		basic.stop()
		Settings.open_menu()


## True while the action camera uses its cinematic framing (action camera spec AC1, AC2).
func cinematic() -> bool:
	return not first_person and action_camera and Settings.data.cinematic_action_camera


func _zoom_by(metres: float) -> void:
	if first_person:
		return
	if cinematic():
		framing.zoom_by(metres)
	else:
		zoom = clampf(zoom + metres, 2.5, 20.0)


func _cancel_primary() -> void:
	basic.stop()
	left_mouse_held = false
	free_looking = false
	mouselook = false


func _left_button(mb: InputEventMouseButton) -> void:
	left_mouse_held = mb.pressed
	if not mb.pressed:
		basic.stop(false) # Finish an already committed practice swing.
	elif action_camera and GameWindow.open_count == 0 and not Settings.is_menu_open() and can_act():
		basic.held = true
	if not mb.pressed:
		free_looking = false
		_update_mouse_mode()
		return
	_left_press_at = mb.position
	_left_travel = 0.0

func _pointer_hidden_by_free_look() -> bool:
	return free_looking and _left_travel >= Settings.tuning.free_look_drag_pixels


## Moving the mouse with left held turns only the camera (S28). Returns true if it used the movement.
func _free_look(mm: InputEventMouseMotion) -> bool:
	if not left_mouse_held or mouselook or action_camera or aim_camera_active():
		return false
	free_looking = true
	_left_travel += mm.relative.length()
	if _pointer_hidden_by_free_look() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_update_mouse_mode()
	look_offset = wrapf(look_offset - mm.relative.x * Settings.mouse_turn_per_pixel(), -PI, PI)
	_pitch_by_mouse(mm)
	return true


## Sensitivity and invert-Y come from the settings menu (settings spec S11).
func _pitch_by_mouse(mm: InputEventMouseMotion) -> void:
	if absf(mm.relative.y) > 1.0:
		framing.settling_pitch = false
	var y_sign := -1.0 if Settings.data.invert_mouse_y else 1.0
	_pitch_by(-mm.relative.y * Settings.mouse_turn_per_pixel() * y_sign / combat.zoom_now())


## Turns the character to where the camera looks, without moving the view (S30).
func _face_camera() -> void:
	camera_yaw += look_offset
	look_offset = 0.0
	free_looking = false


## After a free look the camera drifts back behind you while you walk, never while you stand still
## (S30). The player can turn that off or change its speed (S31). Aimed abilities always bring it back.
func _settle_free_look(delta: float, aiming: bool) -> void:
	_free_swallowed_pointer()
	if aiming:
		free_looking = false
	var t := framing.tuning
	if aiming:
		look_offset = CameraFraming.recenter(look_offset, t.aim_recenter_degrees_per_second, t.recenter_ease * 4.0, delta)
	elif Settings.data.recenter_camera and _steering_feet and not free_looking:
		look_offset = CameraFraming.recenter(look_offset, Settings.data.recenter_speed, t.recenter_ease, delta)


func _notification(what: int) -> void:
	# Alt-tabbing away swallows the button release, so let go of the mouse here (S23).
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and (mouselook or left_mouse_held or basic.held):
		basic.stop()
		mouselook = false
		left_mouse_held = false
		_update_mouse_mode()


## A window or the menu can swallow a button release. The real button state wins (S23).
func _drop_released_buttons() -> void:
	mouselook = mouselook and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	left_mouse_held = left_mouse_held and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	free_looking = free_looking and left_mouse_held


## Shows the pointer again if a window swallowed the release that should have done it (S23).
func _free_swallowed_pointer() -> void:
	var right_gone := mouselook and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var left_gone := free_looking and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if right_gone or left_gone:
		_update_mouse_mode()


## Two-button travel belongs to free-cursor mode. Steering mode reserves left for attacks.
func mouse_running() -> bool:
	_free_swallowed_pointer()
	_drop_released_buttons()
	return not action_camera and mouselook and left_mouse_held


## Which way the player wants to go, from keys, stick and mouse together: x is right, y is back.
## Movement and dashes both read this.
func move_input() -> Vector2:
	if _keys_are_taken():
		return Vector2.ZERO
	return combine_move(Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back"), mouse_running())


## Typing in a text box (the ability search, a party code) mustn't walk you around or make you jump.
## A controller steers the open window instead of the character.
func _keys_are_taken() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit or _pad_in_window()


func _pad_in_window() -> bool:
	return Settings.using_pad and GameWindow.open_count > 0


## Adds the two-button run to the keys. Holding back cancels it out, as in WoW.
static func combine_move(keys: Vector2, run_forward: bool) -> Vector2:
	if not run_forward:
		return keys
	return Vector2(keys.x, clampf(keys.y - 1.0, -1.0, 1.0)).limit_length(1.0)


func _update_mouse_mode() -> void:
	if GameWindow.open_count > 0 or Settings.is_menu_open():
		basic.stop()
		MousePointer.show(get_viewport())
		return
	_drop_released_buttons()
	var wants := mouselook or _pointer_hidden_by_free_look() or ((action_camera or aim_camera_active()) and GameWindow.open_count == 0)
	if wants:
		# A free look starts a few pixels after the press, so it names the spot itself.
		MousePointer.hide(_left_press_at if _pointer_hidden_by_free_look() else get_viewport().get_mouse_position())
	else:
		MousePointer.show(get_viewport())


## True while an aimed ability is casting or just fired: the action camera is forced on
## (WoW-style camera normally, action camera only for action combat abilities).
func aim_camera_active() -> bool:
	if Game.time < _aim_camera_until:
		return true
	return combat != null and combat.casting != null and combat.casting.is_aimed() and combat.casting.snaps_action_camera


func _on_ability_used(a: AbilityData) -> void:
	if model != null:
		model.use_ability(a)
	if a.is_aimed() and a.snaps_action_camera:
		_aim_camera_until = Game.time + tuning.aimed_camera_hold_seconds
		_update_mouse_mode()


func can_act() -> bool:
	return not is_dead and not auras.has(&"stunned") and not auras.has(&"charmed")


func can_move() -> bool:
	return can_act() and not auras.has(&"rooted")


# ---------------------------------------------------------------- movement

## Admin panel, free fly (AP2): through walls, toward where the camera looks. Jump goes up, rest goes down.
func _fly(delta: float) -> void:
	rotation.y = camera_yaw
	velocity = Vector3.ZERO
	external_velocity = Vector3.ZERO
	_air_lock = Vector3.ZERO
	_dash_remaining = 0.0
	_haul_height = INF
	cancel_pull()
	stop_drift()
	var input := move_input() if not is_dead else Vector2.ZERO
	var dir := Basis.from_euler(Vector3(camera_pitch, camera_yaw, 0.0)) * Vector3(input.x, 0.0, input.y)
	if not _keys_are_taken() and not is_dead:
		dir.y += Input.get_axis(&"rest", &"jump")
	global_position += dir.limit_length(1.0) * tuning.fly_speed * fly_speed * delta
	is_moving = false
	water_seconds = 0.0


func _physics_process(delta: float) -> void:
	if flying:
		_fly(delta)
		return
	# Turn the character to face where the camera looks (action-MMO style, A/D strafe).
	rotation.y = camera_yaw
	var input := Vector2.ZERO
	if can_move():
		input = move_input()
	_steering_feet = input.length() > 0.1
	var dir := (global_basis * Vector3(input.x, 0.0, input.y)).normalized()
	var speed := SPEED * slow_multiplier()
	var v := dir * speed
	# WoW-style jumps: on the ground your keys set your speed; in the air you keep the
	# speed you took off with (game feel spec G1). Turning the camera still turns you.
	if is_on_floor():
		_air_lock = v
	else:
		v = AirMotion.horizontal(_air_lock, v, tuning.air_control)
	if _pull_remaining > 0.0:
		_pull_remaining -= delta
		var to := _pull_point - global_position
		to.y = 0.0
		v = to.normalized() * PULL_SPEED if to.length() > 1.0 else Vector3.ZERO
	if _drift_remaining > 0.0:
		_drift_remaining -= delta
		if auras.has(&"charmed"):
			# A siren's song (salt-court NB31): you look at her while you walk.
			var her := _drift_point - global_position
			camera_yaw = lerp_angle(camera_yaw, atan2(-her.x, -her.z), minf(1.0, 4.0 * delta))
		var dr := _drift_point - global_position
		dr.y = 0.0
		if dr.length() > _drift_stop:
			v += dr.normalized() * _drift_speed
	velocity.x = v.x + external_velocity.x
	velocity.z = v.z + external_velocity.z
	if _dash_remaining > 0.0:
		# The dash replaces normal movement while it lasts, then ends with no slide.
		_dash_remaining -= delta
		velocity.x = _dash_velocity.x
		velocity.z = _dash_velocity.z
	if is_on_floor():
		if Input.is_action_just_pressed(&"jump") and can_move() and not _keys_are_taken():
			velocity.y = JUMP_VELOCITY
			jumped.emit()
	else:
		velocity.y = combat.fall(velocity.y, _gravity * delta)
	if external_velocity.y > 0.0:
		velocity.y = external_velocity.y
		external_velocity.y = 0.0
	if _haul_height < INF:
		velocity.y = clampf((_haul_height - global_position.y) * 6.0, -12.0, 12.0)
		if _pull_remaining <= 0.0:
			_haul_height = INF
	external_velocity.x = move_toward(external_velocity.x, 0.0, 18.0 * delta)
	external_velocity.z = move_toward(external_velocity.z, 0.0, 18.0 * delta)
	move_and_slide()
	_update_mire_grip(delta)
	is_moving = input.length() > 0.1 or not is_on_floor() or _pull_remaining > 0.0
	# Water: Soaked after standing in it for 2s (dungeon spec D5).
	if WaterZone.any_contains(get_tree(), global_position):
		water_seconds += delta
		if water_seconds >= tuning.water_seconds_to_soak:
			apply_soaked(tuning.soaked_duration)
	else:
		water_seconds = 0.0
	if global_position.y < rescue_below:
		global_position = respawn_point
		velocity = Vector3.ZERO


## Wispmire W5: standing still on peat too long slows you until you move a few metres.
## Movement is measured frame to frame, so knockbacks, pulls and dashes free you too.
func _update_mire_grip(delta: float) -> void:
	var bog := BogController.active(get_tree())
	var before := _mire_last_position
	_mire_last_position = global_position
	if bog == null or is_dead:
		return
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	var was := mire_grip.gripped
	var gripped := mire_grip.update(delta, bog.is_grounded(global_position), moved, bog.tuning)
	if gripped and not was:
		auras.apply(&"mire_grip", INF, bog.tuning.mire_grip_slow)
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.5, 0), "Mire Grip!", Color(0.6, 0.45, 0.25))
	elif was and not gripped:
		auras.remove(&"mire_grip")


func slow_multiplier() -> float:
	var m := 1.0
	if auras.has(&"mire_grip"):
		m *= 1.0 - auras.value(&"mire_grip")
	if auras.has(&"grave_chill"):
		m *= 1.0 - 0.1 * auras.value(&"grave_chill")
	if auras.has(&"fog_bank"):
		# Fog Bank stores its speed multiplier as the aura's value (loadout tuning).
		m *= auras.value(&"fog_bank") if auras.value(&"fog_bank") > 0.0 else 1.3
	# A lullaby in the choir (salt-court NB30): sleepier and slower while you stand still.
	m *= 1.0 - auras.value(&"sleepy")
	# Wading in the drained city's deep water (salt-court NB11).
	m *= 1.0 - auras.value(&"wading")
	# The Widow's threads stick to you (glassmere/widow.md WU4).
	m *= 1.0 - auras.value(&"silk")
	# Wildwood Stride (the Seer's Walking Grove).
	m *= 1.0 + auras.value(&"wildwood_stride")
	# Water charges a lightning spell used (four-spells FS9).
	m *= 1.0 + auras.value(&"storm_rush")
	if combat != null:
		m *= combat.speed_multiplier()
	# Waystone Stride (zone spec Z18): faster out of combat in Cairnmoor.
	if auras.has(&"waystone_stride") and not in_combat():
		m *= 1.0 + auras.value(&"waystone_stride")
	return maxf(m, 0.3)


func _process(delta: float) -> void:
	# Aimed abilities force the action camera on, then hand the mouse back.
	var aim_on := aim_camera_active()
	if aim_on != _aim_camera_was_on:
		_aim_camera_was_on = aim_on
		_update_mouse_mode()
	_controller_look(delta)
	_settle_free_look(delta, aim_on)
	_place_camera(delta)
	basic.tick(self)
	_party_check -= delta
	if _party_check <= 0.0:
		_party_check = 0.5
		_refresh_party_buffs()
		if gear.waves.has("Stamina"):
			_apply_gear()
	if is_dead:
		return
	var expired := auras.tick(delta)
	if &"bindrune_seal" in expired:
		bound()
	# Birch Blessing (G15): a little healing every second in combat.
	var regen := party_buff("regen_per_second")
	if regen > 0.0 and in_combat() and health < max_health:
		health = minf(max_health, health + max_health * regen * receive_heal_multiplier() * delta)
	vows.tick(delta)
	if is_dead:
		return
	# Tidebound, 4 pieces (dungeon spec, "enchant set").
	if water_seconds > 0.0 and gear.effect("water_heal") > 0.0:
		receive_heal(max_health * gear.effect("water_heal") * delta, false)
	# Slow out-of-combat regen; Rest (C) is the fast way back to full.
	if not in_combat() and health < max_health:
		health = minf(max_health, health + max_health * tuning.out_of_combat_heal_per_second * delta)
	_tick_rest(delta)
	# Pull pressure (dungeon spec D28, D33): Bleed stacks and Death Throes tick every frame.
	if auras.has(&"bleed"):
		var bleed := ThreatMath.bleed_per_second(auras.value(&"bleed"), tuning.bleed_damage_per_stack)
		take_damage(bleed * delta * Game.enemy_damage_scale(), &"physical", "Bleed", false)
	if not _death_throes.is_empty():
		var dps := 0.0
		var keep: Array[Vector2] = []
		for t in _death_throes:
			dps += t.x
			if t.y - delta > 0.0:
				keep.append(Vector2(t.x, t.y - delta))
		_death_throes = keep
		take_damage(dps * delta, &"shadow", "Death Throes", false)
	# Blood Scrawl bleed (Morrigh).
	if auras.has(&"blood_scrawl"):
		take_damage(max_health * tuning.blood_scrawl_health_per_second * auras.value(&"blood_scrawl") * delta * Game.enemy_damage_scale(), &"physical", "Blood Scrawl", false)
	_carry_orb.visible = carrying != &""
	if carrying == &"hunt_rune":
		_carry_mat.albedo_color = Color(0.4, 1.0, 0.5)
	elif carrying == &"name_rune":
		_carry_mat.albedo_color = Color(1.0, 0.85, 0.3)
	_body_mat.albedo_color = _base_color.lerp(Color(0.2, 0.5, 1.0), 0.5 if is_soaked() else 0.0)


# ---------------------------------------------------------------- group roles (party buffs, threat)

## Party buff multipliers (group roles spec G9), refreshed every half second.
var party_buffs: Array[StringName] = []
var _party_mults: Dictionary = {}
var _party_check: float = 0.0


func party_class_id() -> StringName:
	return class_id if class_id != &"" else Game.player_class


func threat_multiplier() -> float:
	return combat.threat_multiplier() if combat != null else 1.0


## Testing stand-in for slotted passives until the loadout pool (build discovery, PR 16) is in:
## autotests put buff ids here.
var debug_party_buff_ids: Array[StringName] = []


## The party buffs and curses this player brings: its class options that are slotted as loadout
## passives (group roles spec G16). Each also applies to the player, solo too (G9).
func party_buff_ids() -> Array[StringName]:
	var list: Array[StringName] = []
	for id in GroupBuffs.options(party_class_id()):
		if id in debug_party_buff_ids or (combat != null and combat.has_passive(id)):
			list.append(id)
	return list


## "physical_damage", "mana_regen" (multipliers) or "regen_per_second" from party buffs (solo: none).
func party_buff(key: String) -> float:
	return float(_party_mults.get(key, 0.0 if key == "regen_per_second" else 1.0))


func _refresh_party_buffs() -> void:
	var gt := GroupRolesTuning.load_default()
	var buffs := GroupBuffs.active(GroupBuffs.party_choices(get_tree()), gt)
	if buffs == party_buffs:
		return
	party_buffs = buffs
	_party_mults = GroupBuffs.multipliers(buffs)
	_apply_gear()


## Puts the camera where the framing wants it: normal view or cinematic action camera (AC1 to AC5).
func _place_camera(delta: float) -> void:
	if Settings.first_person != first_person and camera.current:
		_set_perspective(Settings.first_person)
	if first_person:
		pivot.global_position = global_position + Vector3.UP * EYE_HEIGHT
		pivot.rotation = Vector3(camera_pitch, camera_yaw + look_offset, 0.0)
		camera.fov = _zoomed(Settings.eye_fov)
		model.visible = not camera.current
		if eye_weapon == null or eye_weapon.actor != model:
			if eye_weapon:
				eye_weapon.queue_free()
			var held := EyeWeapon.new()
			camera.add_child(held)
			held.setup(model)
			eye_weapon = held
		eye_weapon.visible = camera.current and not is_dead
		gait.update(self,delta)
		return
	framing.update(delta, cinematic())
	if framing.settling_pitch:
		camera_pitch = framing.pitch_toward_rest(camera_pitch, delta)
	camera.fov = _zoomed(framing.fov(Settings.data.fov))
	camera.rotation.x = framing.tilt()
	pivot.global_position = framing.follow(pivot.global_position, global_position + Vector3(0, framing.pivot_height(), 0), delta, not is_on_floor())
	pivot.rotation = Vector3(camera_pitch, camera_yaw + look_offset, 0.0)
	spring.spring_length = lerpf(spring.spring_length, framing.cine_zoom if cinematic() else zoom, 10.0 * delta)
	camera.position.x = _clear_shoulder(framing.shoulder())


func _zoomed(fov: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / combat.zoom_now()))


## The spring arm keeps the camera out of walls behind you. This does the same for the wall beside you (AC5).
func _clear_shoulder(want: float) -> float:
	if framing.blend <= 0.0:
		return want
	var from := spring.global_transform * Vector3(0, 0, spring.get_hit_length())
	var side := spring.global_basis.x
	var query := PhysicsRayQueryParameters3D.create(from, from + side * (want + spring.margin), EnemyBase.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return want if hit.is_empty() else maxf(from.distance_to(hit.position) - spring.margin, 0.0)


## Right-stick camera (settings spec S9, S10). The stick deadzone is set on the look actions.
func _controller_look(delta: float) -> void:
	var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if look == Vector2.ZERO:
		return
	_face_camera()
	if absf(look.y) > 0.1:
		framing.settling_pitch = false
	var rate := Settings.pad_turn_per_second() * delta
	var y_sign := -1.0 if Settings.data.invert_pad_y else 1.0
	camera_yaw -= look.x * rate
	_pitch_by(-look.y * rate * y_sign)


func _pitch_by(amount: float) -> void:
	camera_pitch = clampf(camera_pitch + amount, -EYE_PITCH if first_person else -1.3, EYE_PITCH if first_person else 0.6)


func _set_perspective(eyes: bool) -> void:
	gait.reset(self)
	first_person = eyes
	_face_camera()
	framing.settling_pitch = false
	camera.reparent(pivot if eyes else spring, false)
	camera.make_current()
	camera.transform = Transform3D.IDENTITY
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	if eyes:
		_orbit_near = camera.near
		camera.near = 0.012 # Keep the near edge of the raised gauntlet intact.
	else:
		camera.near = _orbit_near
		camera_pitch = clampf(camera_pitch, -1.3, 0.6)
		camera.position.z = spring.get_hit_length()
		model.show()
		if eye_weapon:
			eye_weapon.hide()
		pivot.global_position = global_position + Vector3.UP * framing.pivot_height()


func gear_power() -> float:
	return Game.gear_power(tuning)


func _apply_gear() -> void:
	var frac := health / max_health if max_health > 0.0 else 1.0
	gear = Game.gear_stats(class_id)
	max_health = tuning.max_health * (0.5 + 0.5 * gear_power()) * (1.0 + gear.health_bonus()) * (combat.max_health_multiplier() if combat != null else 1.0)
	health = max_health * frac


# ---------------------------------------------------------------- resting

## Sit down to eat and drink (placeholder until cooking exists). Out of combat only;
## moving, casting or taking damage stands you back up.
func start_rest() -> void:
	if is_dead or auras.has(&"resting"):
		return
	if in_combat():
		Game.announce("You can't rest while in combat.", Color(1.0, 0.5, 0.4))
		return
	if is_moving or (combat != null and combat.casting != null):
		Game.announce("Stand still to rest.", Color(1.0, 0.5, 0.4))
		return
	auras.apply(&"resting", INF)
	Game.log_text("You sit down to eat and drink.")


func stop_rest() -> void:
	if auras.has(&"resting"):
		auras.remove(&"resting")


func _tick_rest(delta: float) -> void:
	if not auras.has(&"resting"):
		rotation.x = 0.0
		return
	if is_moving or in_combat() or (combat != null and combat.casting != null):
		stop_rest()
		return
	health = minf(max_health, health + max_health * tuning.rest_heal_per_second * delta)
	if combat != null:
		combat.rest_tick(delta)
	if health >= max_health and (combat == null or combat.resource_rested()):
		stop_rest()
		Game.log_text("You are fully rested.")


# ---------------------------------------------------------------- health

func in_combat() -> bool:
	if Game.time - last_damage_time < tuning.out_of_combat_seconds:
		return true
	if combat != null and combat.recently_attacked():
		return true
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := e as EnemyBase
		if enemy != null and not enemy.is_dead and enemy.in_combat:
			return true
	return false


func is_soaked() -> bool:
	return auras.has(&"soaked")


func apply_soaked(seconds: float) -> void:
	auras.apply(&"soaked", seconds)
	if auras.douse(tuning.fire_auras) > 0:
		Game.log_text("The water douses your flames.")


## Lone Path (classes spec C10) depends on the class, so the combat node answers.
func lone_path_damage_reduction() -> float:
	return combat.lone_path_damage_reduction() if combat != null else 0.0


func lone_path_heal_bonus() -> float:
	return combat.lone_path_heal_bonus() if combat != null else 0.0


## All damage to the player goes through here.
func take_damage(amount: float, school: StringName, source_name: String, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	if Game.debug_god_mode:
		amount = 0.0
	if school == &"lightning" and is_soaked():
		amount *= 1.0 + tuning.soaked_lightning_bonus
	amount *= 1.0 - lone_path_damage_reduction()
	amount *= 1.0 - gear.damage_reduction()
	if auras.has(&"sunder"):
		amount *= ThreatMath.sunder_damage_multiplier(auras.value(&"sunder"), tuning.sunder_per_stack)
	if combat != null:
		amount *= combat.damage_taken_multiplier()
		amount = combat.absorb_school_damage(amount, school)
	# Shields soak damage before health does (Tide Barrier, Bone shield, Rowan Ward).
	for shield_id in ABSORB_AURAS:
		if amount <= 0.0 or not auras.has(shield_id):
			continue
		var shield := auras.value(shield_id)
		var absorbed := minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if shield <= 0.0:
			auras.remove(shield_id)
		else:
			auras.set_value(shield_id, shield)
	if show_text or amount > 0.0:
		last_damage_time = Game.time
	health -= amount
	if amount > 0.0:
		stop_rest()
	if show_text and amount >= 1.0:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.4, 0), "-" + str(int(amount)), Color(1.0, 0.35, 0.3))
		Game.log_text("%s hits you for %d." % [source_name, int(amount)])
	damaged.emit(amount)
	if combat != null and amount > 0.0:
		combat.on_damage_taken(amount)
	if health <= 0.0:
		# A cheat death (Unquiet Rest, Rebirth) keeps you up instead (classes spec C11).
		if combat != null and combat.prevent_death():
			health = 1.0
		elif vows != null and vows.prevent_death():
			pass
		else:
			health = 0.0
			die(source_name)
	return amount


## Shield auras, used up in this order. Their value is the shield left.
const ABSORB_AURAS: Array[StringName] = [&"tide_barrier", &"bone_shield", &"rowan_ward", &"rune_shield"]


func shield_total() -> float:
	var total := 0.0
	for id in ABSORB_AURAS:
		if auras.has(id):
			total += auras.value(id)
	return total


## Class multiplier on healing received (Unquiet Rest doubles it).
func receive_heal_multiplier() -> float:
	var m := combat.healing_taken_multiplier() if combat != null else 1.0
	if auras.has(&"rot"):
		m *= ThreatMath.rot_heal_multiplier(auras.value(&"rot"), tuning.rot_per_stack)
	return m


## Heals the player. Returns how much health was actually restored (overhealing doesn't count).
func receive_heal(amount: float, show_text: bool = true) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	amount *= receive_heal_multiplier()
	var before := health
	health = minf(max_health, health + amount)
	if show_text and amount >= 1.0:
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.4, 0), "+" + str(int(amount)), Color(0.4, 1.0, 0.4))
	return health - before


## Picks up, swaps or (with &"") lets go of a carried rune.
func carry(what: StringName) -> void:
	carrying = what


## A free rune on the Slate, from a Hungry Glyph. `pick` chooses which of your class's runes.
func gain_rune(pick: int) -> void:
	if is_dead or combat == null:
		return
	var rune: StringName = combat.rune_types[pick % combat.rune_types.size()]
	combat.slate.carve(rune)
	Game.log_text("You take a Hungry Glyph: a free %s vow." % combat.rune_display_name(rune))


## A line on this player's screen only.
func tell(text: String, color: Color) -> void:
	Game.announce(text.format({"interact": Settings.key_for(&"interact")}), color)


## Back on your feet where you fell (Soul Urn, Return from the Mound).
func revive(fraction: float) -> void:
	if not is_dead:
		return
	_stand_up(fraction)
	Game.announce("You are back on your feet!", Color(0.6, 1.0, 0.7))


func die(source_name: String) -> void:
	if is_dead:
		return
	_cancel_primary()
	is_dead = true
	Game.announce("You were slain by %s." % source_name, Color(1.0, 0.3, 0.3))
	if combat:
		combat.on_player_died()
	carrying = &""
	auras.clear()
	_death_throes.clear()
	died.emit()


func respawn() -> void:
	global_position = respawn_point
	_stand_up(1.0)


func _stand_up(health_share: float) -> void:
	mire_grip.reset()
	is_dead = false
	health = max_health * health_share
	auras.clear()
	water_seconds = 0.0
	external_velocity = Vector3.ZERO
	_haul_height = INF
	_dash_remaining = 0.0
	_pull_remaining = 0.0
	_drift_remaining = 0.0
	_air_lock = Vector3.ZERO
	velocity = Vector3.ZERO
	respawned.emit()


# ---------------------------------------------------------------- crowd control

func pull_toward(point: Vector3, seconds: float) -> void:
	_pull_point = point
	_pull_remaining = seconds
	if combat:
		combat.interrupt_own_cast("pulled")


## Dragged through the air to a point, over any gap on the way (Dahan's hook). It arrives when it arrives.
func haul(point: Vector3) -> void:
	var way := Vector2(point.x - global_position.x, point.z - global_position.z).length()
	pull_toward(point, way / PULL_SPEED + 0.1)
	_haul_height = point.y + 0.5


## Rushing water carries you this far (Dahan's Swell). A dash of your own still gets you out of it.
func sweep(dir: Vector3, distance: float, seconds: float) -> void:
	if is_dead or (combat != null and combat.ignores_knockback()):
		return
	cancel_pull()
	if combat:
		combat.interrupt_own_cast("swept away")
	dash(dir, distance, seconds)


## Health that no shield or defensive can save: the cold sea, a toll. A life-saving proc still works.
func lose_health(amount: float, source_name: String) -> void:
	if is_dead or amount <= 0.0 or Game.debug_god_mode:
		return
	last_damage_time = Game.time
	health -= amount
	stop_rest()
	Fx.floating_text(get_parent(), center() + Vector3(0, 1.4, 0), "-" + str(int(amount)), Color(1.0, 0.35, 0.3))
	Game.log_text("%s costs you %d health." % [source_name, int(amount)])
	damaged.emit(amount)
	if health <= 0.0:
		if combat != null and combat.prevent_death():
			health = 1.0
		else:
			health = 0.0
			die(source_name)


## Dash `distance` metres along `dir` over `seconds`, then stop. Pulls and knockbacks are separate.
func dash(dir: Vector3, distance: float, seconds: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01 or distance <= 0.0:
		return
	seconds = maxf(seconds, 0.05)
	_dash_velocity = AbilityData.dash_velocity(flat, distance, seconds)
	_dash_remaining = seconds


## Stop any pull in progress (used when a boss is skipped).
func cancel_pull() -> void:
	_haul_height = INF
	_pull_remaining = 0.0
	_drift_remaining = 0.0


## Slowly drag the player toward a point, stopping `stop_distance` away from it.
## Does not interrupt casts and does not count as moving (Devour, models spec V8).
func drift_toward(point: Vector3, speed: float, stop_distance: float, seconds: float) -> void:
	_drift_point = point
	_drift_speed = speed
	_drift_stop = stop_distance
	_drift_remaining = seconds


func stop_drift() -> void:
	_drift_remaining = 0.0


func knockback(from: Vector3, strength: float) -> void:
	if combat != null and combat.ignores_knockback():
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.4, 0), "Rooted by Rowan", Color(0.7, 1.0, 0.6))
		return
	var dir := global_position - from
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -facing()
	external_velocity = dir.normalized() * strength + Vector3(0, 5.0, 0)
	if combat:
		combat.interrupt_own_cast("knocked back")


func stun(seconds: float, label: String = "Stunned") -> void:
	auras.apply(&"stunned", seconds)
	Game.announce(label + "!", Color(1.0, 0.5, 0.3))
	if combat:
		combat.interrupt_own_cast("stunned")


func root(seconds: float) -> void:
	auras.apply(&"rooted", seconds)


# ---------------------------------------------------------------- pull pressure (dungeon spec D27 to D33)

## Death Throes stacks: x = damage per second, y = seconds left.
var _death_throes: Array[Vector2] = []


## D27: one more stack of a trash threat (&"bleed", &"rot" or &"sunder"); all stacks refresh.
func add_threat_stack(threat: StringName) -> void:
	if is_dead:
		return
	var cap := 0
	var seconds := 0.0
	match threat:
		&"bleed":
			cap = tuning.bleed_max_stacks
			seconds = tuning.bleed_seconds
		&"rot":
			cap = tuning.rot_max_stacks
			seconds = tuning.rot_seconds
		&"sunder":
			cap = tuning.sunder_max_stacks
			seconds = tuning.sunder_seconds
		_:
			return
	auras.apply(threat, seconds, ThreatMath.add_stack(auras.value(threat), cap))


## D31: crowd control from trash. Does nothing while CC immune; afterwards you are immune for a while.
## kind: &"stun", &"root" or &"silence". Returns true if it landed.
func trash_cc(kind: StringName, seconds: float, label: String) -> bool:
	if is_dead:
		return false
	if auras.has(&"cc_immune"):
		Fx.floating_text(get_parent(), center() + Vector3(0, 1.4, 0), "Immune", Color(0.9, 0.9, 0.6))
		return false
	match kind:
		&"stun":
			stun(seconds, label)
		&"root":
			root(seconds)
		&"silence":
			auras.apply(&"silenced", seconds)
			Game.announce(label + "!", Color(1.0, 0.5, 0.3))
			if combat:
				combat.interrupt_own_cast("silenced")
	auras.apply(&"cc_immune", seconds + tuning.cc_immunity_seconds)
	return true


## D33: a Death Throes stack (Hard mode).
func add_death_throes(damage_per_second: float, seconds: float) -> void:
	if not is_dead:
		_death_throes.append(Vector2(damage_per_second, seconds))


## Hrafnkel's Bindrune Seal ran out: rooted and silenced for 4s.
func bound() -> void:
	auras.apply(&"rooted", 4.0)
	auras.apply(&"silenced", 4.0)
	Game.announce("Bound! Rooted and silenced.", Color(1.0, 0.5, 0.3))
	if combat:
		combat.interrupt_own_cast("bound")
