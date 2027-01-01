extends SceneTree
# V2-D01: visual finish checks.
# 1. Trail ribbon geometry: no gap, no overlap (double alpha) and no spill between segments.
# 2. Balanced laser core overlay: fire/smash & fast rallies only, never OpenAI laser, restrained on real red ball.
# 3. Tilted stamp: supersampled cached texture, transparent corners, painted frame and text.
# 4. Icon cache: same object for the same size, pre-scaled once, source texture untouched.

var bad: int = 0

func _free_canvas(c2d: Canvas2D) -> void:
	c2d._exit_tree()
	c2d.free()

func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("VISUAL FINISH FAILED: " + what)

# Signed margin to the expected stroke (union of segment trapezoids and joint discs): > 0 inside.
func _expected_margin(pts: Array[Vector2], widths: Array[float], q: Vector2) -> float:
	var best: float = -1e9
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab: Vector2 = b - a
		var l2: float = ab.length_squared()
		if l2 <= 1e-9:
			continue
		var l: float = sqrt(l2)
		var d: Vector2 = ab / l
		var n := Vector2(-d.y, d.x)
		var rel: Vector2 = q - a
		var s: float = rel.dot(d)
		var perp: float = absf(rel.dot(n))
		var half: float = lerpf(widths[i], widths[i + 1], clampf(s / l, 0.0, 1.0)) * 0.5
		best = maxf(best, minf(half - perp, minf(s, l - s)))
	for i in range(1, pts.size() - 1):
		best = maxf(best, widths[i] * 0.5 - q.distance_to(pts[i]))
	return best

# x = triangles containing the point, y = 1 when the point lies on a triangle edge.
func _coverage(geo: Dictionary, q: Vector2) -> Vector2i:
	var pts: PackedVector2Array = geo["points"]
	var idx: PackedInt32Array = geo["indices"]
	var cnt: int = 0
	var on_edge: bool = false
	for t in range(idx.size() / 3):
		var a: Vector2 = pts[idx[t * 3]]
		var b: Vector2 = pts[idx[t * 3 + 1]]
		var c: Vector2 = pts[idx[t * 3 + 2]]
		var d1: float = (b - a).cross(q - a)
		var d2: float = (c - b).cross(q - b)
		var d3: float = (a - c).cross(q - c)
		if (d1 > 1e-6 or d2 > 1e-6 or d3 > 1e-6) and (d1 < -1e-6 or d2 < -1e-6 or d3 < -1e-6):
			continue
		cnt += 1
		if absf(d1) <= 1e-6 or absf(d2) <= 1e-6 or absf(d3) <= 1e-6:
			on_edge = true
	return Vector2i(cnt, 1 if on_edge else 0)

