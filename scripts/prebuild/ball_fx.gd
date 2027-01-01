class_name BallFx
extends RefCounted

# Visual finish helpers (V2-D01): seam-free ball trail ribbon, balanced additive
# laser core for high-energy shots, and supersampled tilted stamp.
# Adjacent segment quads overlap in a convex lens: the lens is split at the joint
# cut line (outer bisector) and subtracted from both quads, while each piece adds
# its half of the round join arc. Consecutive pieces share the exact cut edge:
# no gap and no double alpha at the joins.

const JOINT_STEPS: int = 8 # chords per full round join, split between both neighbours
const EPSILON: float = 0.0001

# Laser core overlay on high-energy ball trails (fire/smash or fast rallies):
# adds a crisp additive center beam inside the outer neon ribbon so smashes and
# hot rallies read like an energy laser without overwhelming normal rallies or
# washing out ChatGPT's red real-ball tell.
const LASER_CORE_ENABLED: bool = true # master toggle for the additive laser core pass
const LASER_CORE_RALLY_THRESHOLD: int = 13 # rally count above which normal balls get a laser core (matches playfield hot-rally palette)
const LASER_CORE_WIDTH_RATIO: float = 0.28 # fraction of outer ribbon width used for the bright center beam (0..1)
const LASER_CORE_REAL_WIDTH_RATIO: float = 0.16 # narrower core for ChatGPT's real red ball so its red silhouette stays unmistakable
const LASER_CORE_FIRE_ALPHA: float = 0.62 # peak alpha (0..1) of the additive core on fire/smash balls (vivid under bloom without blowing out to white)
const LASER_CORE_RALLY_ALPHA: float = 0.45 # peak alpha (0..1) of the additive core during fast rallies (> LASER_CORE_RALLY_THRESHOLD)
const LASER_CORE_REAL_ALPHA: float = 0.35 # restrained peak alpha (0..1) on ChatGPT's real red ball
const LASER_CORE_FIRE_STOPS: Array = ["#ffffff", "#fff7d6", "#ffe45c", "#ff9e44"] # white-hot center fading to warm gold on fire/smash balls
const LASER_CORE_RALLY_STOPS: Array = ["#ffffff", "#e6fbff", "#a8e6ff", "#c77dff"] # crisp ice-white center on fast rallies
const LASER_CORE_REAL_STOPS: Array = ["#ffd0d6", "#ff8f9c", "#ff4d63", "#ff2038"] # pale rose-tinted core so real-ball red stays clearly red

const STAMP_SUPERSAMPLE: int = 4
const STAMP_ALPHA: float = 0.8
const STAMP_BOUNDS := Rect2(-52.0, -20.0, 104.0, 40.0)
const STAMP_OUTER: String = "#ff6fbb"
const STAMP_INNER: String = "#140a26"
const STAMP_LINES: Array = [
	["100%", 0.0, -11.0, "#ff6fbb", 1.0],
	["VIBE CODED", 0.0, -3.0, "#ffffff", 1.6],
	["CERTIFIED", 0.0, 7.0, "#ff6fbb", 1.0],
]

static var _stamp_cache: Dictionary = {}

# Trail ribbon -----------------------------------------------------------------

