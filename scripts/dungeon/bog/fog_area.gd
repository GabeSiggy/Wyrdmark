class_name FogArea
extends Node3D
## One area's fog level (Wispmire spec W1): a flat rectangle. Where volumes overlap, the
## thickest fog wins. Outside every volume the BogController's default fog applies.

@export var level: BogRules.Fog = BogRules.Fog.HEAVY
@export var size: Vector3 = Vector3(20, 0, 20)


func _ready() -> void:
	add_to_group(&"fog_areas")


func contains(p: Vector3) -> bool:
	var local := p - global_position
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.z * 0.5