func _check_ribbon(label: String, pts: Array[Vector2], widths: Array[float], geo: Dictionary, step: float = 0.73) -> void:
	var gpts: PackedVector2Array = geo["points"]
	var gcols: PackedColorArray = geo["colors"]
	var idx: PackedInt32Array = geo["indices"]
	_check(gpts.size() > 0 and gcols.size() == gpts.size(), label + ": points and colours arrays match")
	_check(idx.size() > 0 and idx.size() % 3 == 0, label + ": triangle indices")
	var minx: float = 1e9
	var miny: float = 1e9
	var maxx: float = -1e9
	var maxy: float = -1e9
	var maxr: float = 0.0
	for i in range(pts.size()):
		minx = minf(minx, pts[i].x)
		maxx = maxf(maxx, pts[i].x)
		miny = minf(miny, pts[i].y)
		maxy = maxf(maxy, pts[i].y)
		maxr = maxf(maxr, widths[i] * 0.5)
	minx -= maxr + 2.0
	maxx += maxr + 2.0
	miny -= maxr + 2.0
	maxy += maxr + 2.0
	var gaps: int = 0
	var overlaps: int = 0
	var spills: int = 0
	var samples: int = 0
	var gap_at: String = ""
	var overlap_at: String = ""
	var spill_at: String = ""
	var y: float = miny + 0.371
	while y <= maxy:
		var x: float = minx + 0.217
		while x <= maxx:
			var q := Vector2(x, y)
			x += step
			var m: float = _expected_margin(pts, widths, q)
			if absf(m) <= 0.2:
				continue
			samples += 1
			var cov: Vector2i = _coverage(geo, q)
			if m > 0.2:
				if cov.x == 0:
					gaps += 1
					if gap_at.is_empty():
						gap_at = "(%.2f,%.2f m=%.2f)" % [q.x, q.y, m]
				elif cov.x > 1 and cov.y == 0:
					overlaps += 1
					if overlap_at.is_empty():
						var who: String = ""
						var gpts2: PackedVector2Array = geo["points"]
						for pi in range(geo["pieces"].size()):
							var pc: PackedInt32Array = geo["pieces"][pi]
							for tt in range(pc.size() / 3):
								var a2: Vector2 = gpts2[pc[tt * 3]]
								var b2: Vector2 = gpts2[pc[tt * 3 + 1]]
								var c2: Vector2 = gpts2[pc[tt * 3 + 2]]
								var e1v: float = (b2 - a2).cross(q - a2)
								var e2v: float = (c2 - b2).cross(q - b2)
								var e3v: float = (a2 - c2).cross(q - c2)
								if (e1v > 1e-6 or e2v > 1e-6 or e3v > 1e-6) and (e1v < -1e-6 or e2v < -1e-6 or e3v < -1e-6):
									continue
								who += "%d(%d,%d,%d) " % [pi, pc[tt * 3], pc[tt * 3 + 1], pc[tt * 3 + 2]]
						overlap_at = "(%.2f,%.2f m=%.2f n=%d) %s" % [q.x, q.y, m, cov.x, who]
			elif cov.x > 0:
				spills += 1
				if spill_at.is_empty():
					spill_at = "(%.2f,%.2f m=%.2f n=%d)" % [q.x, q.y, m, cov.x]
		y += step
	_check(samples > 100, label + ": enough samples (%d)" % samples)
	_check(gaps == 0, label + ": no gap between segments (%d uncovered of %d) first %s" % [gaps, samples, gap_at])
	_check(overlaps == 0, label + ": no overlap between segments (%d) first %s" % [overlaps, overlap_at])
	_check(spills == 0, label + ": nothing drawn outside the stroke (%d) first %s" % [spills, spill_at])
	var ring_gaps: int = 0
	for j in geo["joints"]:
		var center: Vector2 = j["center"]
		var r: float = j["radius"]
		for k in range(16):
			var ang: float = (float(k) + 0.137) * TAU / 16.0
			if _coverage(geo, center + Vector2(cos(ang), sin(ang)) * (r * 0.96)).x == 0:
				ring_gaps += 1
	_check(ring_gaps == 0, label + ": round joints covered in every direction (%d gaps)" % ring_gaps)

func _geo(pts: Array[Vector2], widths: Array[float]) -> Dictionary:
	var colors := PackedColorArray()
	for i in range(pts.size()):
		colors.append(Color(1.0, 0.6, 0.2, 0.8))
	return BallFx.ribbon_geometry(PackedVector2Array(pts), PackedFloat32Array(widths), colors)

