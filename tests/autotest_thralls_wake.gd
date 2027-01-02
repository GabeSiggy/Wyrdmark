extends "res://tests/autotest_thralls.gd"
## LK16. Sample after the shared model and bar updates, including on guests
## when the same trial files are used in the FP1 overlay.
const Wake=preload("res://scripts/models/lockkeeper/undertow.gd")
var labels:=0
var bars:=0
var tinted:=0
var peak_fans:=0
var max_lift:=0.0
var sampled:=false

func _ready() -> void:
	process_priority=5
	super._ready()

func _process(_dt:float) -> void:
	if not is_instance_valid(b): return
	var visible:=0
	var hp:=0
	var skins:=0
	for e in b._living_adds():
		if e.data!=Boss.THRALL: continue
		if e._name_label.visible: visible+=1
		for child in e.get_children():
			if child is EnemyHealthBar and child.visible: hp+=1
		if e.is_soaked():
			var actor:=e.model as RealTrashModel
			var glow:Variant=actor._body.get_instance_shader_parameter(&"aura")
			if glow is Vector3 and glow.z<.025: skins+=1
	if b._living_adds().size()>1:
		sampled=true
		labels=maxi(labels,visible)
		bars=maxi(bars,hp)
	tinted=maxi(tinted,skins)
	var fans:=0
	for raft in b.rig.carriers:
		for child in raft.get_children():
			if child is Wake:
				fans+=1
				max_lift=maxf(max_lift,raft.global_position.y-child.global_position.y)
	peak_fans=maxi(peak_fans,fans)

func reversal() -> void:
	await super.reversal()
	var expected:=6 if "--packed-preview" in OS.get_cmdline_user_args() else 2
	print("WAKE names ",labels," bars ",bars," wet ",tinted," fans ",peak_fans," lift ",max_lift)
	verify(sampled and labels==0 and bars==0,"ordinary thralls have no plates")
	verify(tinted==expected,"restrained wet glow")
	verify(peak_fans==expected+int(not "--no-brute" in OS.get_cmdline_user_args()) and max_lift<.2,"surface wakes")
