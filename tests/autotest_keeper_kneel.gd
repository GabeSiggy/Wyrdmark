extends "res://tests/autotest_channel_keeper.gd"
## LK14. Keep LK13's plate-to-wheel input and ability resolver. Observe the
## whole existing stun, including the release after the first counterattack.
var observed:=false
var contact_y:=INF
var min_bit:=INF
var grips:=true
var last_kneel:=false

func _process(_dt:float) -> void:
	if not is_instance_valid(b) or not b.channel: return
	var rig:Boss.Keeper=b.rig
	if rig.down_left<=0: return
	min_bit=minf(min_bit,(rig.key.transform*rig.BIT).y)
	for i in 2:
		var grip:=rig.key.transform*(Vector3.BACK*(.52 if i==0 else -.85))
		grips=grips and grip.distance_to(rig.hands[i].position)<.002
	if rig.kneel>.999 and not observed:
		observed=true
		var left:Vector3=rig.legs[0].transform*rig.KNEE
		var right:Vector3=rig.legs[1].transform*rig.KNEE
		contact_y=maxf(left.y,right.y)
		print("KNEES ",left," ",right," head ",rig.head.global_position.y," remaining ",b.stunned_left)
	if observed and not last_kneel and rig.kneel<.95:
		last_kneel=true
		print("RISE remaining ",b.stunned_left)

func reversal() -> void:
	await super.reversal()
	var close:="--counter-melee" in OS.get_cmdline_user_args()
	verify(not close or b.rig.kneel>.99,"melee during kneel")
	for i in 370:
		if b.stunned_left<=0 and b.rig.down_left<=0: break
		var dir:=b.global_position-p.global_position
		p.camera_yaw=atan2(-dir.x,-dir.z)
		var look:=.32 if close else .145
		p.camera_pitch=lerpf(p.camera_pitch,look+.19*(1-b.rig.kneel),.1)
		await get_tree().physics_frame
	await ticks(20)
	print("CLEARANCE knee ",contact_y," tooth ",min_bit," hip ",b.rig.trunk.position.y)
	verify(observed and contact_y>=.54 and contact_y<.68,"both knees down")
	verify(min_bit>=0 and grips,"key clear and held")
	verify(last_kneel and b.rig.kneel==0 and b.rig.trunk.position.y>4,"back to guard")
	b.rig.play_tell(&"dragged",{"seconds":b.f("plug_stun")})
	b.rig.cancel_tells()
	verify(b.rig.down_left==0 and b.rig.kneel==0,"reset clears drag")