func _test_ribbon() -> void:
	# Straight line: exact trapezoid area, no joint wedge.
	var sp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(20.0, 0.0)]
	var sw: Array[float] = [6.0, 4.0]
	var g0: Dictionary = _geo(sp, sw)
	_check_ribbon("straight", sp, sw, g0)
	var gp: PackedVector2Array = g0["points"]
	var gi: PackedInt32Array = g0["indices"]
	var area: float = 0.0
	for t in range(gi.size() / 3):
		area += absf((gp[gi[t * 3 + 1]] - gp[gi[t * 3]]).cross(gp[gi[t * 3 + 2]] - gp[gi[t * 3]]) * 0.5)
	_check(absf(area - 100.0) < 0.01, "straight: ribbon area is the trapezoid area (got %.3f)" % area)

	var s3p: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(20.0, 0.0)]
	var s3w: Array[float] = [6.0, 6.0, 6.0]
	_check_ribbon("straight3", s3p, s3w, _geo(s3p, s3w))

	var bp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(14.0, 0.0), Vector2(14.0, 16.0)]
	var bw: Array[float] = [8.0, 8.0, 6.0]
	_check_ribbon("right-bend", bp, bw, _geo(bp, bw))

	var cp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(10.0, 3.0), Vector2(20.0, 2.0), Vector2(28.0, 8.0), Vector2(32.0, 16.0)]
	var cw: Array[float] = [10.0, 9.0, 8.0, 7.0, 5.0]
	_check_ribbon("curve", cp, cw, _geo(cp, cw))

	var ssp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(16.0, 6.0), Vector2(22.0, 0.0), Vector2(32.0, 0.0)]
	var ssw: Array[float] = [8.0, 8.0, 8.0, 8.0, 8.0]
	_check_ribbon("s-curve", ssp, ssw, _geo(ssp, ssw))

	var vp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(18.0, 0.0), Vector2(0.0, 4.0)]
	var vw: Array[float] = [8.0, 8.0, 6.0]
	_check_ribbon("sharp-v", vp, vw, _geo(vp, vw))

	var up: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(16.0, 0.0), Vector2(4.0, 0.5)]
	var uw: Array[float] = [8.0, 8.0, 6.0]
	_check_ribbon("u-turn", up, uw, _geo(up, uw))

	# Duplicate points and zero-width tail are dropped safely.
	var dp: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(18.0, 2.0), Vector2(18.0, 2.0)]
	var dw: Array[float] = [8.0, 8.0, 6.0, 0.0, 0.0]
	var gd: Dictionary = _geo(dp, dw)
	_check(gd["indices"].size() > 0, "duplicates: geometry built")
	_check_ribbon("duplicates", [Vector2(0.0, 0.0), Vector2(10.0, 0.0)], [8.0, 6.0], gd)

	# Trail fade helpers.
	var wds: PackedFloat32Array = BallFx.trail_widths(24, 24, 10.0)
	_check(wds.size() == 24 and absf(wds[0] - 10.0) < 1e-5 and absf(wds[23] - 10.0 / 24.0) < 1e-4, "trail widths fade from the base width")

	# Drawing path does not fail.
	var c2d := Canvas2D.new()
	var gfx := ArcadeGfx.new(c2d)
	c2d.begin_frame()
	var tp: Array[Vector2] = [Vector2(120.0, 100.0), Vector2(112.0, 98.0), Vector2(104.0, 100.0), Vector2(96.0, 104.0)]
	var stops: Array = ["#ffffff", ArcadeGfx.P["sun"], "#ff7a3d", ArcadeGfx.N["mg"]]
	var cols: PackedColorArray = BallFx.trail_colors(tp.size(), 24, stops, gfx, 0.85)
	_check(cols.size() == tp.size() and cols[0].a > cols[cols.size() - 1].a, "trail colours fade with per-point alpha")
	BallFx.draw_trail(c2d, gfx, tp, stops, 0.85, 10.0, 24)
	c2d.begin_frame()
	c2d.widen(200.0, 1.18)
	BallFx.draw_trail(c2d, gfx, tp, stops, 0.85, 10.0, 24)
	c2d.begin_frame()
	_free_canvas(c2d)

