class_name LanternBearer
extends Node3D
## The mourner who carries the light at the Lost Wake when three or more play (Wispmire spec W16).
## The bog dead go for them. Too many hits and the wake is over. A plain stand-in until there is art.

var hits_left: int = 3
var _light: WispLight


func _ready() -> void:
	Net.things.register(self, &"lantern_bearer")
	var body := MeshInstance3D.new()
	body.mesh = CharacterModel.rod(0.16, 0.42, 1.5, 10)
	body.position.y = 0.75
	body.material_override = CharacterModel.mat(WispmireScenery.PEAT_WET, 0.0, 1.0)
	add_child(body)
	var head := MeshInstance3D.new()
	head.mesh = CharacterModel.ball(0.2)
	head.position.y = 1.6
	head.material_override = body.material_override
	add_child(head)
	_light = WispLight.make(self, Vector3(0.45, 1.5, 0), WispmireScenery.TRUE_WISP)
	Greybox.label(self, "Lantern-bearer", Vector3(0, 2.3, 0), 32)


func standing() -> bool:
	return hits_left > 0 and not is_queued_for_deletion()


func strike() -> void:
	if not standing():
		return
	hits_left -= 1
	Fx.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.4, 0.3), 1.4)
	if hits_left > 0:
		Net.announce_all("The lantern-bearer is hit! %d more and the light goes out." % hits_left, Color(1.0, 0.6, 0.4))


func net_info() -> Dictionary:
	return {"hits": hits_left, "at": global_position.snapped(Vector3.ONE * 0.05)}


func apply_net_info(info: Dictionary) -> void:
	hits_left = info["hits"]
	global_position = info["at"]
