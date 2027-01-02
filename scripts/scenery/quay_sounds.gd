extends Node3D
## Place the existing Wyrdmark Foley bank at the actual work stations.
const U := LayoutMixes.UPPER
const SOURCES := [
	[Vector3(-6,1,200),&"cloth",2.28,-5.0],
	[Vector3(-9,2,195),&"cloth",4.65,-9.0],
	[Vector3(4,U+2,137),&"drop",0.74,-4.0],
	[Vector3(-13,U+3,74),&"bell",8.6,-11.0],
	[Vector3(17,U+1,33),&"cloth",3.4,-6.0],
	[Vector3(157,U+1,-23),&"drop",1.23,-5.0]]
var cry := AudioStreamPlayer3D.new()
var tread := AudioStreamPlayer3D.new()
var step_due := 0.0
var raised := false
var voices: Array[AudioStreamPlayer3D] = []
var due: Array[float] = []

func _ready() -> void:
	var bank := preload("res://prototypes/street_watch/voices.gd").new()
	cry.stream = _cry()
	cry.position = Vector3(-2,1,202)
	cry.max_distance = 24
	cry.volume_db = -9
	add_child(cry)
	tread.stream = bank.clips[&"tread"]
	tread.max_distance = 22
	tread.volume_db = -4
	tread.unit_size = 5
	add_child(tread)
	for source: Array in SOURCES:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = bank.clips[source[1]]
		voice.position = source[0]
		voice.max_distance = 17
		voice.volume_db = source[3]
		voice.unit_size = 3
		add_child(voice)
		voices.append(voice)
		due.append(0.4)

func tick(eye: Vector3,t: float,watch: Pack,flight: float) -> void:
	if not raised and flight > 0.12:
		cry.play()
		raised = true
	if flight < 0.01:
		raised = false
	if is_instance_valid(watch) and not watch.is_cleared and not watch.is_engaged() and t>step_due:
		tread.position = watch.position
		if eye.distance_to(tread.position)<22:
			tread.play()
		step_due = t+0.67
	for i in voices.size():
		var voice := voices[i]
		if t > due[i] and voice.position.distance_to(eye)<voice.max_distance:
			voice.pitch_scale = 0.88+0.1*sin(t*3)
			voice.play()
			due[i] = t+SOURCES[i][2]+0.21*sin(t*1.72)

## A gull's rising cry breaks into a rough, falling second note.
func _cry() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(30870)
	var angle := 0.0
	for i in 15435:
		var u := float(i)/15435
		var hz := 770+510*sin(PI*pow(u,0.65))+31*sin(49*u)
		angle += TAU*hz/wav.mix_rate
		var tone := sin(angle)+0.39*sin(angle*2.02)+0.17*sin(3*angle)
		pcm.encode_s16(2*i,int(9600*tone*sin(PI*u)*(0.64+0.36*cos(10*u))))
	wav.data = pcm
	return wav
