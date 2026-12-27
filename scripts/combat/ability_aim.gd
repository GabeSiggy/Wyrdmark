class_name AbilityAim
extends Node
## Hold a key to see where an ability will land, let go to use it (combat look spec CL4, CL5).
## ClassCombat hands it the key presses. Tests and bots call try_use() and skip all of this.

var combat: ClassCombat
## The bar slot being aimed, or -1.
var slot: int = -1
var mark: ZoneMark = null
var _zone: AbilityZone = null


## True when this press starts aiming instead of casting.
func press(index: int) -> bool:
	# A controller trigger can report the same press many times.
	if index == slot:
		return true
	cancel()
	var a := combat.abilities[index]
	if not Settings.data.hold_to_aim or a == null or not AbilityZone.can_aim(a):
		return false
	var zone := combat.zone_of(a)
	# Nothing to look at: no zone, or it needs a target and there is none. Cast now, so the
	# player hears why it can't.
	if zone == null or (zone.anchor == AbilityZone.Anchor.TARGET and combat.player.targeting.resolve_enemy() == null):
		return false
	slot = index
	_zone = zone
	mark = ZoneMark.make(zone, combat.magic_of(a), combat.zone_color(a), ZoneMark.Mode.AIM, a.id)
	combat.player.get_parent().add_child(mark)
	_follow()
	return true


## The key came up: use the ability it was aiming.
func release(index: int) -> void:
	if index != slot:
		return
	cancel()
	combat.try_use(index)


func cancel() -> void:
	slot = -1
	_zone = null
	if mark != null and is_instance_valid(mark):
		mark.queue_free()
	mark = null


func _exit_tree() -> void:
	cancel()


func _process(_delta: float) -> void:
	if slot < 0:
		return
	# The bar changed, a window opened or you can't act: put it away.
	if slot >= combat.abilities.size() or combat.abilities[slot] == null or not combat.player.can_act() or GameWindow.open_count > 0 or Settings.is_menu_open():
		cancel()
		return
	_follow()


func _follow() -> void:
	var p := combat.player
	var a := combat.abilities[slot]
	var at := p.global_position
	match _zone.anchor:
		AbilityZone.Anchor.POINT:
			at = p.targeting.ground_point(a.max_range)
		AbilityZone.Anchor.TARGET:
			var t := p.targeting.resolve_enemy()
			if t == null:
				cancel()
				return
			at = t.global_position
			# Out of range reads as faint.
			mark.set_strength(ZoneMark.tuning().aim_strength * (1.0 if p.global_position.distance_to(at) <= combat.ability_range(a) + t.body_radius else 0.35))
	mark.global_position = at
	mark.face(p.facing())
	if _zone.shape == AbilityZone.Shape.LINE:
		mark.set_reach(combat.clear_length(at, p.facing(), _zone.reach))
