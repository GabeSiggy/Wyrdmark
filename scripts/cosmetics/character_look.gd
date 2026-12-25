class_name CharacterLook
extends RefCounted
## Who the player is and how they look (cosmetics spec K2 to K13). Pure data, no scene nodes.
## Body choices are indexes into CreationOptions lists; wardrobe entries are cosmetic ids.

const WARDROBE_DEFAULTS := {
	"head": &"head_class", "outfit": &"outfit_class", "weapon": &"weapon_class",
	"dye_main": &"dye_class", "dye_trim": &"dye_class",
}
const BODY_FIELDS: Array[String] = ["build", "height", "skin", "markings", "hair_style", "hair_color", "beard"]

var char_name: String = ""
var build: int = 1
var height: int = 1
var skin: int = 2
var markings: int = 0
var hair_style: int = 1
var hair_color: int = 1
var beard: int = 0
## Title cosmetic id, or &"" for none. Shared by every class.
var title: StringName = &""
## class id -> {"head", "outfit", "weapon", "dye_main", "dye_trim"} (K11).
var wardrobe: Dictionary = {}


## "" when the name is fine, otherwise the rule it breaks in plain words (K2).
static func name_problem(n: String, min_len: int = 3, max_len: int = 16) -> String:
	if n.length() < min_len:
		return "Name needs at least %d letters." % min_len
	if n.length() > max_len:
		return "Name can be at most %d characters." % max_len
	var joins := 0
	for i in n.length():
		var ch := n[i]
		var is_letter := ch.to_upper() != ch.to_lower()
		if is_letter:
			continue
		if ch == " " or ch == "'" or ch == "-":
			if i == 0 or i == n.length() - 1:
				return "Name can't start or end with a space, ' or -."
			joins += 1
			continue
		if ch >= "0" and ch <= "9":
			return "Name can't have numbers."
		return "Name can only use letters, plus one space, ' or -."
	if joins > 1:
		return "Name can have only one space, ' or -."
	return ""


func get_slot(player_class: StringName, slot: String) -> StringName:
	var w: Dictionary = wardrobe.get(String(player_class), {})
	return w.get(slot, WARDROBE_DEFAULTS[slot])


func set_slot(player_class: StringName, slot: String, id: StringName) -> void:
	var key := String(player_class)
	if not wardrobe.has(key):
		wardrobe[key] = {}
	wardrobe[key][slot] = id


## Rolls every body choice (K4). Name, class, wardrobe and title stay.
func randomize_body(options: CreationOptions, rng: RandomNumberGenerator) -> void:
	var counts := options.counts()
	for f in BODY_FIELDS:
		set(f, rng.randi_range(0, maxi(int(counts[f]) - 1, 0)))


## The look a new character of this class starts with (K20). Choices the class doesn't name stay.
func start_as(player_class: StringName) -> void:
	var start := ClassData.of(player_class).start_look
	for f in start:
		set(f, start[f])


## A class with its own kind of skin has its own colours for it (V29).
func skin_tones(player_class: StringName, options: CreationOptions) -> PackedColorArray:
	var own := ClassData.of(player_class).skin_tones
	return options.skin_tones if own.is_empty() else own


## Keeps every index inside its list (old saves, edited data files).
func clamp_to(options: CreationOptions) -> void:
	var counts := options.counts()
	for f in BODY_FIELDS:
		set(f, clampi(int(get(f)), 0, maxi(int(counts[f]) - 1, 0)))


## The dictionary ClassModel.build() reads: base class colours, dyes, body and wardrobe looks.
func model_look(player_class: StringName, base: Dictionary, options: CreationOptions, catalog: CosmeticCatalog) -> Dictionary:
	var out := base.duplicate()
	for slot in ["dye_main", "dye_trim"]:
		var dye := catalog.find(get_slot(player_class, slot)) if catalog != null else null
		if dye != null and dye.id != &"dye_class":
			out["body" if slot == "dye_main" else "trim"] = dye.color
	if options != null:
		out["bulk"] = options.build_bulk[build] if build < options.build_bulk.size() else 1.0
		out["height"] = options.height_scale[height] if height < options.height_scale.size() else 1.0
		var tones := skin_tones(player_class, options)
		if skin < tones.size():
			out["skin"] = tones[skin]
		if hair_color < options.hair_colors.size():
			out["hair_color"] = options.hair_colors[hair_color]
		out["marking_color"] = options.marking_color
	out["markings"] = markings
	out["hair_style"] = hair_style
	out["beard"] = beard
	for slot in ["head", "outfit", "weapon"]:
		var it := catalog.find(get_slot(player_class, slot)) if catalog != null else null
		# A look this class can't wear (old save, class switch) falls back to the class default (K9).
		out[slot] = it.model_key if it != null and it.fits_class(player_class) else &"class"
	return out


func to_save() -> Dictionary:
	var d := {"name": char_name, "title": String(title), "wardrobe": {}}
	for f in BODY_FIELDS:
		d[f] = get(f)
	for c in wardrobe:
		var w := {}
		for k in wardrobe[c]:
			w[k] = String(wardrobe[c][k])
		d["wardrobe"][c] = w
	return d


static func from_save(d: Dictionary) -> CharacterLook:
	var l := CharacterLook.new()
	l.char_name = str(d.get("name", ""))
	l.title = StringName(str(d.get("title", "")))
	for f in BODY_FIELDS:
		l.set(f, int(d.get(f, l.get(f))))
	var w: Dictionary = d.get("wardrobe", {})
	for c in w:
		for k in w[c]:
			if WARDROBE_DEFAULTS.has(k):
				l.set_slot(StringName(c), k, StringName(str(w[c][k])))
	return l
