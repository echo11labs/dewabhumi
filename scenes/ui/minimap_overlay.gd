class_name MinimapOverlay
extends Control

## Draws the camera's approximate world coverage on the minimap.
## The rectangle is axis-aligned and derived from the orthographic size and the
## viewport aspect; it is an indicator, not an exact ground footprint.

const OUTLINE := Color("#D7C9A6")
const SHADOW := Color(0.03,0.04,0.02,0.45)

var view_rect := Rect2()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func set_view(rect: Rect2) -> void:
	if rect.is_equal_approx(view_rect):
		return
	view_rect = rect
	queue_redraw()


func _draw() -> void:
	if view_rect.size.x<=0.0 or view_rect.size.y<=0.0:
		return
	draw_rect(view_rect.grow(1.0), SHADOW, false, 3.0)
	draw_rect(view_rect, OUTLINE, false, 1.5)
