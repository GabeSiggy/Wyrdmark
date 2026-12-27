class_name GraphicsLevel
extends Resource
## One step of the Graphics quality setting (settings spec S32). The files are data/graphics/*.tres.
## High is the look the game is made for. The lower ones give up the dearest things first.

@export var title: String = "High"

@export_group("Picture")
## The 3D world is drawn at this share of the screen's size and sharpened back up (FSR). Text stays sharp.
@export_range(0.4, 1.0) var render_scale: float = 1.0
## Smooth edges: 0 = off, 1 = 2x, 2 = 4x.
@export_range(0, 2) var msaa: int = 1
## A cheap smoothing of the finished picture, for when msaa is off.
@export var smooth_edges_cheaply: bool = false
## A far model may be this many pixels off from its full shape before it gets more triangles.
@export var detail_pixels: float = 1.0

@export_group("Light and air")
## Soft shade in corners.
@export var corner_shade: bool = true
## Light that bounces off near things.
@export var bounced_light: bool = true
## Mirrors in wet floors.
@export var mirrors: bool = true
## Thick air that shows beams of light.
@export var thick_air: bool = true

@export_group("Shadows")
## Shadow picture sizes in pixels: the sun's, and the one all lamps share.
@export var sun_shadow_pixels: int = 4096
@export var lamp_shadow_pixels: int = 4096
## How far from the camera the sun still casts shadows, in metres.
@export var sun_shadow_metres: float = 110.0
## Near shadows are drawn finer than far ones, in this many steps (2 or 4). Each step costs a drawing.
@export_enum("Two:2", "Four:4") var sun_shadow_steps: int = 4
## Hides the seam between two steps.
@export var blend_steps: bool = true
