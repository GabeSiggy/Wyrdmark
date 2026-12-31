extends RefCounted
## Editing state lives only on the preview. Apply still uses the existing history transaction.
const MOVE := {KEY_LEFT:Vector3.LEFT,KEY_RIGHT:Vector3.RIGHT,KEY_UP:Vector3.FORWARD,
	KEY_DOWN:Vector3.BACK,KEY_F:Vector3.UP,KEY_V:Vector3.DOWN}
const TURN := {KEY_X:0,KEY_Y:1,KEY_Z:2,KEY_R:1}
const RADIUS := 121.
var held:={}
var sliding:=false
var grab_at:=Vector2.ZERO
var right:=Vector3.ZERO
var forward:=Vector3.ZERO
var turning:=false
var last_angle:=0.
var hover:=-1
var pivot:=Vector2.ZERO
var ring_hot:=false

func reset()->void:
	held.clear()
	sliding=false
	turning=false
	ring_hot=false
	hover=-1

func blocked(w)->bool:
	return w.looking or w.preview_only or w.forge.walking or w.forge.expanded or w.studio.capturing or w.practice!=null or w.study!=null or w.overlook!=null or w.filter.has_focus() or w.copy_name.has_focus() or w.land_tools.mode.selected>=2

func key(w,e:InputEventKey)->bool:
	var k:=e.keycode
	if not e.pressed:
		held.erase(k)
		return false
	if blocked(w) or not w.ghost or e.ctrl_pressed or e.meta_pressed:return false
	var t=w.land_tools
	if k==KEY_M and w.moving>=0:
		if not e.echo:
			if t.locked:
				w.lift=(w.ghost.transform*w.footprint(w.ghost)).position.y-w.ground.height(w.ghost.position.x,w.ghost.position.z)
				t.locked=false
				t.mode.select(0)
				t.stack.show()
				t.hint.text="Move with cursor   •   M holds in place   •   Click to apply"
				reset()
			elif w.ghost.visible:
				t.locked=true
				w.spin=w.ghost.rotation.y
				t.tilt=w.ghost.rotation
				t.check_position()
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER] and t.locked:
		if not e.echo:t.apply()
		return true
	if not k in MOVE and not k in TURN:return false
	if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not t.locked:return false
	if e.echo or held.has(k) or turning or sliding or t.axis>=0:return true
	var fine:=e.alt_pressed
	var direction:=-1. if e.shift_pressed and k in TURN else 1.
	held[k]=[0.,direction,fine,0.]
	var step:=1. if fine else 15.
	if k in MOVE:step=.01 if fine else (w.assembly.step if w.snap and t.locked and k not in [KEY_F,KEY_V] else .1)
	adjust(w,k,direction*step)
	return true

func adjust(w,k:int,step:float)->void:
	var t=w.land_tools
	if k in MOVE:
		if t.locked:w.ghost.position+=MOVE[k]*step
		else:w.lift=clampf(w.lift+MOVE[k].y*step,-32.,80.)
	else:
		if TURN[k]==1:w.spin+=deg_to_rad(step)
		else:t.tilt[TURN[k]]+=deg_to_rad(step)
		if t.locked:w.ghost.basis=t.basis()
	if t.locked:t.check_position()

func tick(w,dt:float,cursor:Vector2)->void:
	hover=-1
	ring_hot=false
	if blocked(w):
		reset()
		return
	var t=w.land_tools
	if not w.ghost:
		reset()
		if cursor.x>324 and w.get_viewport().gui_get_hovered_control()==null and w.forge.carried.is_empty() and not w.forge.paths:
			hover=w.hit_index()
		return
	if sliding and t.locked:
		var px:=cursor-grab_at
		var delta:=right*px.x-forward*px.y
		if w.snap:delta=delta.snapped(Vector3(w.assembly.step,0,w.assembly.step))
		w.ghost.position=t.anchor+delta
		return
	if turning and t.locked:
		var delta:=cursor-pivot
		if delta.length()>12:
			var angle:=delta.angle()
			adjust(w,KEY_R,rad_to_deg(angle_difference(angle,last_angle)))
			last_angle=angle
		return
	if t.locked and t.axis<0:
		var c:Vector3=w.ghost.to_global(w.footprint(w.ghost).get_center())
		if not w.cam.is_position_behind(c):
			pivot=w.cam.unproject_position(c)
			ring_hot=absf(cursor.distance_to(pivot)-RADIUS)<10.
	if Input.is_key_pressed(KEY_CTRL) or t.axis>=0:
		held.clear()
		return
	for k:int in held:
		var h:Array=held[k]
		h[0]+=minf(dt,.08)
		if h[0]<.23:continue
		var speed:=85. if k in TURN else lerpf(1.8,7.,smoothstep(.23,1.3,h[0]))
		var amount:=speed*minf(dt,.08)*(.12 if h[2] else 1.)
		if w.snap and not h[2] and k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			h[3]+=amount
			amount=floorf(h[3]/w.assembly.step)*w.assembly.step
			h[3]-=amount
			if amount==0.:continue
		adjust(w,k,h[1]*amount)

