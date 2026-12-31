class_name SenanRoom
extends BossRoom
## The great sluice: 44 x 36 metres and 18 high, two halves with a grate between them (NB10).
## The door is in the middle of the +Z wall.

const HIGH := 18.0
const DOOR := 8.0


var trial := false
const Lockkeeper = preload("res://scripts/bosses/salt_court/lockkeeper.gd")

func _gallery(k:LayoutKit) -> void:
	var x := float(Lockkeeper.RULES.get_meta("rail_x"))
	var y := float(Lockkeeper.RULES.get_meta("deck_height"))
	var h := float(Lockkeeper.RULES.get_meta("rail_height"))
	entry = Vector3(x+2.5,y+.1,-9)
	k.deck(Vector3(x+3.5,y,-5.5),Vector2(7,19),0,y)
	k.stairs(Vector3(x+3.5,0,12),Vector3(x+3.5,y,4),7,y)
	# A continuous physical guard on the water side, with narrow bronze posts.
	Scenery.block(self,Vector3(.2,h,19),Vector3(x,y+h*.5,-5.5))
	for i in 11:
		var at:=Vector3(x,y,-15+1.9*i)
		k.s.cyl(.085,.068,h,at,SluiceHalf.IRON,10)
		k.s.cyl(.14,.12,.15,at+Vector3.UP*(h-.15),LayoutKit.LAMP,10)
	k.s.tube([Vector3(x,y+h,-15),Vector3(x,y+h,4)],.078,.078,SluiceHalf.RUST)
	# Reflected light from the water and a warm pool from the gallery lamps.
	for pos:Vector3 in [Vector3(4,8,-5),Vector3(-3,9,-12)]:
		var light:=OmniLight3D.new()
		add_child(light)
		light.position=pos
		light.omni_range=13
		light.light_energy=4
		light.light_color=Color("ffd6a1") if pos.x>0 else Color("8ccfff")
	for z in [-14.3,3.3]:
		k.lamp(Vector3(x+6.65,y+1,z),LayoutKit.LAMP,4,12)

func build() -> void:
	size = Vector2(44, 36)
	entry = Vector3(0, 0, 15)
	exit = entry
	var k := kit()
	for side: float in [-1.0, 1.0]:
		k.deck(Vector3(side * 12.0, 0, 0), Vector2(20, 36), 0, 1.0)
	k.deck(Vector3.ZERO, Vector2(4, 36), 0, 1.0, SluiceHalf.IRON)
	_walls(k)
	if trial:
		_gallery(k)
	var b: Senan = Lockkeeper.new() if trial else Senan.new()
	add_boss(b, load("res://data/dungeons/salt_court/bosses/senan.tres"), Vector3(0, 0.1, -9), 19.0)
	seal_door(Vector3(0, 0, 18), DOOR)
	b.grate = _grate()
	for side: float in [-1.0, 1.0]:
		var h := SluiceHalf.new()
		h.side = side
		add_child(h)
		h.build(k)
		b.halves.append(h)
	k.commit()
	if trial:
		preload("res://scripts/dungeon/salt_court/sluice_weathering.gd").new().build(self)
	b.fill_hall()
	if trial:
		for half: SluiceHalf in b.halves:
			var flow := preload("res://scripts/dungeon/salt_court/sluice_flow.gd").new()
			add_child(flow)
			flow.build(half)


func _walls(k: LayoutKit) -> void:
	for side: float in [-1.0, 1.0]:
		k.wall(Vector3(side * 22.4, 0, -18.4), Vector3(side * 22.4, 0, 18.4), HIGH, 0.8, 2 if trial and side < 0.0 else 1)
		k.wall(Vector3(side * DOOR * 0.5, 0, 18.4), Vector3(side * 22.4, 0, 18.4), HIGH)
		for z: float in [-17.0, -3.5, 10.0, 17.0]:
			slot("sluice_pillar", Vector3(side * 21.4, 0, z), side * 90.0, func() -> void: Props.pillar(k.s, Vector3(side * 21.4, 0, z), HIGH - 1.0, 0.7, LayoutKit.STONE))
		for z: float in [-14.0, 0.0, 13.5]:
			k.lamp(Vector3(side * 20.6, 3.4, z), LayoutKit.LAMP, 5.0, 24.0)
	k.wall(Vector3(-22.4, 0, -18.4), Vector3(22.4, 0, -18.4), HIGH)
	k.wall(Vector3(-DOOR * 0.5, 8.0, 18.4), Vector3(DOOR * 0.5, 8.0, 18.4), HIGH - 8.0)
	# The roof, and the two great pipes that fill the halves.
	k._solid([Vector3(-23, HIGH + 1, -19), Vector3(23, HIGH + 1, -19), Vector3(23, HIGH + 1, 19), Vector3(-23, HIGH + 1, 19)] as Array[Vector3], 1.0)
	k.s.quad(Vector3(-23, HIGH, -19), Vector3(23, HIGH, -19), Vector3(23, HIGH, 19), Vector3(-23, HIGH, 19), LayoutKit.STONE.darkened(0.45))
	for i in 5:
		var z := -14.0 + i * 7.0
		k.s.tube([Vector3(-21.5, 13.0, z), Vector3(-12, 16.6, z), Vector3(0, 17.6, z), Vector3(12, 16.6, z), Vector3(21.5, 13.0, z)], 0.6, 0.6, LayoutKit.STONE.darkened(0.1), 6)
	for side: float in [-1.0, 1.0]:
		slot("sluice_pipe", Vector3(side * 12, 9.0, -18.0), 180.0, func() -> void:
			k.s.cyl(2.6, 2.6, 1.6, Vector3(side * 12, 9.0, -17.8), SluiceHalf.RUST, 18, Vector3(90, 0, 0))
			k.s.cyl(2.1, 2.1, 0.1, Vector3(side * 12, 9.0, -16.15), Color(0.03, 0.04, 0.05), 18, Vector3(90, 0, 0)))


## The bars over the drain. They glow while he pulls the plug.
func _grate() -> StandardMaterial3D:
	var m := CharacterModel.mat(Color(0.16, 0.2, 0.22), 0.0, 0.5)
	m.emission_enabled = true
	m.emission = Color(0.25, 0.8, 1.0)
	m.emission_energy_multiplier = 0.0
	for i in 24:
		var bar := MeshInstance3D.new()
		bar.mesh = CharacterModel.box(Vector3(3.8, 0.06, 0.35))
		bar.material_override = m
		add_child(bar)
		bar.position = Vector3(0, 0.03, -17.25 + i * 1.5)
	return m
