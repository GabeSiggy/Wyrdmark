extends RefCounted
## Closed list of local scenery recipes. Drafts only store the stable display key.
const ICE := Color("62dace")
const GOLD := Color("c69956")
const WINE := Color("933929")
const LEAF := Color("51613b")
const O := Vector3.ZERO
const FX := ["Fireflies","Ghost lights","Embers","Smoke","Low mist","Rain","Amber light","Cold light"]
const Ossuary = preload("ossuary.gd")
const Eaves = preload("eaves.gd")
const Courses = preload("courses.gd")
const Dressings = preload("dressings.gd")
const GROUPS := {
	"Buildings": [
		"Round house",
		"Watch tower",
		"Broken tower",
		"Fallen tower",
		"Court arch",
		"Broken arch",
		"Market tent",
		"Linen tent",
		"Village well",
		"Rail fence",
		"Palisade"
	],
	"Trees": [
		"Oath tree",
		"Tall pine",
		"Young pine",
		"Blue spruce",
		"Gold birch",
		"Copper birch",
		"Spring birch",
		"Bare tree",
		"Old oak",
		"Autumn oak"
	],
	"Arena": ["Boss spawn","Wave one","Wave two","Arena edge"],
	"Plants": [
		"Tall grass",
		"Hedge",
		"Gorse",
		"Heather",
		"Wild daisies",
		"Gold meadow",
		"White heath",
		"Rushes",
		"Reed bed",
		"Grass",
		"Dry grass",
		"Toadstool",
		"Wisp cap",
		"Lily pads",
		"Moss veil",
		"Sea coral"
	],
	"Furnishings": [
		"Crate",
		"Handcart",
		"Bench",
		"Table",
		"Firewood",
		"Hay bale",
		"Grain sack",
		"Weapon rack",
		"Target",
		"Clay urn",
		"Flag"
	],
	"Harbour": [
		"Rowboat",
		"Ferry",
		"Sailboat",
		"Wreck",
		"Fish rack",
		"Iron anchor",
		"Coil of rope",
		"Whale ribs"
	],
	"Stones": [
		"Cairn",
		"Vow stone",
		"Monolith",
		"Pillar",
		"Oath post"
	],
	"Ground clutter": Dressings.GROUND+Ossuary.GROUND+Courses.ROAD,
	"Wall hangings": Dressings.WALL+Ossuary.WALL+Eaves.KEYS+Courses.WALL,
	"Light & fire": [
		"Camp fire",
		"Brazier",
		"Lantern post",
		"Candles",
		"Blue flame"
	]
}