func grab(w,cursor:Vector2,middle:Vector2)->bool:
	if cursor.distance_to(middle)<13.:
		var cam:Camera3D=w.cam
		var center:Vector3=w.ghost.to_global(w.footprint(w.ghost).get_center())
		var depth:=maxf(.25,-cam.to_local(center).z)
		var scale_px:=cam.project_position(middle,depth).distance_to(cam.project_position(middle+Vector2.RIGHT,depth))
		right=cam.global_basis.x.slide(Vector3.UP).normalized()*scale_px
		forward=Vector3.UP.cross(right)
		held.clear()
		sliding=true
		grab_at=cursor
		w.land_tools.anchor=w.ghost.position
		return true
	if absf(cursor.distance_to(middle)-RADIUS)>=10.:return false
	held.clear()
	turning=true
	pivot=middle
	last_angle=(cursor-middle).angle()
	return true

func draw(t,w)->void:
	if blocked(w):return
	var obj:MeshInstance3D=w.ghost
	var label:String=w.asset
	var color:Color=w.TEAL if w.allowed else w.RED
	if not obj:
		if hover<0 or hover>=w.actors.size():return
		obj=w.actors[hover]
		label=w.layout.items[hover][0]
		color=w.GOLD
	if not obj.visible:return
	var b:AABB=w.footprint(obj)
	var center:Vector3=obj.to_global(b.get_center())
	if w.cam.is_position_behind(center):return
	var mid:Vector2=w.cam.unproject_position(center)
	var ink:=Color("08131b")
	var points:=[]
	for i in 8:
		var v:Vector3=obj.to_global(b.get_endpoint(i))
		points.append(null if w.cam.is_position_behind(v) else w.cam.unproject_position(v))
	for i in 8:
		for bit:int in [1,2,4]:
			if i&bit or points[i]==null or points[i+bit]==null:continue
			t.draw_line(points[i],points[i+bit],Color(ink,.68),3.,true)
			t.draw_line(points[i],points[i+bit],Color(color,.92),1.4,true)
	var font:=ThemeDB.fallback_font
	if t.locked:
		t.draw_arc(mid,RADIUS,0,TAU,80,ink,6.,true)
		t.draw_arc(mid,RADIUS,0,TAU,80,w.GOLD if turning or ring_hot else Color(w.GOLD,.79),4. if turning or ring_hot else 2.,true)
		t.draw_circle(mid+Vector2.RIGHT*RADIUS,6.,w.GOLD)
		label+="    %.1f°    X %.2f   Y %.2f   Z %.2f"%[wrapf(rad_to_deg(w.spin),0.,360.),obj.position.x,obj.position.y,obj.position.z]
	elif w.ghost:label+="   %.1f°    %+.2f m"%[wrapf(rad_to_deg(w.spin),0.,360.),w.lift]
	else:
		label="Pick   "+label
		if w.hit_count>1:label+="   %d/%d   Alt + wheel"%[w.depth_index+1,w.hit_count]
	var size:Vector2=t.size
	var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24.
	var pos:=mid-Vector2(width/2.,154. if t.locked else 56.)
	pos=pos.clamp(Vector2(326,6),Vector2(maxf(326,size.x-width-6),maxf(6,size.y-160)))
	t.draw_rect(Rect2(pos,Vector2(width,28)),Color(ink,.95))
	t.draw_rect(Rect2(pos,Vector2(4,28)),color)
	t.draw_string(font,pos+Vector2(12,19),label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
