extends RefCounted
## Original mono Foley. The scene owns this small bank, and Godot handles
## spatialization and the user's master volume. Never consume gameplay RNG.
const RATE := 22050
var clips := {}

func _init() -> void:
	for kind in [&"tread",&"bell",&"drop",&"cloth"]:
		clips[kind] = _make(kind)


func _make(kind: StringName) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 357
	var pcm := PackedByteArray()
	var length := 2.4 if kind==&"bell" else (1.15 if kind==&"tread" else .48)
	pcm.resize(int(RATE*length)*2)
	var low := 0.
	var mid := 0.
	for i in int(pcm.size()/2):
		var t := float(i)/RATE
		var noise := rng.randf_range(-1.,1.)
		low += .076*(noise-low)
		mid += .33*(noise-mid)
		var v := 0.
		match kind:
			&"tread":
				# Boot on hollow stone, then two loose chain links and a low iron ring.
				v = .53*sin(TAU*(64.*t+2.3*(1.-exp(-33.*t))))*exp(-8.*t)
				v += (.23*sin(TAU*133.*t)+low*1.1)*exp(-11.*t)
				v += mid*.46*exp(-53.*t)
				v += .16*sin(TAU*186.*t)*exp(-4.8*t)
				for delay: float in [.086,.152,.228]:
					var u := t-delay
					if u<0.: continue
					var a := TAU*u*(1.+delay*.75)
					v += (.11*sin(a*987.)+.075*sin(a*1480.)+.22*(noise-mid))*exp(-26.*u)*minf(1.,u*850.)
			&"bell":
				v = (.27*sin(TAU*442.*t)+.16*sin(TAU*445.*t))*exp(-1.74*t)
				v += .19*sin(TAU*884.*t)*exp(-2.5*t)+.1*sin(TAU*1179.*t)*exp(-3.4*t)
				v += (.06*sin(TAU*2118.*t)+mid*.35)*exp(-15.*t)
			&"drop":
				v = (.44*sin(TAU*(765.*t+4100.*t*t))+.48*mid)*exp(-39.*t)
				v += .22*(noise-mid)*exp(-21.*t)
			&"cloth":
				v = (mid-low)*(.33+.21*cos(t*47.))*sin(PI*t/length)
		v *= minf(1.,t*400.)*clampf((length-t)*60.,0.,1.)
		pcm.encode_s16(i*2,clampi(roundi(v*29500.),-32767,32767))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
