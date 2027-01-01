extends SceneTree
# V2-D03: integer scaling of the 456x256 canvas, letterbox and pixels nets option.
const BASE := Vector2i(456, 256)
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("PIXEL_SCALE FAILED: " + what)

func expect(size: Vector2i, scale: int, picture: Vector2i, bars: Vector2i) -> void:
	var k: int = PixelScale.scale_for(size)
	var pic: Vector2i = PixelScale.letterbox_size(size)
	var bar: Vector2i = PixelScale.bar_size(size)
	check(k == scale and pic == picture and bar == bars, "%s -> scale %d, picture %s, bars %s (got %d, %s, %s)" % [str(size), scale, str(picture), str(bars), k, str(pic), str(bar)])

func _init() -> void:
	check(PixelScale.BASE_W == 456 and PixelScale.BASE_H == 256 and PixelScale.BASE == BASE, "logical base is 456x256")
	# Reference sizes: scale, letterboxed picture, bars on the left and top sides.
	expect(Vector2i(912, 512), 2, Vector2i(912, 512), Vector2i(0, 0))
	expect(Vector2i(1920, 1080), 4, Vector2i(1824, 1024), Vector2i(48, 28))
	expect(Vector2i(2560, 1440), 5, Vector2i(2280, 1280), Vector2i(140, 80))
	expect(Vector2i(3840, 2160), 8, Vector2i(3648, 2048), Vector2i(96, 56))
	# Odd and non-standard sizes: the limiting axis wins.
	expect(Vector2i(1366, 768), 2, Vector2i(912, 512), Vector2i(227, 128))
	expect(Vector2i(1600, 900), 3, Vector2i(1368, 768), Vector2i(116, 66))
	expect(Vector2i(1281, 721), 2, Vector2i(912, 512), Vector2i(185, 105))
	expect(Vector2i(1000, 700), 2, Vector2i(912, 512), Vector2i(44, 94))
	expect(Vector2i(3440, 1440), 5, Vector2i(2280, 1280), Vector2i(580, 80))
	expect(Vector2i(2560, 1080), 4, Vector2i(1824, 1024), Vector2i(368, 28))
	expect(Vector2i(1440, 2560), 3, Vector2i(1368, 768), Vector2i(36, 896))
	expect(Vector2i(1920, 1000), 3, Vector2i(1368, 768), Vector2i(276, 116))
	expect(Vector2i(911, 511), 1, Vector2i(456, 256), Vector2i(228, 128))
	# Below the base: the scale never drops under 1.
	expect(Vector2i(456, 256), 1, Vector2i(456, 256), Vector2i(0, 0))
	expect(Vector2i(400, 200), 1, Vector2i(456, 256), Vector2i(0, 0))
	expect(Vector2i(0, 0), 1, Vector2i(456, 256), Vector2i(0, 0))
	expect(Vector2i(-10, -10), 1, Vector2i(456, 256), Vector2i(0, 0))
	# Sweep: at least 1, the picture fits, the scale is the largest whole one that fits, bars stay centred.
	var odd: Array[int] = [0, 1, 7, 255, 256, 300, 455, 456, 457, 512, 911, 912, 913, 1000, 1024, 1279, 1280, 1365, 1366, 1367, 1439, 1440, 1919, 1920, 1921, 2159, 2160, 2560, 3839, 3840, 3841, 5119, 7680]
	var sweep_bad: int = 0
	for w in odd:
		for h in odd:
			var size := Vector2i(w, h)
			var k: int = PixelScale.scale_for(size)
			if k < 1:
				sweep_bad += 1
				printerr("PIXEL_SCALE FAILED: scale below 1 for %s" % str(size))
				continue
			if w < BASE.x or h < BASE.y:
				continue
			if k * BASE.x > w or k * BASE.y > h or not ((k + 1) * BASE.x > w or (k + 1) * BASE.y > h):
				sweep_bad += 1
				printerr("PIXEL_SCALE FAILED: scale %d is not the largest fit for %s" % [k, str(size)])
			var pic: Vector2i = PixelScale.letterbox_size(size)
			var bar: Vector2i = PixelScale.bar_size(size)
			var far_x: int = w - pic.x - bar.x
			var far_y: int = h - pic.y - bar.y
			if bar.x < 0 or bar.y < 0 or far_x < 0 or far_y < 0 or bar.x - far_x > 1 or bar.y - far_y > 1 or far_x > bar.x or far_y > bar.y:
				sweep_bad += 1
				printerr("PIXEL_SCALE FAILED: bars not centred for %s: %s around %s" % [str(size), str(bar), str(pic)])
	check(sweep_bad == 0, "sweep of %d sizes: every failure listed above" % (odd.size() * odd.size()))

	# pixels nets: off by default, apply() switches the window between the default fractional
	# stretch and the engine whole-pixel stretch (canvas_items + keep, as in project.godot).
	var fresh := SaveData.new()
	check(not fresh.pixels_nets, "pixels nets defaults to off")
	PixelScale.apply(null, true)
	var win: Window = root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_size = BASE
	check(win.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "window starts on the default fractional stretch")
	var exact: Array[Vector2i] = [Vector2i(912, 512), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1366, 768), Vector2i(1281, 721), Vector2i(400, 200)]
	for size in exact:
		win.size = size
		var k: int = PixelScale.scale_for(size)
		PixelScale.apply(win, false)
		var off_scale: Vector2 = win.get_final_transform().get_scale()
		PixelScale.apply(win, true)
		var on_t: Transform2D = win.get_final_transform()
		var on_scale: Vector2 = on_t.get_scale()
		var bars: Vector2i = PixelScale.bar_size(size)
		check(win.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER, "option on: integer stretch mode at %s" % str(size))
		check(is_equal_approx(on_scale.x, float(k)) and is_equal_approx(on_scale.y, float(k)), "integer stretch at %s: %s, expected %d" % [str(size), str(on_scale), k])
		check(is_equal_approx(on_t.origin.x, float(bars.x)) and is_equal_approx(on_t.origin.y, float(bars.y)), "letterbox centred at %s: origin %s, expected %s" % [str(size), str(on_t.origin), str(bars)])
		if size.x % BASE.x == 0 and size.y % BASE.y == 0:
			check(is_equal_approx(off_scale.x, float(k)) and is_equal_approx(off_scale.y, float(k)), "exact multiple unchanged when off at %s: %s" % [str(size), str(off_scale)])
		if size == Vector2i(1920, 1080):
			check(off_scale.x > float(k) and off_scale.y > float(k) and not is_equal_approx(off_scale.x, off_scale.y), "option off keeps the fractional 1080p stretch: %s" % str(off_scale))
	PixelScale.apply(win, false)
	check(win.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "option off restores the default stretch")

	print("PIXEL_SCALE OK" if bad == 0 else "PIXEL_SCALE FAILED: %d" % bad)
	quit(1 if bad else 0)
