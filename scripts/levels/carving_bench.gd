class_name CarvingBench
extends Interactable
## A rune-carver's workbench (build-discovery B12): press E to carve runes into gear.
## One stands by the Carver's Workshop in Runewick and one in the Training Yard.


func _ready() -> void:
	super._ready()
	use_radius = 3.0
	touch_radius = 0.0
	prompt = "Carve runes into your gear"
	var top := Scenery.block(self, Vector3(2.4, 1.1, 1.2), Vector3(0, 0.55, 0))
	top.name = "BenchTop"
	var s := Sculpt.new(88)
	Props.table(s, Vector3.ZERO, 0, Vector3(2.5, 1.1, 1.25))
	# A half-carved stone, tools, chips and a candle.
	s.box(Vector3(0.75, 0.24, 0.55), Vector3(0.35, 1.22, 0), Props.STONE, Vector3(0, 12, 0), Vector2(0.92, 0.9))
	s.layer = Sculpt.Layer.GLOW
	s.begin(Vector3(0.35, 1.345, 0.17), 12.0, 1.0, Vector2(-90, 0))
	RuneShapes.row(s, 2, 2, Vector3.ZERO, 0.34, 0.3, Props.RUNE_BLUE)
	s.end()
	s.layer = Sculpt.Layer.SOLID
	for i in 3:
		s.cyl(0.03, 0.03, 0.3, Vector3(-0.75 + i * 0.16, 1.13, 0.3), Props.PALE_WOOD, 4, Vector3(-90, i * 14.0, 0))
		s.box(Vector3(0.05, 0.03, 0.2), Vector3(-0.75 + i * 0.16, 1.13, -0.08), Props.IRON.lightened(0.2), Vector3(0, i * 14.0, 0))
	Props.candles(s, Vector3(-0.95, 1.1, -0.35), 3)
	Props.rubble(s, Vector3(0.9, 0, 0.9), 0.35, 5)
	s.commit(self)
	Greybox.label(self, "CARVING BENCH (%s)" % Settings.key_for(&"interact"), Vector3(0, 2.4, 0), 30)


func interact(_player: Player) -> void:
	get_tree().call_group(&"hud", &"open_carving_bench")
