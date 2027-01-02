class_name StageMood
extends Resource
## How the title and character screens change for a class (title-screen spec T6): the light, the
## northern lights, what drifts in the air, and the words under the name. The files are in
## data/stage/ and ClassData.stage names one. A class without a file gets one made of its colour.

## What moves in the air round the hero.
enum Air { EMBERS, STORM, GRAVE, GROVE, TIDE, GRIEF }

## What they gave up for their vow (hollow-courts spec, line 4).
@export var price: String = ""
## Which vow mark stands for the class (data/vow_marks.json).
@export var mark: int = 0
@export var accent := Color(1.0, 0.7, 0.35)
@export var aurora_low := Color(0.12, 0.85, 0.6)
@export var aurora_high := Color(0.3, 0.25, 0.9)
@export var aurora: float = 0.7
@export var moon := Color(1.0, 0.93, 0.8)
@export var air: Air = Air.EMBERS
## What they do when they step forward, and when you enter the world with them.
@export var arrive_action: StringName = &"guard"
@export var enter_action: StringName = &"slam"


static func of(c: StringName) -> StageMood:
	var d := ClassData.of(c)
	if d.stage != null:
		return d.stage
	var m := StageMood.new()
	m.accent = d.ui_color
	m.aurora_low = d.ui_color
	m.mark = absi(hash(c)) % VowMarks.all.size()
	return m
