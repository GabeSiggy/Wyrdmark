class_name Graphics
extends RefCounted
## Applies the Graphics quality setting (settings spec S32). What each level holds is in data/graphics/.
## A place's sky and air (SceneryAir) and its sun (Scenery.stage) ask here how rich they may be.

## In the order of the menu.
const FILES: Array[String] = ["low", "medium", "high"]
const LOW := 0
const HIGH := 2
## Suns are in this group, so a change of the setting reaches them.
const SUNS := &"suns"


static func level(index: int) -> GraphicsLevel:
	return load("res://data/graphics/%s.tres" % FILES[clampi(index, 0, FILES.size() - 1)]) as GraphicsLevel


static func current() -> GraphicsLevel:
	return level(Settings.data.graphics)


static func titles() -> Array[String]:
	var out: Array[String] = []
	for i in FILES.size():
		out.append(level(i).title)
	return out


## The level a new player starts with. Graphics that are part of the processor get Low.
static func first_guess() -> int:
	return LOW if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else HIGH


static func apply(tree: SceneTree) -> void:
	var g := current()
	var root := tree.root
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if g.render_scale >= 1.0 else Viewport.SCALING_3D_MODE_FSR
	root.scaling_3d_scale = g.render_scale
	root.msaa_3d = g.msaa as Viewport.MSAA
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if g.smooth_edges_cheaply else Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold = g.detail_pixels
	root.positional_shadow_atlas_size = g.lamp_shadow_pixels
	RenderingServer.directional_shadow_atlas_set_size(g.sun_shadow_pixels, true)
	for sun in tree.get_nodes_in_group(SUNS):
		dress_sun(sun as DirectionalLight3D)


static func dress_sun(sun: DirectionalLight3D) -> void:
	var g := current()
	sun.directional_shadow_max_distance = g.sun_shadow_metres
	sun.directional_shadow_blend_splits = g.blend_steps
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if g.sun_shadow_steps == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