func _test_laser_core() -> void:
	_check(BallFx.LASER_CORE_ENABLED, "laser core enabled by default")
	_check(BallFx.LASER_CORE_RALLY_THRESHOLD == 13, "laser core rally threshold matches hot-rally threshold (13)")
	_check(absf(BallFx.LASER_CORE_FIRE_ALPHA - 0.62) < 1e-5, "laser core fire alpha calibrated to 0.62")
	_check(absf(BallFx.LASER_CORE_RALLY_ALPHA - 0.45) < 1e-5, "laser core rally alpha calibrated to 0.45")
	_check(BallFx.LASER_CORE_WIDTH_RATIO > 0.0 and BallFx.LASER_CORE_WIDTH_RATIO < 0.5, "laser core stays thinner than half the ribbon")
	_check(BallFx.LASER_CORE_REAL_WIDTH_RATIO < BallFx.LASER_CORE_WIDTH_RATIO, "real-ball core is narrower than standard core")
	# Normal rally: clean neon ribbon only (no laser core).
	_check(BallFx.laser_core_spec(7.0, false, 0).is_empty(), "normal rally 0: no laser core")
	_check(BallFx.laser_core_spec(7.0, false, 13).is_empty(), "normal rally 13: no laser core")
	# Fast rally (> 13): additive laser core active.
	var hot: Dictionary = BallFx.laser_core_spec(7.0, false, 14)
	_check(not hot.is_empty(), "fast rally > 13 activates laser core")
	_check(absf(float(hot["width"]) - 7.0 * BallFx.LASER_CORE_WIDTH_RATIO) < 1e-5, "fast rally core width matches ratio")
	_check(absf(float(hot["alpha"]) - BallFx.LASER_CORE_RALLY_ALPHA) < 1e-5, "fast rally core alpha matches config")
	# Fire / smash ball: brighter laser core even at rally 0.
	var fire: Dictionary = BallFx.laser_core_spec(10.0, true, 0)
	_check(not fire.is_empty(), "fire/smash ball activates laser core")
	_check(absf(float(fire["width"]) - 10.0 * BallFx.LASER_CORE_WIDTH_RATIO) < 1e-5, "fire core width matches ratio")
	_check(absf(float(fire["alpha"]) - BallFx.LASER_CORE_FIRE_ALPHA) < 1e-5, "fire core alpha matches config")
	_check(float(fire["alpha"]) > float(hot["alpha"]), "fire core is brighter than fast-rally core")
	# OpenAI laser keeps its own beam (never gets BallFx laser core).
	_check(BallFx.laser_core_spec(10.0, true, 25, false, true).is_empty(), "openai_laser skips BallFx laser core")
	# ChatGPT real red ball stays unmistakably red (narrow rose-tinted low-alpha core).
	var real_spec: Dictionary = BallFx.laser_core_spec(10.0, true, 20, true, false)
	_check(not real_spec.is_empty(), "real red ball gets restrained rose core on fire/fast rally")
	_check(absf(float(real_spec["width"]) - 10.0 * BallFx.LASER_CORE_REAL_WIDTH_RATIO) < 1e-5, "real ball core uses narrow width ratio")
	_check(absf(float(real_spec["alpha"]) - BallFx.LASER_CORE_REAL_ALPHA) < 1e-5, "real ball core uses restrained alpha")
	_check(str(real_spec["stops"][0]) == "#ffd0d6", "real ball core uses rose tint instead of pure white")
	# Drawing path executes cleanly and restores composite mode.
	var c2d := Canvas2D.new()
	var gfx := ArcadeGfx.new(c2d)
	c2d.begin_frame()
	var tp: Array[Vector2] = [Vector2(140.0, 120.0), Vector2(128.0, 118.0), Vector2(116.0, 121.0), Vector2(104.0, 126.0)]
	BallFx.draw_laser_core(c2d, gfx, tp, 10.0, 24, true, 5, false, false)
	BallFx.draw_laser_core(c2d, gfx, tp, 7.0, 16, false, 15, false, false)
	BallFx.draw_laser_core(c2d, gfx, tp, 10.0, 24, true, 15, true, false)
	_check(c2d.composite == "source-over", "draw_laser_core restores Canvas2D composite mode")
	c2d.begin_frame()
	_free_canvas(c2d)

