class_name NineRoom
extends BossRoom
## The choir: a round hall 40 metres across and 22 high, open between its outer pillars, with a gallery
## where the singers who don't fight stand veiled and silent (NB36).

const HIGH := 22.0
const GALLERY := 9.0


func build() -> void:
	size = Vector2(46, 46)
	entry = Vector3(0, 0, 18)
	exit = entry
	var k := kit()
	k.disc(Vector3.ZERO, 20.5, 7.5)
	k.ring(Vector3.ZERO, 20.4, 24.0, 0, 360, 0, 0, 7.5)
	for i in 6:
		var at := LayoutKit.on_ring(Vector3.ZERO, 14.0, 60.0 * i + 30.0, 0)
		slot("choir_pillar" if i % 2 == 0 else "choir_pillar_broken", at, 60.0 * i, func() -> void: Props.pillar(k.s, at, 15.0 if i % 2 == 0 else 7.0, 1.1, LayoutKit.STONE, Color(0, 0, 0, 0), i % 2 == 1))
		Scenery.block_round(self, 1.2, 8.0, at)
	for i in 16:
		var a := 360.0 * (i + 0.5) / 16.0
		var at := LayoutKit.on_ring(Vector3.ZERO, 23.4, a, 0)
		slot("choir_outer_pillar", at, -a, func() -> void: Props.pillar(k.s, at, HIGH, 0.8, LayoutKit.STONE))
		Scenery.block_round(self, 0.8, GALLERY, at)
		var next := LayoutKit.on_ring(Vector3.ZERO, 23.4, a + 22.5, 0)
		k.s.tube([at + Vector3(0, HIGH - 5, 0), at.lerp(next, 0.5) + Vector3(0, HIGH, 0), next + Vector3(0, HIGH - 5, 0)], 0.5, 0.5, LayoutKit.STONE, 6)
	k.ring(Vector3.ZERO, 21.0, 24.4, 0, 360, GALLERY, GALLERY, 0.6)
	k.ring(Vector3.ZERO, 22.4, 24.6, 0, 360, HIGH + 0.8, HIGH + 0.8, 1.4)
	for i in 4:
		k.lamp(LayoutKit.on_ring(Vector3.ZERO, 19.4, 90.0 * i + 45.0, 0), Color(0.8, 0.5, 1.0), 4.5, 20.0)
	k.commit()
	var b := TheNine.new()
	add_boss(b, load("res://data/dungeons/salt_court/bosses/nine.tres"), Vector3(0, 0.1, 0), 20.0)
	b.ring_seal = 20.6
	b.add_singers(self)
	_silent_ones(b.singers.size())
	add_child(FightOverlay.new())


## There are always nine in the hall.
func _silent_ones(fighting: int) -> void:
	for i in 9 - fighting:
		var m := SingerModel.new().build(Color(0.4, 0.43, 0.46), TheNine.VOICES[i % 3], true)
		add_child(m)
		m.set_process(false)
		m.position = LayoutKit.on_ring(Vector3.ZERO, 22.3, 200.0 + i * 70.0, GALLERY)
		m.look_at_from_position(m.position, Vector3(0, GALLERY, 0))
