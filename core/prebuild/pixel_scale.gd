class_name PixelScale
extends RefCounted

# Integer scaling of the 456x256 logical canvas (V2-D03).
# Largest whole scale that fits the window, letterboxed picture size and
# the window stretch switch used by the pixels nets option.

const BASE_W: int = 456
const BASE_H: int = 256
const BASE := Vector2i(BASE_W, BASE_H)

# Largest whole scale that fits the window; never below 1.
static func scale_for(window_size: Vector2i) -> int:
	if window_size.x < BASE_W or window_size.y < BASE_H:
		return 1
	return mini(floori(float(window_size.x) / float(BASE_W)), floori(float(window_size.y) / float(BASE_H)))

# Letterboxed picture size: the base times the scale.
static func letterbox_size(window_size: Vector2i) -> Vector2i:
	return BASE * scale_for(window_size)

# Black bar size on the left and top sides, as the window centring rounds an odd leftover up; never below 0.
static func bar_size(window_size: Vector2i) -> Vector2i:
	var pic: Vector2i = letterbox_size(window_size)
	return Vector2i(maxi(0, ceili(float(window_size.x - pic.x) * 0.5)), maxi(0, ceili(float(window_size.y - pic.y) * 0.5)))

# Whole-pixel stretch when on; the default fractional stretch when off.
static func apply(window: Window, on: bool) -> void:
	if window == null:
		return
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if on else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
