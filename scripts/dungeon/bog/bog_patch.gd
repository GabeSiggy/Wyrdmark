class_name BogPatch
extends Node3D
## Ground laid down during a fight: a Turf-Cutter's trench that fills with water, the peat Fiachra throws
## up, the pool that opens under a cursed player. It covers the floor that was there (BogController) and
## goes away after `seconds`. The host makes and removes it; friends get a copy (online co-op spec N27).

var kind: BogRules.Ground = BogRules.Ground.POOL
## A circle when `radius` is above 0. Otherwise a strip `length` long from here, the way the patch faces.
var radius: float = 0.0
var length: float = 0.0
var width: float = 0.0
## 0 = it stays until something removes it.
var seconds: float = 0.0
## The party member it opened under (their network id), for the Drowning curse. 0 = everyone's.
var for_peer: int = 0


static func circle(parent: Node, at: Vector3, p_kind: BogRules.Ground, p_radius: float, p_seconds: float, peer: int = 0) -> BogPatch:
	var b := BogPatch.new()
	b.kind = p_kind
	b.radius = p_radius
	b.seconds = p_seconds
	b.for_peer = peer
	b.position = Vector3(at.x, 0, at.z)
	parent.add_child(b)
	return b


static func strip(parent: Node, at: Vector3, yaw: float, p_kind: BogRules.Ground, p_length: float, p_width: float, p_seconds: float) -> BogPatch:
	var b := BogPatch.new()
	b.kind = p_kind
	b.length = p_length
	b.width = p_width
	b.seconds = p_seconds
	b.position = Vector3(at.x, 0, at.z)
	b.rotation.y = yaw
	parent.add_child(b)
	return b


static func from_info(info: Dictionary) -> BogPatch:
	var b := BogPatch.new()
	b.kind = info["kind"]
	b.radius = info["radius"]
	b.length = info["length"]
	b.width = info["width"]
	b.for_peer = info["peer"]
	b.rotation.y = info["yaw"]
	return b


func _ready() -> void:
	add_to_group(&"bog_patches")
	Net.things.register(self, &"bog_patch")
	if kind == BogRules.Ground.POOL:
		var w := WaterZone.new()
		w.size = Vector3(radius * 1.8, 0, radius * 1.8) if radius > 0.0 else Vector3(width, 0, length)
		w.level = 0.2
		w.deep_color = WispmireScenery.POOL_DEEP
		w.shallow_color = WispmireScenery.POOL_SHALLOW
		w.foam = 0.12
		w.ripple = 0.35
		add_child(w)
		w.position = Vector3.ZERO if radius > 0.0 else Vector3(0, 0, -length * 0.5)
	else:
		_draw_floor()


func _draw_floor() -> void:
	var mesh := MeshInstance3D.new()
	if radius > 0.0:
		mesh.mesh = CharacterModel.rod(radius, radius * 0.96, 0.05, 32)
	else:
		mesh.mesh = CharacterModel.box(Vector3(width, 0.05, length))
		mesh.position.z = -length * 0.5
	mesh.position.y = 0.06
	mesh.material_override = CharacterModel.mat(WispmireScenery.PEAT_WET if kind == BogRules.Ground.PEAT else WispmireScenery.STONE, 0.0, 1.0)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _process(delta: float) -> void:
	if seconds > 0.0 and Net.is_authority():
		seconds -= delta
		if seconds <= 0.0:
			queue_free()


func contains(p: Vector3) -> bool:
	if radius > 0.0:
		return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= radius
	var local := to_local(p)
	return local.z <= 0.0 and local.z >= -length and absf(local.x) <= width * 0.5


func middle() -> Vector3:
	return global_position if radius > 0.0 else to_global(Vector3(0, 0, -length * 0.5))


func net_info() -> Dictionary:
	return {"kind": kind, "radius": radius, "length": length, "width": width, "peer": for_peer, "yaw": rotation.y}


func apply_net_info(_info: Dictionary) -> void:
	pass
