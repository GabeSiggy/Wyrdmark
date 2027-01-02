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

class Damage:
	var unit: EnemyBase
	var world: Vector3
	var text: String
	var tint: Color
	var pixels: int
	var age := 0.0

var numbers: Array[Damage] = []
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
	for i in range(numbers.size()-1, -1, -1):
		numbers[i].age += delta
		if numbers[i].age >= 1.2:
			numbers.remove_at(i)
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
	var plates := {}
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
		plates[unit] = box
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
	for hit in numbers:
		if is_instance_valid(hit.unit) and plates.has(hit.unit):
			hit.world = hit.unit.center()
		if cam.is_position_behind(hit.world):
			continue
		var pt := cam.unproject_position(hit.world)
		if is_instance_valid(hit.unit) and plates.has(hit.unit):
			pt = plates[hit.unit].get_center()
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(hit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, hit.pixels).x
		var at := damage_position(pt, width, hit.age, occupied)
		var alpha := 1.0 - smoothstep(0.3, 1.2, hit.age)
		draw_string_outline(font, at, hit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, hit.pixels, 5, Color(INK,alpha))
		draw_string(font, at, hit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, hit.pixels, Color(hit.tint,alpha))


func show_damage(unit: EnemyBase, text: String, tint: Color, big: bool) -> void:
	var hit := Damage.new()
	hit.unit = unit
	hit.world = unit.center()
	hit.text = text
	hit.tint = tint
	hit.pixels = 32 if big else 24
	numbers.append(hit)


func damage_position(pt: Vector2, width: float, age: float, occupied: Array[Rect2]) -> Vector2:
	# Float beside the plate. At the right edge use the opposite side.
	var gap := WIDTH*0.5 + 18
	var x := pt.x + gap
	if x+width > size.x-8:
		x = pt.x-gap-width
	var at := Vector2(x, pt.y+14-age*66)
	# In a dense pack another plate can occupy the preferred lane.
	for attempt in occupied.size():
		var clear := true
		for box in occupied:
			if Rect2(at-Vector2(5,36), Vector2(width+10,46)).intersects(box.grow_individual(10,85,10,36)):
				at.y = box.end.y+76
				clear = false
		if clear:
			break
	return at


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
		_runes(outer)


func _thorns(r: Rect2) -> void:
	var factor := 2.0 if boss_only else 1.0
	for side in [0, 1]:
		var end := r.position.x if side==0 else r.end.x
		var dir := 1 if side==0 else -1
		for edge in [-1, 1]:
			var y := r.position.y if edge<0 else r.end.y
			for j in 5:
				var root := Vector2(end+dir*(j*12+1)*factor, y)
				var tip := root+Vector2(dir*(14-j), edge*(17-j*2))*factor
				var points := PackedVector2Array([root-Vector2(0,edge*3)*factor,tip,root+Vector2(dir*8,edge*3)*factor,root+Vector2(dir*15,edge)*factor,root+Vector2(dir*12,-edge*2)*factor])
				draw_polyline(points, Color("a1bc86"), 2.5*sqrt(factor), true)
				draw_colored_polygon(points, Color("090712"))


# Horizontal offset, bead radius, stretch and seconds per drop. The offset phases
# keep adjacent pools from draining together. Only the lower rim gets painted.
const BEADS := [
	Vector4(0.10, 3.5, 10, 2.8), Vector4(0.22, 5.0, 17, 2.2),
	Vector4(0.39, 3.2, 8, 3.1), Vector4(0.54, 5.5, 19, 2.6),
	Vector4(0.68, 3.7, 12, 2.4), Vector4(0.84, 4.6, 15, 3.3),
	Vector4(0.91, 2.6, 7, 2.0)
]


