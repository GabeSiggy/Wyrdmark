class_name GroundZone
extends Node3D
## A circle on the ground that does something every few seconds for a while:
## the Barrow Knight's Rot Field, the Ogham Seer's Ogham Stones and Grove Circle.
## The class that makes it passes `on_pulse`, which is called with this zone.

signal ended(zone: GroundZone)
## It lost who it followed and found someone new (Roaming Storm).
signal moved(zone: GroundZone)

var radius: float = 6.0
var duration: float = 10.0
var pulse_seconds: float = 1.0
var color: Color = Color(0.5, 1.0, 0.6)
## Runes read into it (Ogham Stone) or any other note the owner wants to keep.
var runes: Array[StringName] = []
var on_pulse: Callable
## The zone moves with this node when set: you (Walking Grove) or an enemy (Hanging Storm).
var follow: Node3D = null
## Asked for a new node when `follow` dies or is gone. Without it (or with null) the zone ends.
var on_lost: Callable
## What it looks like when it follows someone, see ZoneLook. Empty = only the circle.
var look: StringName = &""
## A standing stone in the middle (Ogham Stone) instead of only a flat circle.
var has_stone: bool = false

## True when this zone was made to follow something (a freed `follow` can't tell us).
var follows: bool = false
var time_left: float = 0.0
var _pulse_timer: float = 0.0
## Its outline on the ground (combat look spec CL1). Set by ClassCombat.place_zone().
var magic: StringName = &"weapon"
var ability_id: StringName = &""
var outlined: bool = true
var _mark: ZoneMark = null
var _told_friends: bool = false


func _ready() -> void:
	time_left = duration
	_pulse_timer = pulse_seconds
	if outlined:
		_mark = ZoneMark.make(AbilityZone.circle(radius, AbilityZone.Anchor.SELF), magic, color.lightened(0.15), ZoneMark.Mode.LIVE, ability_id)
		add_child(_mark)
	if look != &"":
		add_child(ZoneLook.build(look, radius, color))
	if has_stone:
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.6, 2.2, 0.45)
		stone.mesh = box
		stone.position.y = 1.1
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.5, 0.52, 0.5)
		stone.material_override = sm
		add_child(stone)
		# Ogham notches glowing up one edge, one colour per rune.
		for i in runes.size():
			var notch := MeshInstance3D.new()
			var nb := BoxMesh.new()
			nb.size = Vector3(0.35, 0.08, 0.5)
			notch.mesh = nb
			notch.position = Vector3(0.2, 0.7 + i * 0.45, 0)
			notch.material_override = Greybox.material(OghamSeerCombat.RUNE_COLORS.get(runes[i], color), 2.5)
			add_child(notch)


## Flat distance from the centre: true when a point stands inside.
func contains(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= radius


static func _is_gone(n: Variant) -> bool:
	return not is_instance_valid(n) or (n as Node).get(&"is_dead") == true


func _process(delta: float) -> void:
	if follows:
		if _is_gone(follow):
			follow = on_lost.call() if on_lost.is_valid() else null
			if follow == null:
				end()
				return
			moved.emit(self)
		global_position = follow.global_position
	time_left -= delta
	_pulse_timer -= delta
	if _mark != null and time_left < 1.0:
		# The last second fades, so you see it end.
		_mark.set_strength(ZoneMark.tuning().live_strength * maxf(time_left, 0.0))
	# Zones that follow someone reach friends through ZoneLook instead.
	if not _told_friends and not follows and outlined:
		_told_friends = true
		ZoneMark.tell_friends(self, _mark.zone, magic, _mark.color, ability_id, global_position, time_left)
	if _pulse_timer <= 0.0:
		_pulse_timer += pulse_seconds
		if on_pulse.is_valid():
			on_pulse.call(self)
	if time_left <= 0.0:
		end()


## Ends early (a newer Ogham Stone replaced it) or on time.
func end() -> void:
	if is_queued_for_deletion():
		return
	if _told_friends:
		ZoneMark.tell_friends(self, _mark.zone, magic, _mark.color, ability_id, global_position, 0.0)
	ended.emit(self)
	queue_free()
