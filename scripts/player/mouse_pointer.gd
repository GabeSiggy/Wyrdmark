class_name MousePointer
extends RefCounted
## The one place that hides and shows the mouse pointer (settings spec S23, S32). Godot moves a
## hidden pointer to the middle of the window, so this remembers where it was and puts it back.

static var _was_at: Vector2


## Hides the pointer and lets the mouse turn the camera. `at` is where it should come back.
static func hide(at: Vector2) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	_was_at = at
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Shows the pointer where it was before it was hidden. Does nothing if it is already showing.
static func show(viewport: Viewport) -> void:
	var was_hidden := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if was_hidden:
		# Godot rounds down to whole pixels. Aiming at the middle of the pixel stops the pointer
		# creeping up and left by one pixel on every click.
		viewport.warp_mouse(_was_at + viewport.get_final_transform().affine_inverse().basis_xform(Vector2(0.5, 0.5)))