func _drips(r: Rect2) -> void:
	# Repeat the pattern across a long boss strip without stretching the drops.
	var spans := clampi(roundi(r.size.x / WIDTH), 1, 6)
	var width := r.size.x / spans
	for i in spans:
		var origin := Vector2(r.position.x + i * width, r.end.y)
		for j in BEADS.size():
			var bead: Vector4 = BEADS[j]
			var t := fposmod(clock / bead.w + j * 0.37 + i * 0.23, 1.0)
			var at := origin + Vector2.RIGHT * width * bead.x
			var swell := smoothstep(0.0, 0.6, t)
			var pull := smoothstep(0.32, 0.81, t)
			var pinch := smoothstep(0.65, 0.80, t)
			var radius := bead.y * (0.50 + 0.50 * swell)
			var depth := 2.0 + swell * 2.0 + pull * (bead.z - 4.0)
			var neck := radius * lerpf(0.9, 0.10, pinch)
			if t >= 0.8:
				# The meniscus snaps back while the separated bead accelerates.
				var fall := (t - 0.8) * 5.0
				var recoil := smoothstep(0.0, 0.48, fall)
				var tail := lerpf(bead.z - radius, 2.0, recoil)
				_stream(at, bead.y, tail, lerpf(radius * 0.10, radius * 0.45, recoil), radius * 0.5)
				_drop(at + Vector2.DOWN * tail, radius * 0.5, recoil)
				var center := at + Vector2.DOWN * (bead.z + (26.0 - bead.z) * fall * fall)
				_drop(center, radius, 1.0 - smoothstep(0.54, 1.0, fall))
			else:
				_stream(at, bead.y, depth, neck, radius)
				_drop(at + Vector2.DOWN * depth, radius, 1.0)


func _stream(at: Vector2, width: float, depth: float, neck: float, radius: float) -> void:
	# A broad pool feeds a taper that flares back out at the hanging bead.
	var outline := PackedVector2Array()
	var shades := PackedColorArray()
	for side in [-1.0, 1.0]:
		for k in 11:
			var u := float(k if side < 0 else 10-k) / 10.0
			var lip := width * 2.65 * pow(1.0-u, 4.0)
			var half_width := neck + lip + (radius-neck) * smoothstep(0.56, 1.0, u)
			outline.append(at + Vector2(side * half_width, u * depth))
			var color := Color("f33138") if side < 0 else Color("72041a")
			shades.append(Color("9a091b").lerp(color, smoothstep(0, 0.35, u)))
	draw_polyline(outline, Color("400814"), 1.6, true)
	draw_polygon(outline, shades)


func _drop(center: Vector2, radius: float, opacity: float) -> void:
	var red := Color("b40720")
	red.a = opacity
	draw_circle(center, radius, red, true, -1, true)
	draw_arc(center, radius, 0.0, PI, 12, Color(0.30,0.01,0.06,opacity), 1.4, true)
	draw_circle(center - Vector2(0.22,0.03) * radius, radius*0.73, Color(0.94,0.06,0.12,opacity), true, -1, true)
	draw_arc(center, radius*0.62, 2.8, 3.95, 6, Color(1.0,0.68,0.59,0.9*opacity), 1.25, true)



func _runes(r: Rect2) -> void:
	# One continuous band. Fade the end glyphs as they slide behind the trim.
	var inset := 120.0 if boss_only else 6.0
	var width := r.size.x - inset*2.0
	var step := 29.0 if boss_only else 21.0
	var origin := r.position + Vector2(inset, -14 if boss_only else -29)
	var phase := clock * 32.0
	for i in range(floori(phase/step), ceili((phase+width)/step)):
		var x := i*step-phase
		if x <= 0 or x >= width:
			continue
		var alpha := smoothstep(0.0, step*0.6, minf(x, width-x))
		var center := origin + Vector2(x, 0)
		var strokes := PackedVector2Array([Vector2(0,-7), Vector2(0,7)])
		match i%5:
			0: strokes.append_array([Vector2(-6,-4),Vector2(6,3),Vector2(6,-4),Vector2(-6,3)])
			1: strokes.append_array([Vector2(-6,-6),Vector2(0,0),Vector2(0,0),Vector2(6,-6)])
			2: strokes.append_array([Vector2(0,-7),Vector2(6,-2),Vector2(6,-2),Vector2(0,2)])
			3: strokes.append_array([Vector2(-6,4),Vector2(6,-4)])
			4: strokes.append_array([Vector2(-6,-1),Vector2(0,-7),Vector2(0,-7),Vector2(6,-1)])
		for k in strokes.size():
			strokes[k] += center
		draw_multiline(strokes, Color(INK,alpha), 4.8, true)
		draw_multiline(strokes, Color(VIOLET,alpha), 2.2, true)
