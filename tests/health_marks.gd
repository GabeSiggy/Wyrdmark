extends "res://scripts/ui/ailment_bars.gd"
## Isolated UI sampler. Uses the gameplay renderer, not a combat encounter.
const LABELS := ["Drenched", "Thorns", "Bleeding", "Hexed"]
const TAGS := [&"soaked", &"thorned", &"rended", &"malice_7"]
var sample := EnemyBase.new()
var failed := false


func _ready() -> void:
	for i in 4:
		sample.auras.apply(TAGS[i], 1.0)
		failed = failed or flags(sample) != 1 << i
		sample.auras.tick(1.1)
		failed = failed or flags(sample) != 0
	sample.apply_dot(&"thorn_sling", null, null, 1, 1, 1, &"nature")
	failed = failed or flags(sample) != (THORNS | BLEED)
	sample.remove_dot(&"thorn_sling")
	sample.apply_dot(&"brambles", null, null, 1, 1, 1, &"nature")
	failed = failed or flags(sample) != THORNS
	sample.remove_dot(&"brambles")
	for id in TAGS:
		sample.auras.apply(id, 1.0)
	failed = failed or flags(sample) != 15
	sample.free()
	# Normal and critical hits must clear the moving rune row at both edges.
	for x in [112.0, size.x*0.5, size.x-112.0]:
		var plate := Rect2(Vector2(x-WIDTH*0.5, 240), Vector2(WIDTH, 15))
		var boxes: Array[Rect2] = [plate]
		if x == size.x*0.5:
			boxes.append(Rect2(plate.position+Vector2(245, 0), plate.size))
		for t in [0.0, 0.4, 0.8, 1.15]:
			var pos := damage_position(plate.get_center(), 96.0, t, boxes)
			var bounds := Rect2(pos-Vector2(5,36), Vector2(106,46))
			failed = failed or bounds.position.x < 0 or bounds.end.x > size.x
			for box in boxes:
				failed = failed or bounds.intersects(box.grow_individual(10, 85, 10, 36))


func _process(delta: float) -> void:
	super._process(delta)
	if clock >= 8:
		print("FAIL marks" if failed else "PASS marks")
		get_tree().quit(1 if failed else 0)


func caption(at: Vector2, text: String, px: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at - Vector2(330,0), text, HORIZONTAL_ALIGNMENT_CENTER, 660, px, color)


func _draw() -> void:
	var scale_factor := size.x / 1600.0
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE*scale_factor)
	draw_rect(Rect2(0,0,1600,900),Color("08131f"))
	caption(Vector2(800,73),"WYRDMARK    /    Health bar effects",35,GOLD)
	for i in 5:
		var mid := Vector2(432+736*(i%2),255+252*(i/2))
		if i == 4:
			mid.x = 800
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE*scale_factor)
		var box := Rect2(mid-Vector2(347,130), Vector2(694,224))
		draw_rect(box, Color("102335"))
		draw_rect(box, Color("294255"),false,2)
		caption(mid-Vector2(0,91), LABELS[i] if i<4 else "All four active",28,Color("e7f3ff"))
		draw_set_transform((mid-Vector2(198,0))*scale_factor, 0, Vector2.ONE*2*scale_factor)
		_paint(Vector2.ZERO,Vector2(198,15),0.73, (1<<i) if i<4 else 15)
