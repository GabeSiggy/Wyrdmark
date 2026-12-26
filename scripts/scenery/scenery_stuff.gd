class_name SceneryStuff
extends Resource
## What one kind of material looks like: which photo scan it wears and how strongly the colour in
## the code dyes it. The files are in data/scenery/stuff/ (environment-art spec E20).

## Folder in assets/scans/.
@export var scan: String = "rock"
## How many metres of the real thing one picture shows.
@export var metres: float = 2.0
## The scan's mean colour (linear light), so dyeing can land on the asked colour.
@export var average := Vector3(0.2, 0.2, 0.2)
## Takes the scan's own colour out before dyeing, 0 to 1.
@export_range(0.0, 1.0) var gray: float = 0.0
## How much of the asked colour comes through, 0 (the bare scan) to 1.
@export_range(0.0, 1.0) var dyed: float = 0.7
## How deep the small bumps look.
@export var bump: float = 1.0
@export var rough_add: float = 0.0
@export_range(0.0, 1.0) var moss: float = 0.0
@export_range(0.0, 1.0) var damp: float = 0.0
## How far edges of blocks and planks are rounded off, in metres.
@export var rounding: float = 0.04
