extends Node3D
## Loose groups near the catch and in the wheel race. No physics bodies.
const WHITE := Color("ece7cd")
const INK := Color("232e39")
const RUST := Color("c74521")
const GOLD := Color("eeac47")
var homes: Array[Vector3] = []
var animals: Array[Node3D] = []
var alarm: Array[float] = []
var next_check := 0.0
var danger := false

func _ready() -> void:
	for at in [Vector3(-2,0,203),Vector3(-1.2,0,202),Vector3(-3.3,0,202.6),Vector3(-2.4,0,201.7)]:
		_add(_gull(),at)
	for at in [Vector3(-3.6,0,201),Vector3(-3.8,0,202),Vector3(-4.3,0,203.4)]:
		_add(_crab(),at)
	for i in 6:
		_add(_fish(),Vector3(4.46+0.34*sin(i*2.3),LayoutMixes.UPPER+0.05,141+i*0.52))

func _add(animal: Node3D, home: Vector3) -> void:
	add_child(animal)
	homes.append(home)
	animal.position = home
	animals.append(animal)
	alarm.append(0.0)

func _gull() -> Node3D:
	var bird := Node3D.new()
	var s := Sculpt.new(31)
	s.ball(Vector3(0.12,0.13,0.26),Vector3(0,0.26,0),WHITE)
	s.ball(Vector3(0.096,0.1,0.12),Vector3(0,0.4,-0.19),WHITE)
	s.tube([Vector3(0,0.4,-0.26),Vector3(0,0.38,-0.43)],0.037,0.01,GOLD)
	for side: int in [-1,1]:
		s.ball(Vector3.ONE*0.016,Vector3(side*0.08,0.43,-0.24),INK)
		s.tube([Vector3(side*0.06,0.17,0),Vector3(side*0.06,0.02,0),Vector3(side*0.06,0.01,-0.08)],0.014,0.01,GOLD)
		var wing := Sculpt.new(32)
		wing.ball(Vector3(0.29,0.038,0.128),Vector3(side*0.23,0,0.04),Color("a3b3bd"))
		wing.ball(Vector3(0.19,0.024,0.081),Vector3(side*0.48,-0.01,0.105),INK)
		wing.commit(bird,0,1,false).position = Vector3(0,0.32,0)
	s.commit(bird,0,1,false)
	return bird

func _crab() -> Node3D:
	var crab := Node3D.new()
	var s := Sculpt.new(55)
	s.ball(Vector3(0.17,0.084,0.13),Vector3.UP*0.11,RUST)
	for side: int in [-1,1]:
		s.ball(Vector3.ONE*0.027,Vector3(side*0.067,0.17,0.09),INK)
		for j in 4:
			s.tube([Vector3(side*0.1,0.11,0),Vector3(side*0.22,0.14,j*0.052-0.1),Vector3(side*0.29,0.012,j*0.08-0.17)],0.028,0.008,RUST)
		s.tube([Vector3(0,0.11,0),Vector3(side*0.19,0.16,0.17)],0.04,0.03,RUST)
		s.ball(Vector3(0.058,0.056,0.105),Vector3(side*0.19,0.18,0.2),RUST)
	s.commit(crab,0.4)
	return crab

func _fish() -> Node3D:
	var fish := Node3D.new()
	var s := Sculpt.new(72)
	s.ball(Vector3(0.07,0.084,0.24),Vector3.ZERO,Color("91b4be"))
	s.ball(Vector3(0.04,0.1,0.085),Vector3(0,0,0.24),GOLD)
	s.commit(fish,0.6,1,false)
	return fish

func tick(eye: Vector3,t: float,dt: float) -> void:
	if t >= next_check:
		next_check = t+0.35
		danger = false
		for foe in get_tree().get_nodes_in_group(&"enemies"):
			if foe is EnemyBase and not foe.is_dead and foe.in_combat and foe.global_position.distance_to(eye)<18:
				danger = true
				break
	for i in animals.size():
		var a := animals[i]
		var home := homes[i]
		var distance := home.distance_to(eye)
		var scared := distance < (5.2-0.24*i if i<4 else 3.7)
		if distance < 18 and danger:
			scared = true
		alarm[i] = move_toward(alarm[i],1.0 if scared else 0.0,dt*(0.7 if scared else 0.16))
		var f := smoothstep(0,1,alarm[i])
		a.visible = distance < 40
		if not a.visible:
			continue
		if i < 4:
			a.position = home+Vector3(4+i*0.8,6+i,-6-i)*f
			a.rotation.y = 0.5*sin(t+i*7)-0.6
			a.rotation.x = 0.3*minf(0,sin(3*t+i))*(1-f)
			for j in 2:
				var wing := a.get_child(j) as Node3D
				wing.rotation.y = (1-j*2)*1.23*(1-f)
				wing.rotation.z = (j*2-1)*f*sin(t*15+i)*0.87
		elif i < 7:
			a.position = home+Vector3(-1.35*f+0.12*sin(3*t+i),absf(sin(t*21))*0.02,0.16*f)
		else:
			a.position = home+Vector3(0.12*sin(4*t+i),0.03*sin(3*t+i)-0.27*f,0.83*sin(1.5*t+i)-1.42*f)
			a.rotation.y = PI*0.5*(1+cos(1.5*t+i))+0.22*sin(t*14+i)