static func build(key: String, parent: Node) -> MeshInstance3D:
	if key in Courses.ROAD or key in Courses.WALL:return Courses.build(key,parent)
	if key in Eaves.KEYS:return Eaves.build(key,parent)
	if key in Ossuary.GROUND or key in Ossuary.WALL:
		return Ossuary.build(key,parent)
	if key in Dressings.GROUND or key in Dressings.WALL:
		return Dressings.build(key,parent)
	if key in preload("kit.gd").keys():
		return preload("kit.gd").build(key,parent)
	if key in FX:
		return effect(key,parent)
	var s := Sculpt.new(73)
	s.crown_contrast = key in GROUPS["Trees"]
	match key:
		"Round house": CourtProps.round_house(s, O, 0)
		"Watch tower": CourtProps.round_tower(s, O, 10, 2, ICE)
		"Broken tower": CourtProps.round_tower(s, O, 7, 2, ICE, Vector2.ZERO, true)
		"Fallen tower": CourtProps.fallen_tower(s, O, 0)
		"Court arch": CourtProps.court_arch(s, O, 0, 6, true)
		"Broken arch": CourtProps.court_arch(s, O, 0, 5, false)
		"Market tent": Props.tent(s, O, 0, WINE, GOLD)
		"Linen tent": Props.tent(s, O, 0, GOLD, WINE)
		"Village well": Props.well(s, O)
		"Rail fence": Props.fence(s, O, Vector3(3, 0, 0))
		"Palisade": Props.palisade(s, O, Vector3(4, 0, 0))
		"Oath tree": CourtProps.oathtree(s, O)
		"Tall pine": Props.pine(s, O, 10)
		"Young pine": Props.pine(s, O, 4)
		"Blue spruce": Props.pine(s, O, 7, Color('305355'))
		"Gold birch": Props.birch(s, O, 7)
		"Copper birch": Props.birch(s, O, 9, Color('bc5123'))
		"Spring birch": Props.birch(s, O, 5, LEAF)
		"Bare tree": Props.gnarled_tree(s, O, 6)
		"Old oak": Props.gnarled_tree(s, O, 8, Props.DARK_WOOD, LEAF)
		"Autumn oak": Props.gnarled_tree(s, O, 7, Props.DARK_WOOD, WINE)
		"Hedge": Props.bush(s, O, 1, LEAF)
		"Gorse": Props.bush(s, O, .6, GOLD)
		"Heather": Props.heather(s, O, 1)
		"Wild daisies","Gold meadow":
			var petal:=Color("eee6c7") if key=="Wild daisies" else Color("e5ac32")
			for i in 7:
				var base:=Vector3.RIGHT.rotated(Vector3.UP,2.4*i)*sqrt(i)*.13
				var head:=base+Vector3(s.rng.randf_range(-.08,.08),s.rng.randf_range(.23,.48),.04)
				s.tube([base,head],.006,.003,LEAF,4)
				s.ball(Vector3(.018,.013,.018),head,Color("a46716"),0,0)
				for j in 7:
					var turn:=TAU*j/7
					s.ball(Vector3(.022,.005,.01),head+Vector3.RIGHT.rotated(Vector3.UP,turn)*.027,petal,0,0,Vector3(0,rad_to_deg(turn),8))
		"White heath": Props.heather(s, O, .7, Color('cfc6b7'))
		"Rushes": Props.reeds(s, O, 1.4, 24)
		"Reed bed": Props.reeds(s, O, 2, 60, 1.4)
		"Tall grass": Props.grass_tuft(s,O,1.3,Color("818342"),48)
		"Arena edge":
			s.box(Vector3(4,.08,.14),Vector3.UP*.04,GOLD)
			for x in [-1.95,1.95]:s.cyl(.06,.04,.9,Vector3.RIGHT*x,GOLD,8)
		"Boss spawn","Wave one","Wave two":
			var hue:Color=[Color("f09355"),ICE,Color("b593fa")][GROUPS["Arena"].find(key)]
			s.cyl(.6,.6,.10,O,hue,16)
			s.cyl(.05,.04,1.55,O,hue,8)
			s.box(Vector3(.74,.46,.06),Vector3(.37,1.28,0),hue)
			for j in GROUPS["Arena"].find(key)+1:
				s.box(Vector3(.07,.26,.08),Vector3(.18+.16*j,1.28,0),Color("332832"))
		"Grass": Props.grass_tuft(s, O, .5, LEAF, 32)
		"Dry grass": Props.grass_tuft(s, O, .7, GOLD, 28)
		"Toadstool": Props.mushroom(s, O, .55, WINE)
		"Wisp cap": Props.mushroom(s, O, .45, ICE, ICE)
		"Lily pads": Props.lily_pads(s, O, 12, 1.4)
		"Moss veil": Props.hanging(s, O, 2, 28, .8, LEAF)
		"Sea coral": CourtProps.coral(s, O, 1, WINE)
		"Crate": Props.crate(s, O)
		"Handcart": Props.cart(s, O, 0)
		"Bench": Props.bench(s, O, 0)
		"Table": Props.table(s, O, 0)
		"Firewood": Props.woodpile(s, O, 0)
		"Hay bale": Props.hay_bale(s, O, 0)
		"Grain sack": Props.sack(s, O)
		"Weapon rack": Props.weapon_rack(s, O, 0)
		"Target": Props.archery_target(s, O, 0)
		"Clay urn": Props.urn(s, O)
		"Flag": Props.banner_pole(s, O, 0, WINE, GOLD, 0)
		"Rowboat": Props.rowboat(s, O, 0)
		"Ferry": CourtProps.ferry(s, O, 0, Vector2.ZERO, ICE)
		"Sailboat": CourtProps.round_boat(s, O, 0, 7, WINE)
		"Wreck": CourtProps.round_boat(s, O, 0, 8, GOLD, true)
		"Fish rack": Props.fish_rack(s, O, 0)
		"Iron anchor": Props.anchor(s, O, 0)
		"Coil of rope": Props.rope_coil(s, O)
		"Whale ribs": Props.whale_ribs(s, O, 0)
		"Cairn": CourtProps.cairn(s, O, 0, 0, ICE)
		"Vow stone": CourtProps.vow_stone(s, O, 0, 3, ICE)
		"Monolith": Props.standing_stone(s, O, 4, 1.4)
		"Pillar": Props.pillar(s, O, 4, .55)
		"Oath post": CourtProps.oath_post(s, O, 0, 2.5, 0)
		"Camp fire": Props.campfire(s, O)
		"Brazier": Props.brazier(s, O)
		"Lantern post": Props.lantern_post(s, O, 0)
		"Candles": Props.candles(s, O)
		"Blue flame": Props.brazier(s, O, 1.2, ICE, Color.WHITE)
	return s.commit(parent)

