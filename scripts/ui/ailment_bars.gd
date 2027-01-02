extends Control
## One pass per viewport. Status is read from combat, never timed by the HUD.
const WATER := 1
const THORNS := 2
const BLEED := 4
const HEX := 8
const INK := Color("100e17")
const GOLD := Color("e2be81")
const VIOLET := Color("da9cff")
const WIDTH := 198.0
const Effects := preload("res://scripts/ui/overhead_effects.gd")

var boss: EnemyBase
var boss_only := false
var clock := 0.0
var drawn := 0
var marked := 0
var distance_limit := 40.0


static func flags(unit: EnemyBase) -> int:
	var a := unit.auras
	var bits := WATER if unit.is_soaked() else 0
	if unit.has_dot(&"brambles") or unit.has_dot(&"thorn_sling") or a.has(&"hawthorn_hex") or a.has(&"thorned"):
		bits |= THORNS
	if a.has(&"bleed") or a.has(&"rended") or unit.has_dot(&"marrow_rend") or unit.has_dot(&"thorn_sling"):
		bits |= BLEED
	for id in a.ids():
		if String(id).begins_with("malice_") or String(id).ends_with("_hex") or id in [&"hexed", &"curse_of_the_grave"]:
			bits |= HEX
			break
	return bits


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	distance_limit = Sfx.tuning().enemy_bar_range
	if not boss_only:
		add_to_group(&"heavy_bars")


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	drawn = 0
	marked = 0
	if boss_only:
		if is_instance_valid(boss) and not boss.is_dead:
			var bits := flags(boss)
			if bits:
				_paint(Vector2.ZERO, size, boss.health / maxf(1.0, boss.max_health), bits)
		return
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var occupied: Array[Rect2] = []
	for bar in get_tree().get_nodes_in_group(&"heavy_anchors"):
		var unit := bar.get_parent() as EnemyBase
		if not unit or not unit.shows_health() or not unit.is_visible_in_tree() or unit.get_viewport() != get_viewport():
			continue
		var at := unit.center()
		if cam.global_position.distance_to(at) > distance_limit or not cam.is_position_in_frustum(at):
			continue
		var query := PhysicsRayQueryParameters3D.create(cam.global_position, at, EnemyBase.LAYER_WORLD)
		if not cam.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var pt := cam.unproject_position(bar.global_position)
		pt.x = clampf(pt.x, WIDTH/2+12, size.x-WIDTH/2-12)
		pt.y = clampf(pt.y, minf(185, size.y*0.23), size.y-65)
		var box := Rect2(pt - Vector2(WIDTH/2, 0), Vector2(WIDTH, 15))
		for prior in occupied:
			if box.grow_individual(14, 93, 14, 93).intersects(prior):
				box.position.y = prior.position.y + 110
		if box.end.y > size.y-45:
			continue
		occupied.append(box)
		var bits := flags(unit)
		var rise := 48 if bits & HEX else 10
		_text(unit.display_name, box.position - Vector2(0, rise), 17, GOLD)
		var status := Effects.summary(unit.auras, true)
		var bad := Effects.summary(unit.auras, false, true)
		if not bad.is_empty():
			status = bad + ("  " + status if not status.is_empty() else "")
		if not status.is_empty():
			_text(status, box.position - Vector2(0, rise+20), 14, Color("fff0da"))
		_paint(box.position, box.size, unit.health / maxf(1.0, unit.max_health), bits)
		drawn += 1
		if bits & WATER:
			marked += 1


func _text(value: String, at: Vector2, pixels: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, pixels, 5, INK)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, pixels, tint)


func _paint(at: Vector2, extent: Vector2, fraction: float, bits: int) -> void:
	var wet := bits & WATER
	var trim := Color("86ecff") if wet else GOLD
	var outer := Rect2(at, extent)
	draw_rect(outer.grow(2), INK)
	draw_rect(outer, trim)
	draw_rect(outer.grow(-1.5), Color("281721"))
	var fill := outer.grow(-2)
	fill.size.x *= clampf(fraction, 0, 1)
	if fill.size.x > 0.0:
		draw_rect(fill, Color("087ad4") if wet else Color("bb292a"))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y*0.36)), Color("32c9ff") if wet else Color("ed5043"))
		draw_line(fill.position, Vector2(fill.end.x, fill.position.y), trim, 1.5)
	for side in [0, 1]:
		var p := at + Vector2(extent.x*side, extent.y*0.5)
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*8,p+Vector2.RIGHT*6,p+Vector2.DOWN*8,p+Vector2.LEFT*6]), trim)
		draw_circle(p, 3, INK)
	if bits & THORNS:
		_thorns(outer)
	if bits & BLEED:
		_drips(outer)
	if bits & HEX:
		_arch(outer)


func _thorns(r: Rect2) -> void:
	for side in [0, 1]:
		var end := r.position.x if side==0 else r.end.x
		var dir := 1 if side==0 else -1
		for edge in [-1, 1]:
			var y := r.position.y if edge<0 else r.end.y
			for j in 5:
				var root := Vector2(end+dir*(j*12+1), y)
				var tip := root+Vector2(dir*(14-j), edge*(17-j*2))
				var points := PackedVector2Array([root-Vector2(0,edge*3),tip,root+Vector2(dir*8,edge*3),root+Vector2(dir*15,edge),root+Vector2(dir*12,-edge*2)])
				draw_polyline(points, Color("a1bc86"), 2.5, true)
				draw_colored_polygon(points, Color("090712"))


func _drips(r: Rect2) -> void:
	for j in 5:
		var cycle := fmod(clock*0.85+j*0.39, 1.0)
		var start := Vector2(r.position.x+r.size.x*(0.17+0.164*j), r.end.y)
		var end := start+Vector2(0, 4+cycle*cycle*23)
		var blood := Color("fa253e")
		blood.a = 1-smoothstep(0.77,1,cycle)
		draw_line(start, end, blood, 3.5*(1-cycle))
		draw_circle(end, 3.3, blood)
		draw_circle(end-Vector2(1,1), 1, blood.lightened(0.5))


func _arch(r: Rect2) -> void:
	# Rotating Ogham strokes, clipped to the upper arc. Leave the boss name clear.
	var origin := Vector2(r.get_center().x, r.position.y)
	if boss_only:
		origin.x = r.position.x + r.size.x*0.23
	var path := PackedVector2Array()
	for j in 41:
		path.append(origin + Vector2(cos(PI*j/40.0)*64, -sin(PI*j/40.0)*30))
	draw_polyline(path, INK, 4, true)
	draw_polyline(path, VIOLET, 1.6, true)
	for i in 10:
		var theta := fmod(i*PI/10 + clock*0.85, PI)
		var p := origin + Vector2(cos(theta)*64, -sin(theta)*30)
		var normal := Vector2(cos(theta), -2*sin(theta)).normalized()
		var tangent := normal.orthogonal()
		for k in (i%3)+1:
			var q := p+tangent*(k-i%3*0.5)*3.5
			draw_line(q-normal*5, q+normal*7, INK, 4, true)
			draw_line(q-normal*5, q+normal*7, Color("f1caff"), 2, true)
