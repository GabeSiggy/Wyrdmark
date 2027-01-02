extends "res://scripts/player/relic_fx.gd"

func _init(index: int) -> void:
	super(index)
	tint = Color(.23,.69,1.)
	court = 2 # Route this variant to its own ember pattern.

func _embers(at: Vector3, t: float) -> void:
	for side: float in [-1,1]:
		var arc := PackedVector3Array()
		for i in 12:
			var u := maxf(0,t-i*.023)
			arc.append(at+Vector3(side*sin(u*PI)*.47,u*1.1-.18*sin(u*TAU),.15*sin(u*PI)))
		HitLook._strip(lines,arc,Vector3.ZERO,.057*(1.-t),.006,tint)