static func effect(key: String, parent: Node) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	parent.add_child(root)
	var box := Vector3(3,2,3)
	var tint := Color("ffad52")
	match key:
		"Fireflies", "Ghost lights":
			Scenery.fireflies(root, Vector3.UP, box, 38, ICE if key=="Ghost lights" else tint, Vector2(.08,.16))
		"Embers": Scenery.embers(root,O)
		"Smoke": Scenery.smoke(root,O)
		"Low mist": Scenery.mist(root,Vector3.UP*.35,Vector3(4,.5,4),16,Color(.69,.81,.87,.22),Vector2(2,4))
		"Rain": Scenery.drips(root,Vector3.UP*2,Vector3(3,4,3),120)
		"Amber light", "Cold light":
			var tone := ICE if key=="Cold light" else tint
			Scenery.lamp(root,Vector3.UP,tone,3,7)
			Scenery.halo(root,Vector3.UP,tone,1.1,.7)
	if key=="Low mist": box=Vector3(4,1,4)
	if key=="Smoke": box=Vector3(1,5,1)
	if key=="Rain": box.y=4
	root.set_meta("bounds",AABB(Vector3(-box.x/2,0,-box.z/2),box))
	return root

static func measure(root: Node3D, pose := Transform3D.IDENTITY) -> AABB:
	var result := AABB()
	if root is MeshInstance3D and root.mesh:
		result = pose * root.get_aabb()
	for child in root.get_children():
		if child is Node3D:
			var part := measure(child,pose*child.transform)
			if part.has_surface():
				result = result.merge(part) if result.has_surface() else part
	return result

static func fade(root: Node, amount: float) -> void:
	if root is GeometryInstance3D:
		root.transparency = amount
	for child in root.get_children():
		fade(child,amount)

## Tiny particles disappear in a 105 px thumbnail. Use a distinct symbol for each emitter.
static func symbol(key: String) -> Texture2D:
	var paths := {
		"Fireflies":"M18 21h12m-6-6v12m17 13h18m-9-9v18m6-33h9m-4-5v10M19 47h6m-3-3v6",
		"Ghost lights":"M40 7Q19 15 23 46l8-5 9 7 8-7 9 5Q62 15 40 7ZM33 24v5m14-5v5",
		"Embers":"M40 5C43 20 65 29 54 46Q40 60 25 46Q16 33 31 21L32 32Q43 24 40 5ZM41 34Q27 46 41 51Q51 48 41 34Z",
		"Smoke":"M23 51Q47 43 30 30T47 6M39 51Q64 42 49 30T59 13",
		"Low mist":"M12 22h34m7 0h12M22 32h50M8 42h20m9 0h20",
		"Rain":"M25 14l-7 14m23-14-7 14m23-14-7 14m21-14-7 14M31 36l-7 14m23-14-7 14m23-14-7 14",
		"Amber light":"M40 17a13 13 0 1 0 .1 0M40 4v6m0 40v6M14 30h6m40 0h6M22 12l4 4m28 28 4 4M22 48l4-4m28-28 4-4",
		"Cold light":"M40 5v50M18 17l44 26M18 43l44-26M32 10l8 7 8-7M32 50l8-7 8 7"
	}
	var tint: String = {"Fireflies":"f0d277","Embers":"ff8859","Amber light":"ffc779","Smoke":"c4b5aa","Ghost lights":"70e9ca"}.get(key,"9ad6ed")
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="84" height="60"><path d="%s" fill="none" stroke="#%s" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round"/></svg>' % [paths[key],tint]
	var img := Image.new()
	img.load_svg_from_string(svg,2)
	return ImageTexture.create_from_image(img)
