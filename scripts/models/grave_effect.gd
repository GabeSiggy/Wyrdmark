extends "res://scripts/player/relic_fx.gd"

func _init(index: int) -> void:
	super(index)
	tint = Color(.32,.97,.57)
	court = 2

func _embers(at: Vector3, t: float) -> void:
	# Five ghost fingers rake upward and close around the point of impact.
	for finger in range(-2,3):
		var path_points := PackedVector3Array()
		for i in 9:
			var u := maxf(0,t-.028*i)
			var spread := sin(u*PI)*.19
			path_points.append(at+Vector3(finger*spread,u*(1.35-.13*absf(finger)),.17*sin(u*TAU)))
		HitLook._strip(lines,path_points,Vector3.ZERO,.041*(1.-t),.005,tint)
