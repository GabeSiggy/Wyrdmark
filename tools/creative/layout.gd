extends RefCounted
## Placement documents contain only catalog keys and transforms. No scene paths.
const AREA := Rect2(-44, -37, 88, 62)
const ZONES := {
	"Saltgrave": Rect2(-6,-37,12,16),
	"Wispmire": Rect2(5,-37,13,17),
	"Cairnmoor": Rect2(-15,-35,10,14),
	"Quay arrival": Rect2(-5,17,10,8),
}
# Extra work areas can be added locally without opening or saving the game project.
var field:=false
var zones: Dictionary = ZONES.duplicate()
var area_error := false
var items: Array = []
var land := {}
var past: Array = []
var future: Array = []

func set_work_areas(source: String) -> bool:
	area_error = true
	var json := JSON.new()
	if json.parse(source)!=OK or not json.data is Dictionary:
		return false
	var next := {} if field else ZONES.duplicate()
	for name: String in json.data:
		var dims: Variant = json.data[name]
		if next.has(name) or name.strip_edges().is_empty() or not dims is Array or dims.size()!=4:
			return false
		for n: Variant in dims:
			if not n is float or not is_finite(n):
				return false
		var box := Rect2(dims[0],dims[1],dims[2],dims[3])
		if box.size.x<=0 or box.size.y<=0 or not AREA.intersects(box):
			return false
		next[name]=box
	zones=next
	area_error=false
	return true

func conflict(box: AABB) -> String:
	if area_error:
		return "Work area update invalid"
	var footprint := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if not AREA.encloses(footprint) or (field and footprint.end.y>19):
		return "Outside Hawmoor"
	for zone: String in zones:
		if footprint.intersects(zones[zone], true):
			return zone + "  /  reserved"
	return ""

func change(next: Array, ground: Variant=null) -> void:
	past.append([items,land])
	if past.size() > 100:
		past.pop_front()
	items = next
	if ground!=null: land=ground
	future.clear()

func step(back: bool) -> bool:
	var src := past if back else future
	var dst := future if back else past
	if src.is_empty():
		return false
	dst.append([items,land])
	var state: Array=src.pop_back()
	items=state[0]
	land=state[1]
	return true

func write(path: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value('hawmoor','version',2)
	cfg.set_value('hawmoor','ground',land)
	cfg.set_value("hawmoor", "props", items)
	return SaveFile.write(cfg, path)

func load_items(path: String, catalog: Dictionary) -> bool:
	var cfg := SaveFile.read(path)
	var version: Variant = cfg.get_value("hawmoor","version",0)
	if version not in [1,2]:
		return false
	var ground: Variant = cfg.get_value("hawmoor","ground",null) if version==2 else {}
	if not ground is Dictionary:
		return false
	for cell: Variant in ground:
		if not cell is Vector2i or not AREA.has_point(Vector2(cell)):
			return false
		var v: Variant=ground[cell]
		if not v is Vector2 or not v.is_finite() or v.x < -6 or v.x > 18 or v.y < 0 or v.y > 1:
			return false
	if ground.size()>5500:
		return false
	var rows: Variant = cfg.get_value("hawmoor","props",null)
	if not rows is Array:
		return false
	for row: Variant in rows:
		if not row is Array or row.size() != 2 or not row[0] is String or not catalog.has(row[0]):
			return false
		if not row[1] is Transform3D or not row[1].is_finite():
			return false
	land=ground
	items = rows
	return true