static func trail_widths(count: int, span: int, base_width: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	var sp: float = float(maxi(1, span))
	for i in range(count):
		out[i] = base_width * clampf(1.0 - float(i) / sp, 0.0, 1.0)
	return out

static func trail_colors(count: int, span: int, stops: Array, gfx: ArcadeGfx, base_alpha: float) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(count)
	var sp: float = float(maxi(1, span))
	for i in range(count):
		var t: float = float(i) / sp
		var col: Color = Color.from_string(gfx.ramp(stops, t), Color.WHITE)
		out[i] = Color(col.r, col.g, col.b, base_alpha * clampf(1.0 - t, 0.0, 1.0))
	return out

static func draw_trail(g: Canvas2D, gfx: ArcadeGfx, pts: Array[Vector2], stops: Array, base_alpha: float, base_width: float, span: int) -> void:
	if pts.size() < 2 or g == null or gfx == null:
		return
	var pv := PackedVector2Array(pts)
	draw_ribbon(g, pv, trail_widths(pv.size(), span, base_width), trail_colors(pv.size(), span, stops, gfx, base_alpha))

# Pure descriptor for the optional additive laser core inside a ball ribbon.
# Returns an empty dictionary when the ball should keep the clean neon ribbon only
# (normal rallies, disabled toggle, or OpenAI's own straight laser beam).
static func laser_core_spec(base_width: float, is_fire: bool, rally: int, is_real: bool = false, is_openai_laser: bool = false) -> Dictionary:
	if not LASER_CORE_ENABLED or is_openai_laser or base_width <= 0.0:
		return {}
	if not is_fire and rally <= LASER_CORE_RALLY_THRESHOLD:
		return {}
	if is_real:
		return {
			"width": base_width * LASER_CORE_REAL_WIDTH_RATIO,
			"alpha": LASER_CORE_REAL_ALPHA,
			"stops": LASER_CORE_REAL_STOPS,
		}
	return {
		"width": base_width * LASER_CORE_WIDTH_RATIO,
		"alpha": LASER_CORE_FIRE_ALPHA if is_fire else LASER_CORE_RALLY_ALPHA,
		"stops": LASER_CORE_FIRE_STOPS if is_fire else LASER_CORE_RALLY_STOPS,
	}

# Draws the thin additive laser core inside the outer trail ribbon when eligible.
static func draw_laser_core(g: Canvas2D, gfx: ArcadeGfx, pts: Array[Vector2], base_width: float, span: int, is_fire: bool, rally: int, is_real: bool = false, is_openai_laser: bool = false) -> void:
	if pts.size() < 2 or g == null or gfx == null:
		return
	var spec: Dictionary = laser_core_spec(base_width, is_fire, rally, is_real, is_openai_laser)
	if spec.is_empty():
		return
	gfx.light(func() -> void:
		draw_trail(g, gfx, pts, spec["stops"], float(spec["alpha"]), float(spec["width"]), span)
	)

# Points and widths are in canvas units; the current Canvas2D matrix (widen) is
# applied here and widths are scaled like Canvas2D.stroke() does.
static func draw_ribbon(g: Canvas2D, pts: PackedVector2Array, widths: PackedFloat32Array, colors: PackedColorArray, joint_steps: int = JOINT_STEPS) -> void:
	if g == null or pts.size() < 2 or widths.size() != pts.size() or colors.size() != pts.size():
		return
	var tp := PackedVector2Array()
	tp.resize(pts.size())
	for i in range(pts.size()):
		tp[i] = g.to_canvas(pts[i])
	var sc: float = g.current_scale()
	var tw := PackedFloat32Array()
	tw.resize(widths.size())
	for i in range(widths.size()):
		tw[i] = widths[i] * sc
	var geo: Dictionary = ribbon_geometry(tp, tw, colors, joint_steps)
	var idx: PackedInt32Array = geo["indices"]
	if idx.is_empty():
		return
	g.fill_mesh(geo["points"], geo["colors"], idx)

# Returns points (canvas coordinates), per-vertex colours, triangle indices,
# per-segment triangle index arrays and joint descriptors.
static func ribbon_geometry(pts: PackedVector2Array, widths: PackedFloat32Array, colors: PackedColorArray, joint_steps: int = JOINT_STEPS) -> Dictionary:
	var out: Dictionary = {"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array(), "pieces": [], "joints": []}
	if pts.size() < 2 or widths.size() != pts.size() or colors.size() != pts.size():
		return out
	var p: Array[Vector2] = []
	var w: Array[float] = []
	var c: Array[Color] = []
	for i in range(pts.size()):
		if not p.is_empty() and p[p.size() - 1].distance_to(pts[i]) <= EPSILON:
			continue
		p.append(pts[i])
		w.append(maxf(0.0, widths[i]))
		c.append(colors[i])
	while p.size() > 1 and w[w.size() - 1] <= EPSILON:
		p.pop_back()
		w.pop_back()
		c.pop_back()
	var n: int = p.size()
	if n < 2:
		return out
	var dir: Array[Vector2] = []
	var nrm: Array[Vector2] = []
	for i in range(n - 1):
		var d: Vector2 = p[i + 1] - p[i]
		var u: Vector2 = d / d.length()
		dir.append(u)
		nrm.append(Vector2(-u.y, u.x))
	var mid: Array[Vector2] = []
	var o_in: Array[Vector2] = []
	var o_out: Array[Vector2] = []
	var sign0: Array[float] = []
	mid.resize(n)
	o_in.resize(n)
	o_out.resize(n)
	sign0.resize(n)
	# Flat caps at both ends of the polyline.
	mid[0] = nrm[0]
	o_out[0] = nrm[0]
	sign0[0] = 1.0
	o_in[n - 1] = nrm[n - 2]
	mid[n - 1] = nrm[n - 2]
	sign0[n - 1] = 1.0
	for i in range(1, n - 1):
		var d0: Vector2 = dir[i - 1]
		var d1: Vector2 = dir[i]
		var cr: float = d0.cross(d1)
		var e0: Vector2
		var e1: Vector2
		var u: Vector2
		if cr > EPSILON:
			e0 = -nrm[i - 1]
			e1 = -nrm[i]
			u = (e0 + e1).normalized()
		elif cr < -EPSILON:
			e0 = nrm[i - 1]
			e1 = nrm[i]
			u = (e0 + e1).normalized()
		elif d0.dot(d1) >= 0.0:
			e0 = nrm[i - 1]
			e1 = nrm[i]
			u = e0
		else:
			# Reversal: the round join is a half turn facing the travel direction.
			e0 = nrm[i - 1]
			e1 = nrm[i]
			u = d0
		# Arriving piece lives on the side of the cut line holding e0; straight
		# joints fall back to the backward segment direction.
		var s0: float = u.cross(e0)
		if absf(s0) <= EPSILON:
			s0 = u.cross(-d0)
		o_in[i] = e0
		o_out[i] = e1
		mid[i] = u
		sign0[i] = 1.0 if s0 >= 0.0 else -1.0
	# Adjacent quad overlap, split at the cut line: cut_a stays with the arriving
	# piece, cut_b with the leaving piece.
	var cut_a: Array[PackedVector2Array] = []
	var cut_b: Array[PackedVector2Array] = []
	cut_a.resize(n)
	cut_b.resize(n)
	for k in range(1, n - 1):
		cut_a[k] = PackedVector2Array()
		cut_b[k] = PackedVector2Array()
		var ov: PackedVector2Array = _convex_intersect(_segment_rect(p, w, nrm, k - 1), _segment_rect(p, w, nrm, k))
		if not _is_area_poly(ov):
			continue
		var ca: PackedVector2Array = _clip_half_poly(ov, p[k], mid[k], sign0[k])
		var cb: PackedVector2Array = _clip_half_poly(ov, p[k], mid[k], -sign0[k])
		if _is_area_poly(ca):
			cut_a[k] = ca
		if _is_area_poly(cb):
			cut_b[k] = cb
	var half_steps: int = maxi(1, int(roundf(float(joint_steps) * 0.5)))
	var out_pts := PackedVector2Array()
	var out_cols := PackedColorArray()
	var out_idx := PackedInt32Array()
	var out_pieces: Array = []
	for i in range(n - 1):
		var r0: float = w[i] * 0.5
		var r1: float = w[i + 1] * 0.5
		var piece := PackedInt32Array()
		var parts: Array[PackedVector2Array] = [_segment_rect(p, w, nrm, i)]
		if i > 0 and _is_area_poly(cut_a[i]):
			parts = _subtract_all(parts, cut_a[i])
		if i + 1 < n - 1 and _is_area_poly(cut_b[i + 1]):
			parts = _subtract_all(parts, cut_b[i + 1])
		var seg_len: float = p[i].distance_to(p[i + 1])
		for poly in parts:
			_emit_quad_part(out_pts, out_cols, out_idx, piece, poly, p[i], dir[i], seg_len, c[i], c[i + 1])
		if i > 0:
			_emit_sector(out_pts, out_cols, out_idx, piece, p[i], r0, mid[i], o_out[i], c[i], half_steps)
		if i + 1 < n - 1:
			_emit_sector(out_pts, out_cols, out_idx, piece, p[i + 1], r1, o_in[i + 1], mid[i + 1], c[i + 1], half_steps)
		out_pieces.append(piece)
	var joints: Array = []
	for k in range(1, n - 1):
		var jr: float = w[k] * 0.5
		joints.append({
			"index": k, "center": p[k], "radius": jr, "outer": p[k] + mid[k] * jr,
			"mid": mid[k], "in_dir": o_in[k], "out_dir": o_out[k],
		})
	out["points"] = out_pts
	out["colors"] = out_cols
	out["indices"] = out_idx
	out["pieces"] = out_pieces
	out["joints"] = joints
	return out

static func _segment_rect(p: Array[Vector2], w: Array[float], nrm: Array[Vector2], i: int) -> PackedVector2Array:
	var r0: float = w[i] * 0.5
	var r1: float = w[i + 1] * 0.5
	var nn: Vector2 = nrm[i]
	return PackedVector2Array([p[i] + nn * r0, p[i] - nn * r0, p[i + 1] - nn * r1, p[i + 1] + nn * r1])

static func _signed_area2(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	var count: int = poly.size()
	for i in range(count):
		var q: Vector2 = poly[i]
		var r: Vector2 = poly[(i + 1) % count]
		a += q.x * r.y - r.x * q.y
	return a

static func _is_area_poly(poly: PackedVector2Array) -> bool:
	return poly.size() >= 3 and absf(_signed_area2(poly)) > 1e-7

static func _clean_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var outp := PackedVector2Array()
	for q in poly:
		if outp.is_empty() or outp[outp.size() - 1].distance_to(q) > EPSILON:
			outp.append(q)
	while outp.size() > 1 and outp[0].distance_to(outp[outp.size() - 1]) <= EPSILON:
		outp.remove_at(outp.size() - 1)
	return outp

# Positive orientation puts the interior on the left of every edge.
static func _oriented(poly: PackedVector2Array) -> PackedVector2Array:
	var outp: PackedVector2Array = _clean_poly(poly)
	if outp.size() >= 3 and _signed_area2(outp) < 0.0:
		outp.reverse()
	return outp

# Intersection of two convex polygons by half-plane clipping.
static func _convex_intersect(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var res: PackedVector2Array = _oriented(a)
	var cb: PackedVector2Array = _oriented(b)
	if res.size() < 3 or cb.size() < 3:
		return PackedVector2Array()
	for i in range(cb.size()):
		var c0: Vector2 = cb[i]
		var c1: Vector2 = cb[(i + 1) % cb.size()]
		var edge: Vector2 = c1 - c0
		if edge.length() <= EPSILON:
			continue
		res = _clip_half_poly(res, c0, edge, 1.0)
		if res.size() < 3:
			return PackedVector2Array()
	return res

# Decomposes convex poly minus convex cut into disjoint convex pieces.
static func _convex_difference(poly: PackedVector2Array, cut: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var remaining: PackedVector2Array = _clean_poly(poly)
	var cc: PackedVector2Array = _oriented(cut)
	if remaining.size() < 3:
		return out
	if cc.size() < 3:
		out.append(remaining)
		return out
	for i in range(cc.size()):
		if remaining.size() < 3:
			break
		var c0: Vector2 = cc[i]
		var c1: Vector2 = cc[(i + 1) % cc.size()]
		var edge: Vector2 = c1 - c0
		if edge.length() <= EPSILON:
			continue
		var outside: PackedVector2Array = _clip_half_poly(remaining, c0, edge, -1.0)
		if _is_area_poly(outside):
			out.append(outside)
		remaining = _clip_half_poly(remaining, c0, edge, 1.0)
	return out

static func _subtract_all(parts: Array[PackedVector2Array], cut: PackedVector2Array) -> Array[PackedVector2Array]:
	if not _is_area_poly(cut):
		return parts
	var out: Array[PackedVector2Array] = []
	for poly in parts:
		out.append_array(_convex_difference(poly, cut))
	return out

# Keeps the part of a polygon where keep * dir.cross(q - origin) >= 0.
static func _clip_half_poly(poly: PackedVector2Array, origin: Vector2, dir: Vector2, keep: float) -> PackedVector2Array:
	var outp := PackedVector2Array()
	var count: int = poly.size()
	if count == 0:
		return outp
	var prev: Vector2 = poly[count - 1]
	var prev_d: float = keep * dir.cross(prev - origin)
	for i in range(count):
		var cur: Vector2 = poly[i]
		var cur_d: float = keep * dir.cross(cur - origin)
		var in_prev: bool = prev_d >= -EPSILON
		var in_cur: bool = cur_d >= -EPSILON
		if in_cur != in_prev:
			var denom: float = prev_d - cur_d
			var t: float = clampf(prev_d / denom, 0.0, 1.0) if absf(denom) > 1e-9 else 0.5
			outp.append(prev.lerp(cur, t))
		if in_cur:
			outp.append(cur)
		prev = cur
		prev_d = cur_d
	return _clean_poly(outp)

static func _emit_quad_part(out_pts: PackedVector2Array, out_cols: PackedColorArray, out_idx: PackedInt32Array, piece: PackedInt32Array, poly: PackedVector2Array, origin: Vector2, dir: Vector2, seg_len: float, c0: Color, c1: Color) -> void:
	var pp: PackedVector2Array = _clean_poly(poly)
	if not _is_area_poly(pp):
		return
	var base: int = out_pts.size()
	for i in range(pp.size()):
		var t: float = clampf((pp[i] - origin).dot(dir) / maxf(seg_len, EPSILON), 0.0, 1.0)
		out_pts.append(pp[i])
		out_cols.append(c0.lerp(c1, t))
	# Convex piece: a triangle fan is always valid.
	for i in range(1, pp.size() - 1):
		out_idx.append(base)
		out_idx.append(base + i)
		out_idx.append(base + i + 1)
		piece.append(base)
		piece.append(base + i)
		piece.append(base + i + 1)

static func _emit_sector(out_pts: PackedVector2Array, out_cols: PackedColorArray, out_idx: PackedInt32Array, piece: PackedInt32Array, center: Vector2, r: float, from_dir: Vector2, to_dir: Vector2, col: Color, steps: int) -> void:
	if r <= EPSILON:
		return
	var ang: float = from_dir.angle_to(to_dir)
	if absf(ang) <= 0.001:
		return
	var a: Vector2 = from_dir
	var b: Vector2 = to_dir
	if ang < 0.0:
		a = to_dir
		b = from_dir
		ang = -ang
	var chord: int = clampi(int(ceil(float(steps) * ang / (PI * 0.5))), 1, steps)
	var base: int = out_pts.size()
	out_pts.append(center)
	out_cols.append(col)
	for j in range(chord + 1):
		out_pts.append(center + a.rotated(ang * float(j) / float(chord)) * r)
		out_cols.append(col)
	for j in range(chord):
		out_idx.append(base)
		out_idx.append(base + 1 + j)
		out_idx.append(base + 2 + j)
		piece.append(base)
		piece.append(base + 1 + j)
		piece.append(base + 2 + j)

# Tilted stamp -----------------------------------------------------------------

static func tilted_stamp_texture(gfx: ArcadeGfx) -> ImageTexture:
	if gfx == null:
		return null
	var lang: String = "en" if (gfx.locale != null and gfx.locale.english) else "fr"
	if _stamp_cache.has(lang):
		return _stamp_cache[lang] as ImageTexture
	var ss: float = float(STAMP_SUPERSAMPLE)
	var w_px: int = int(roundf(STAMP_BOUNDS.size.x * ss))
	var h_px: int = int(roundf(STAMP_BOUNDS.size.y * ss))
	var img := Image.create_empty(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var outer := Color.from_string(STAMP_OUTER, Color.WHITE)
	var inner := Color.from_string(STAMP_INNER, Color.WHITE)
	outer.a = STAMP_ALPHA
	inner.a = STAMP_ALPHA
	_paint_rect(img, Rect2(-50.0, -18.0, 100.0, 36.0), outer)
	_paint_rect(img, Rect2(-48.6, -16.6, 97.2, 33.2), inner)
	_paint_rect(img, Rect2(-46.6, -14.6, 93.2, 0.8), outer)
	_paint_rect(img, Rect2(-46.6, 13.8, 93.2, 0.8), outer)
	for line in STAMP_LINES:
		var t: String = str(line[0])
		var s: float = float(line[4])
		var col := Color.from_string(str(line[3]), Color.WHITE)
		col.a = STAMP_ALPHA
		var x0: float = float(line[1]) - gfx.text_width(t, s) * 0.5
		_paint_pixel_text(img, gfx, t, x0, float(line[2]), s, col)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_stamp_cache[lang] = tex
	return tex

static func draw_tilted_stamp(g: Canvas2D, gfx: ArcadeGfx, x: float, y: float, angle: float) -> void:
	var tex: ImageTexture = tilted_stamp_texture(gfx)
	if g == null or tex == null:
		return
	g.save()
	g.translateXY(x, y)
	g.rotateRad(angle)
	g.image_smoothing = true
	g.draw_image(tex, STAMP_BOUNDS.position.x, STAMP_BOUNDS.position.y, STAMP_BOUNDS.size.x, STAMP_BOUNDS.size.y)
	g.restore()

static func _paint_rect(img: Image, r: Rect2, col: Color) -> void:
	var ss: float = float(STAMP_SUPERSAMPLE)
	var x0: int = clampi(int(roundf((ArcadeGfx.px(r.position.x) - STAMP_BOUNDS.position.x) * ss)), 0, img.get_width())
	var y0: int = clampi(int(roundf((ArcadeGfx.px(r.position.y) - STAMP_BOUNDS.position.y) * ss)), 0, img.get_height())
	var x1: int = clampi(int(roundf((ArcadeGfx.px(r.position.x) + r.size.x - STAMP_BOUNDS.position.x) * ss)), 0, img.get_width())
	var y1: int = clampi(int(roundf((ArcadeGfx.px(r.position.y) + r.size.y - STAMP_BOUNDS.position.y) * ss)), 0, img.get_height())
	if x1 <= x0 or y1 <= y0:
		return
	if col.a >= 0.999:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), Color(col.r, col.g, col.b, 1.0))
		return
	for py in range(y0, y1):
		for px in range(x0, x1):
			img.set_pixel(px, py, _blend_pixel(img.get_pixel(px, py), col))

static func _blend_pixel(dst: Color, src: Color) -> Color:
	var sa: float = src.a
	var out_a: float = sa + dst.a * (1.0 - sa)
	if out_a <= 0.0001:
		return Color(0.0, 0.0, 0.0, 0.0)
	var k: float = dst.a * (1.0 - sa)
	return Color((src.r * sa + dst.r * k) / out_a, (src.g * sa + dst.g * k) / out_a, (src.b * sa + dst.b * k) / out_a, out_a)

static func _paint_pixel_text(img: Image, gfx: ArcadeGfx, t: String, x: float, y: float, s: float, col: Color) -> void:
	var p: String = gfx.plain(gfx.tr_str(t))
	var cx: float = ArcadeGfx.px(x)
	var cy: float = ArcadeGfx.px(y)
	for idx in range(p.length()):
		var ch: String = p[idx]
		if gfx.font_map.has(ch):
			var rows: PackedStringArray = gfx.font_map[ch]
			for j in range(rows.size()):
				var row: String = rows[j]
				for i in range(row.length()):
					if row[i] == "#":
						_paint_rect(img, Rect2(cx + float(i) * s, cy + float(j) * s, s, s), col)
			cx += float(rows[0].length() + 1) * s
		else:
			cx += 3.0 * s
