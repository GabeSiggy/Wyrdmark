class_name ZoneDirector
extends Node
## Runs an open zone (zone spec Z5 to Z18): the weather loop, squall Soaking, cairn shelter and
## stone bonus, and starting every dynamic event at its site, with chains and rewards.

signal weather_changed(squall: bool)
signal event_finished(logic: ZoneEventLogic)

var zone: ZoneData
var weather := ZoneWeather.new()
## id -> ZoneEventData
var events: Dictionary = {}
## site name -> EventSite
var sites: Dictionary = {}
## id -> Game.time when a timer or squall event may start next.
var _ready_at: Dictionary = {}
## Follow-up id -> the event that began its chain (so the chain's start event gets the cooldown).
var _chain_root: Dictionary = {}
var _soak_timer: float = 0.0
var _rain: CPUParticles3D = null
var _sun: DirectionalLight3D = null
var _sun_energy: float = 1.0


func setup(p_zone: ZoneData, event_dir: String) -> void:
	zone = p_zone
	weather.setup(zone.clear_seconds, zone.squall_seconds)
	weather.squall_started.connect(_on_squall_started)
	weather.squall_ended.connect(_on_squall_ended)
	for f in DirAccess.get_files_at(event_dir):
		var path := event_dir.path_join(f.trim_suffix(".remap"))
		if not path.ends_with(".tres"):
			continue
		var d := load(path) as ZoneEventData
		if d != null:
			events[d.id] = d
	for id: StringName in events:
		var d: ZoneEventData = events[id]
		if d.starts_on != &"chain":
			_ready_at[id] = Game.time + maxf(zone.first_event_delay, d.start_delay)


func add_site(site: EventSite) -> void:
	sites[site.site_name] = site
	site.zone = zone
	site.ring_radius = zone.shelter_radius
	site.event_ended.connect(_on_event_ended)


func _ready() -> void:
	add_to_group(&"zone_director")
	get_tree().node_added.connect(_on_node_added)


## The members of the party: in co-op the "party" group (you and copies of your friends),
## offline just you.
static func party_members(tree: SceneTree) -> Array[Player]:
	var out: Array[Player] = []
	var group := &"party" if tree.has_group(&"party") else &"player"
	for n in tree.get_nodes_in_group(group):
		if n is Player:
			out.append(n as Player)
	return out


## A party member's id for event scores: their network peer id (1 offline).
static func member_id(p: Player) -> int:
	var v: Variant = p.get(&"peer_id")
	return int(v) if v != null else 1


## World logic runs only where the co-op Net autoload says so (always true offline).
static func is_authority(from: Node) -> bool:
	var net := from.get_node_or_null(^"/root/Net")
	if net != null and net.has_method(&"is_authority"):
		return bool(net.call(&"is_authority"))
	return true


func shelter_points(cairns_only: bool = false) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group(&"zone_shelters"):
		var s := n as ZoneShelter
		if s != null and (s.is_cairn or not cairns_only):
			out.append(s.global_position)
	return out


func is_sheltered(p: Vector3) -> bool:
	return ZoneRules.is_sheltered(p, shelter_points(), zone.shelter_radius)


func _process(delta: float) -> void:
	if zone == null:
		return
	weather.tick(delta)
	_follow_rain()
	if weather.is_squall():
		_soak_timer -= delta
		if _soak_timer <= 0.0:
			_soak_timer = zone.squall_tick_seconds
			_squall_soak()
	if not is_authority(self):
		return
	for id: StringName in _ready_at:
		var d: ZoneEventData = events[id]
		if d.starts_on == &"timer" and Game.time >= float(_ready_at[id]):
			start_event(id)



## Z6, Z7: everyone in the open gets Soaked (which also douses fire stacks, D25).
func _squall_soak() -> void:
	var shelters := shelter_points()
	# Each player's own game Soaks its own character; the enemies are the host's.
	for p in party_members(get_tree()):
		if p is RemotePlayer:
			continue
		if not p.is_dead and not ZoneRules.is_sheltered(p.global_position, shelters, zone.shelter_radius):
			p.apply_soaked(zone.squall_soak_seconds)
	if not is_authority(self):
		return
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and e.is_inside_tree() and not ZoneRules.is_sheltered(e.global_position, shelters, zone.shelter_radius):
			e.apply_soaked(zone.squall_soak_seconds)


## Starts an event if its site is free. Returns true when it started.
func start_event(id: StringName) -> bool:
	var d: ZoneEventData = events.get(id)
	if d == null:
		return false
	var site: EventSite = sites.get(d.site)
	if site == null or site.is_busy():
		return false
	_ready_at.erase(id)
	site.start(d)
	return true


func _on_squall_started() -> void:
	Game.announce("A squall sweeps over the moor! Anyone in the open is Soaked. Cairns keep you dry.", Color(0.6, 0.8, 1.0))
	weather_changed.emit(true)
	_set_squall_look(true)
	_soak_timer = 0.0
	if not is_authority(self):
		return
	for id: StringName in _ready_at.keys():
		var d: ZoneEventData = events[id]
		if d.starts_on == &"squall" and Game.time >= float(_ready_at[id]):
			start_event(id)


func _on_squall_ended() -> void:
	Game.log_text("The squall passes.")
	weather_changed.emit(false)
	_set_squall_look(false)


## Z10, Z16, Z18: rewards, follow-up, cooldown.
func _on_event_ended(site: EventSite, logic: ZoneEventLogic) -> void:
	Net.send_zone_event_ended(site.site_name, logic.to_dict())
	_show_event_end(logic)
	_start_next(logic)


