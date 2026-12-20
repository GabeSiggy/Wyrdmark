class_name RecipeBook
extends RefCounted
## Rune fusions the account has discovered (gearing spec R10, build-discovery B16, B17).
## Pure data. Keys are pair keys ("Fire+Haste"); class-specific fusions are stored as
## "<class id>/<pair key>" so only that class sees them.

## key -> Array of tier ids found, in the order they were found.
var found: Dictionary = {}


static func key_for(pair_key: String, class_id: StringName = &"") -> String:
	return pair_key if class_id == &"" else "%s/%s" % [class_id, pair_key]


func tiers_found(pair_key: String, class_id: StringName = &"") -> Array:
	return found.get(key_for(pair_key, class_id), [])


func has_pair(pair_key: String, class_id: StringName = &"") -> bool:
	return not tiers_found(pair_key, class_id).is_empty()


## Records a tier. Returns true if it is new (a first discovery).
func record(pair_key: String, tier_id: String, class_id: StringName = &"") -> bool:
	var k := key_for(pair_key, class_id)
	var list: Array = found.get(k, [])
	if list.has(tier_id):
		return false
	list.append(tier_id)
	found[k] = list
	return true


## Every (key, tiers) this class may see: shared keys plus its own class-specific ones.
func visible_keys(class_id: StringName) -> Array[String]:
	var out: Array[String] = []
	for k: String in found:
		if not k.contains("/") or k.begins_with(String(class_id) + "/"):
			out.append(k)
	out.sort()
	return out


func tier_count() -> int:
	var n := 0
	for k: String in found:
		n += (found[k] as Array).size()
	return n


func to_save() -> Dictionary:
	return found.duplicate(true)


func load_from(d: Dictionary) -> void:
	found.clear()
	for k in d:
		if d[k] is Array:
			found[String(k)] = (d[k] as Array).duplicate()

## The book's text. Static so tests can check that nothing undiscovered is listed (R10.2).
static func page_text(f: RuneFusion, book: RecipeBook, class_id: StringName) -> String:
	var total_pairs := f.table.families.size()
	var total_tiers := 0
	for key: String in f.table.families:
		var p := key.split("+")
		total_tiers += f.tiers_for(p[0], p[1]).size()
	var keys := book.visible_keys(class_id)
	var lines: Array[String] = ["[color=#9ab]%d of %d fusions found, %d of %d outcomes.[/color]" % [keys.size(), total_pairs, book.tier_count(), total_tiers]]
	if keys.is_empty():
		lines.append("\nNothing yet. Carve two runes into one gear piece at the carving bench to discover your first fusion.")
	for k in keys:
		var pair := k.get_slice("/", 1) if k.contains("/") else k
		var ab := pair.split("+")
		var found: Array = book.found[k]
		var tiers := f.tiers_for(ab[0], ab[1])
		lines.append("\n[b]%s[/b]  (%s)   %d of %d found" % [f.family(ab[0], ab[1]), pair.replace("+", " + "), found.size(), tiers.size()])
		for t in tiers:
			if found.has(t["id"]):
				lines.append("  %s  %d%%  %s" % [t["name"], int(round(float(t["chance"]) * 100.0)), f.twist_text(ab[0], ab[1], String(t["id"]))])
	return "\n".join(lines)
