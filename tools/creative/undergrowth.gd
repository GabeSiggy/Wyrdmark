extends RefCounted
## Positive sliders set relative paint weights and opt species into erasing.
const KEYS:=["Grass","Tall grass","Dry grass","Hedge","Gorse","Heather","Rushes","Wild daisies","Toadstool"]
var sliders:={}
var erase:=CheckButton.new()
var box:=PanelContainer.new()

func setup(w)->void:
	w.ui.add_child(box)
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.offset_left=-335
	box.offset_right=-20
	box.offset_top=153
	var col:=VBoxContainer.new()
	box.add_child(col)
	w.label(col,"FOLIAGE   /   Brush mix",w.GOLD,18)
	w.label(col,"Zero protects that species",w.TEAL,14)
	for key in KEYS:
		var row:=HBoxContainer.new()
		col.add_child(row)
		var name:=Label.new()
		name.text=key
		name.custom_minimum_size.x=112
		row.add_child(name)
		var bar:=HSlider.new()
		bar.focus_mode=Control.FOCUS_NONE
		bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		bar.value=40 if key in ["Grass","Tall grass","Heather"] else 0
		sliders[key]=bar
		row.add_child(bar)
		var count:=Label.new()
		count.custom_minimum_size.x=38
		count.text=str(int(bar.value))
		row.add_child(count)
		bar.value_changed.connect(func(v):count.text=str(int(v)))
	erase.text="Erase enabled types"
	erase.focus_mode=Control.FOCUS_NONE
	col.add_child(erase)
	w.button(col,"Zero all",func():for s in sliders.values():s.value=0)
	w.button(col,"Done",w.land_tools.change_tool.bind(0))
	box.hide()

func pick(rng:RandomNumberGenerator)->String:
	var total:=0.
	for s in sliders.values():total+=s.value
	var ticket:=rng.randf()*total
	for key in sliders:
		ticket-=sliders[key].value
		if ticket<0:return key
	return ""

func clear_patch(t,at:Vector3)->void:
	for i in range(t.rows.size()-1,-1,-1):
		var key:String=t.rows[i][0]
		if not sliders.has(key) or sliders[key].value==0:continue
		var obj:MeshInstance3D=t.w.actors[i]
		var p:=obj.position-at
		if Vector2(p.x,p.z).length()>t.radius.value or absf(p.y)>1.6:continue
		if t.w.layout.conflict(obj.transform*t.w.footprint(obj))!="":continue
		obj.hide()
		t.rows.remove_at(i)
		t.w.actors.remove_at(i)
		obj.queue_free()
		t.changed=true
