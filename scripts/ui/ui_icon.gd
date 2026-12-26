class_name UiIcon
extends Control
## A small one-colour picture for the compass and the awards: `<picture_folder>/<name>.png` (white on
## transparent) if there is one, else its drawing in data/ui/icons.tres.

var icon: StringName = &""
var color: Color = Color.WHITE


static func make(id: StringName, tint: Color, side: float) -> UiIcon:
	var i := UiIcon.new()
	i.icon = id
	i.color = tint
	i.custom_minimum_size = Vector2(side, side)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return i


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	draw_on(self, icon, Rect2(Vector2.ZERO, size), color)


## Draws an icon on any control, inside its _draw().
static func draw_on(on: CanvasItem, id: StringName, box: Rect2, tint: Color) -> void:
	var set_ := UiIconSet.shared()
	var picture := set_.picture(id)
	if picture != null:
		on.draw_texture_rect(picture, box, false, tint)
		return
	var unit := box.size.x / 100.0
	for step: Array in set_.glyphs.get(String(id), []):
		match String(step[0]):
			"poly":
				var shape := _points(step[1], box)
				on.draw_colored_polygon(shape, tint)
				# Filled shapes have hard edges, so a thin line smooths them.
				shape.append(shape[0])
				on.draw_polyline(shape, tint, 1.0, true)
			"line":
				var pts := _points(step[1], box)
				on.draw_polyline(pts, tint, float(step[2]) * unit, true)
			"dot":
				on.draw_circle(box.position + Vector2(step[1], step[2]) * unit, float(step[3]) * unit, tint, true, -1.0, true)
			"ring":
				on.draw_circle(box.position + Vector2(step[1], step[2]) * unit, float(step[3]) * unit, tint, false, float(step[4]) * unit, true)
			"arc":
				on.draw_arc(box.position + Vector2(step[1], step[2]) * unit, float(step[3]) * unit, deg_to_rad(step[4]), deg_to_rad(step[5]), 24, tint, float(step[6]) * unit, true)


static func _points(list: Array, box: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in list:
		out.append(box.position + Vector2(p[0], p[1]) * box.size / 100.0)
	return out
