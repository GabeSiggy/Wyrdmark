class_name CompassMarker
extends Node3D
## A place on the town compass (town-compass spec TC2, TC4): an icon and a name where it stands.

var icon: StringName = &""
## Empty: the `title` of the node it hangs on, which may change (the Mark portal).
var place_name: String = ""
## It only shows from between these distances. to_metres 0 = no limit.
var from_metres: float = 0.0
var to_metres: float = 0.0


static func add(on: Node3D, icon_name: StringName, shown_name: String = "", from_m: float = 0.0, to_m: float = 0.0, at: Vector3 = Vector3.ZERO) -> CompassMarker:
	var m := CompassMarker.new()
	m.icon = icon_name
	m.place_name = shown_name
	m.from_metres = from_m
	m.to_metres = to_m
	m.add_to_group(&"compass_markers")
	on.add_child(m)
	m.position = at
	return m


func shown_name() -> String:
	return place_name if place_name != "" else str(get_parent().get(&"title"))