func _test_stamp() -> void:
	var c2d := Canvas2D.new()
	var gfx := ArcadeGfx.new(c2d)
	var tex: ImageTexture = BallFx.tilted_stamp_texture(gfx)
	_check(tex != null, "tilted stamp texture built")
	if tex == null:
		_free_canvas(c2d)
		return
	_check(tex.get_width() == 416 and tex.get_height() == 160, "stamp texture is 4x supersampled (got %dx%d)" % [tex.get_width(), tex.get_height()])
	_check(BallFx.tilted_stamp_texture(gfx) == tex, "tilted stamp texture cached")
	var img: Image = tex.get_image()
	_check(img != null, "stamp image readable")
	if img != null:
		_check(img.has_mipmaps(), "stamp texture pre-filtered with mipmaps")
		var ss: int = BallFx.STAMP_SUPERSAMPLE
		var ox: float = BallFx.STAMP_BOUNDS.position.x
		var oy: float = BallFx.STAMP_BOUNDS.position.y
		_check(img.get_pixel(2, 2).a == 0.0, "stamp corner transparent")
		var inner: Color = img.get_pixel(int((-44.0 - ox) * ss), int((0.0 - oy) * ss))
		_check(inner.a > 0.9 and inner.r < 0.3 and inner.g < 0.2 and inner.b < 0.35, "stamp inner panel painted (got %s)" % str(inner))
		var border: Color = img.get_pixel(int((-49.0 - ox) * ss), int((0.0 - oy) * ss))
		_check(border.a > 0.7 and border.r > 0.9 and border.b > 0.6, "stamp pink frame painted (got %s)" % str(border))
		var white: int = 0
		for py in range(int((-12.0 - oy) * ss), int((14.0 - oy) * ss)):
			for px_i in range(int((-32.0 - ox) * ss), int((32.0 - ox) * ss)):
				var c: Color = img.get_pixel(px_i, py)
				if c.r > 0.7 and c.g > 0.7 and c.b > 0.7:
					white += 1
		_check(white > 100, "stamp white title text painted (%d px)" % white)
	c2d.begin_frame()
	BallFx.draw_tilted_stamp(c2d, gfx, 328.0, 50.0, -0.22)
	c2d.begin_frame()
	_free_canvas(c2d)

func _test_icon_cache() -> void:
	var c2d := Canvas2D.new()
	var gfx := ArcadeGfx.new(c2d)
	var a: Texture2D = gfx.icon_scaled("arch-app", 28.0)
	_check(a != null and a is ImageTexture, "icon_scaled returns a texture")
	if a == null:
		_free_canvas(c2d)
		return
	_check(a.get_width() == 84 and a.get_height() == 84, "icon 28 is pre-scaled to 84 px (got %dx%d)" % [a.get_width(), a.get_height()])
	var b: Texture2D = gfx.icon_scaled("arch-app", 28.0)
	_check(a == b, "icon cache returns the same object for the same size")
	_check(gfx.icon_cache.size() == 1, "icon cache holds one entry after two calls")
	var c: Texture2D = gfx.icon_scaled("arch-app", 36.0)
	_check(c != null and c != a and c.get_width() == 108 and c.get_height() == 108, "icon 36 is a distinct 108 px entry")
	var big: Texture2D = gfx.icon_scaled("claude", 104.0)
	_check(big != null and big.get_width() == 256, "icon size is capped at the source resolution")
	_check(gfx.icon_scaled("missing-icon", 28.0) == null, "missing icon returns null")
	_check(gfx.icon_cache.size() == 3, "cache size is stable")
	c2d.begin_frame()
	gfx.img("arch-app", 10.0, 10.0, 28.0)
	gfx.img("mini-claude", 30.0, 10.0)
	_check(gfx.icon_cache.size() == 4, "img() reuses the icon cache for known sizes only")
	_check(gfx.icon_cache.has("arch-app@84"), "img() hits the cached pre-scaled icon")
	_check(gfx.get_img("arch-app").get_width() == 256, "source icon texture untouched")
	c2d.begin_frame()
	_free_canvas(c2d)

func _init() -> void:
	_test_ribbon()
	_test_laser_core()
	_test_stamp()
	_test_icon_cache()
	print("VISUAL FINISH OK" if bad == 0 else "VISUAL FINISH FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
