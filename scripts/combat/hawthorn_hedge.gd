class_name HawthornHedge
extends Node3D
## The Ogham Seer's Hawthorn Hedge: a straight wall of thorns. Enemies touching it take damage
## and are pushed back to the side they came from (trash only; bosses walk through but still
## take the damage). Numbers come from loadout tuning; the Seer sets them before adding it.

var combat: OghamSeerCombat
var ability: AbilityData
var length: float = 10.0
var width: float = 1.2
var damage_per_second: float = 150.0
var push: float = 5.0
var time_left: float = 6.0
var _tick: float = 0.25
var _mesh: MeshInstance3D


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(length, 1.4, width)
	_mesh = MeshInstance3D.new()
	var mi := _mesh
	mi.mesh = box
	mi.position.y = 0.7
	mi.material_override = Greybox.material(Color(0.3, 0.5, 0.2), 0.6)
	add_child(mi)


## Grows longer by this many metres (the sapling Seer's stomps).
func stretch(metres: float) -> void:
	length += metres
	(_mesh.mesh as BoxMesh).size.x = length


## The wall's two ends on the ground.
func ends() -> Array[Vector3]:
	var half := global_basis.x * length * 0.5
	return [global_position - half, global_position + half]


## True when a point is touching the wall.
func touches(p: Vector3) -> bool:
	var e := ends()
	var c := Geometry3D.get_closest_point_to_segment(Vector3(p.x, e[0].y, p.z), e[0], e[1])
	return Vector2(c.x - p.x, c.z - p.z).length() <= width * 0.5 + 0.5


func _process(delta: float) -> void:
	time_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick += 0.25
		if combat != null and is_instance_valid(combat):
			for e in combat.player.targeting.alive_enemies():
				if not touches(e.global_position):
					continue
				combat.deal_damage(e, damage_per_second * 0.25, &"nature", ability, "Hawthorn Hedge")
				if not e.is_boss:
					# Push straight out from the wall, on the side the enemy is on.
					var side := global_basis.z * signf((e.global_position - global_position).dot(global_basis.z))
					if side.length() < 0.1:
						side = global_basis.z
					e.knockback(e.global_position - side, push)
	if time_left <= 0.0:
		queue_free()