## What every player sees and gets when an event ends, on their own machine.
func _show_event_end(logic: ZoneEventLogic) -> void:
	var d := logic.data
	var ok := logic.succeeded()
	Game.announce("%s: %s" % [d.title, "Success!" if ok else "Failed."], Color(0.5, 1.0, 0.5) if ok else Color(1.0, 0.5, 0.4))
	_give_rewards(logic)
	if ok and d.stride_on_success:
		var me := get_tree().get_first_node_in_group(&"player") as Player
		if me != null and logic.scores.has(member_id(me)):
			me.auras.apply(&"waystone_stride", zone.stride_seconds, zone.stride_speed_bonus)
			Game.announce("Waystone Stride: you move %d%% faster out of combat in Cairnmoor." % int(zone.stride_speed_bonus * 100), Color(0.5, 0.9, 1.0))
	event_finished.emit(logic)


## Z10, Z18: start the follow-up, or put the chain on cooldown.
func _start_next(logic: ZoneEventLogic) -> void:
	var d := logic.data
	var root: StringName = _chain_root.get(d.id, d.id)
	_chain_root.erase(d.id)
	var next := logic.next_event()
	if next != &"" and events.has(next):
		_chain_root[next] = root
		# Start the follow-up on the next frame so the old site is fully cleaned up.
		(func() -> void: start_event(next)).call_deferred()
		return
	var root_data: ZoneEventData = events.get(root)
	if root_data != null and root_data.starts_on != &"chain":
		_ready_at[root] = Game.time + root_data.cooldown


# ---------------------------------------------------------------- co-op: the host's zone on a friend's screen

func net_state() -> Dictionary:
	var running := {}
	for site_name: StringName in sites:
		var site: EventSite = sites[site_name]
		if site.is_busy():
			running[site_name] = site.net_state()
	return {"squall": weather.is_squall(), "time_left": weather.time_left, "sites": running}


func apply_net_state(state: Dictionary) -> void:
	if is_authority(self):
		return
	weather.sync(bool(state.get("squall", false)), float(state.get("time_left", weather.time_left)))
	var running: Dictionary = state.get("sites", {})
	for site_name: StringName in running:
		_apply_site(site_name, running[site_name])


func apply_event_ended(site_name: StringName, event: Dictionary) -> void:
	var site := _apply_site(site_name, event)
	if site != null:
		site.finish_copy()
		_show_event_end(site.logic)


func _apply_site(site_name: StringName, event: Dictionary) -> EventSite:
	var site: EventSite = sites.get(site_name)
	var d: ZoneEventData = events.get(StringName(event.get("id", "")))
	if site == null or d == null:
		return null
	site.apply_net_state(d, event)
	return site


func _give_rewards(logic: ZoneEventLogic) -> void:
	# Each player hands out their own rewards, so offline this is just you.
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me == null:
		return
	var tier := logic.tier_of(member_id(me), zone.gold_fraction, zone.silver_fraction)
	var items := ZoneRules.rewards_for(tier, zone.tier_rune_dust, zone.tier_sigil_shards)
	var parts: Array[String] = []
	for it in items:
		if Game.bag.add(it):
			parts.append("%d %s" % [int(it["count"]), it["name"]])
	if tier > ZoneRules.TIER_NONE:
		var got := ", ".join(parts) if parts.size() > 0 else "nothing"
		Game.announce("%s contribution: %s" % [ZoneRules.TIER_NAMES[tier], got], Color(1.0, 0.85, 0.3))
		Game.save_progress()




## Z8: a ground effect placed inside a cairn ring lasts longer. GroundZones set their position
## right after entering the tree, so the check waits one frame.
func _on_node_added(n: Node) -> void:
	if n is GroundZone:
		_stretch_ground_zone.call_deferred(n)


func _stretch_ground_zone(z: GroundZone) -> void:
	if not is_instance_valid(z) or z.has_meta(&"cairn_stretched"):
		return
	if not ZoneRules.is_sheltered(z.global_position, shelter_points(true), zone.shelter_radius):
		return
	z.set_meta(&"cairn_stretched", true)
	var extra := z.duration * zone.cairn_ground_bonus
	z.duration += extra
	z.time_left += extra
	Game.log_text("The cairn's old stone holds it longer.")


# ---------------------------------------------------------------- squall look

func _set_squall_look(on: bool) -> void:
	if _sun == null:
		for n in get_parent().get_children():
			if n is DirectionalLight3D:
				_sun = n
				_sun_energy = _sun.light_energy
				break
	if _sun != null:
		create_tween().tween_property(_sun, "light_energy", _sun_energy * (0.35 if on else 1.0), 2.0)
	if _rain == null:
		_rain = CPUParticles3D.new()
		_rain.amount = 400
		_rain.lifetime = 1.0
		_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rain.emission_box_extents = Vector3(18, 0.5, 18)
		_rain.direction = Vector3(0.15, -1, 0)
		_rain.spread = 3.0
		_rain.initial_velocity_min = 18.0
		_rain.initial_velocity_max = 22.0
		_rain.gravity = Vector3.ZERO
		var drop := BoxMesh.new()
		drop.size = Vector3(0.03, 0.5, 0.03)
		_rain.mesh = drop
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.7, 0.8, 1.0, 0.5)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rain.material_override = mat
		get_parent().add_child(_rain)
	_rain.emitting = on


func _follow_rain() -> void:
	if _rain == null:
		return
	var me := get_tree().get_first_node_in_group(&"player") as Node3D
	if me != null:
		_rain.global_position = me.global_position + Vector3(0, 14, 0)
