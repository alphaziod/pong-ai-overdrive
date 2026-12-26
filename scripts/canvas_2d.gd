class_name Canvas2D
extends Node2D

# Minimal Canvas 2D layer matching the JS 2D context `g` used by reference-2.
# Supports transform stack, globalAlpha, fill/stroke paths, clip polygons,
# source-over / lighter (additive) / difference composites, and smooth/nearest images.

var global_alpha: float = 1.0
var fill_style: Color = Color.WHITE
var stroke_style: Color = Color.WHITE
var line_width: float = 1.0
var line_dash: Array[float] = []
var composite: String = "source-over"
var image_smoothing: bool = false

var _xform: Transform2D = Transform2D.IDENTITY
var squeeze: float = 1.0 # the field is wider than high: round things and letters are not
var _clip_poly: PackedVector2Array = PackedVector2Array()
var _stack: Array[Dictionary] = []
var _path: PackedVector2Array = PackedVector2Array()
var _path_closed: bool = false
var _pen: Vector2 = Vector2.ZERO
var _has_pen: bool = false

var _rids: Array[RID] = []
var _rid_used: int = 0
var _active_rid: RID = RID()
var _active_comp: String = ""
var _active_smooth: bool = false
var solid: bool = false # LUMIERE MAX: what is drawn now shines and stops the rays (paddles, balls, tricks; never the texts)
var _active_solid: bool = false
var _add_mat: CanvasItemMaterial
var _diff_mat: ShaderMaterial
var _color_cache: Dictionary = {}

# Screen-copy strips queued by J.glitch and tear() for the post-2D strip shader.
var copy_strips: Array[Vector4] = []
var copy_clip_y: Vector2 = Vector2(0.0, 256.0)

func _init() -> void:
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var diff_shader := Shader.new()
	diff_shader.code = "shader_type canvas_item;\nuniform sampler2D st : hint_screen_texture, filter_nearest;\nvoid fragment() { vec3 s = texture(st, SCREEN_UV).rgb; COLOR = vec4(abs(s - COLOR.rgb), COLOR.a); }\n"
	_diff_mat = ShaderMaterial.new()
	_diff_mat.shader = diff_shader
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = load("res://scripts/osu_disc.gdshader")
	_rift_mat = ShaderMaterial.new()
	_rift_mat.shader = load("res://scripts/rift.gdshader")

var _disc_mat: ShaderMaterial
var _rift_mat: ShaderMaterial
var _path_mats: Array[ShaderMaterial] = [] # one per slider on the screen
var _path_used: int = 0

# A disc in the colour of a combo (osu_disc.gdshader), under a circle of the skin.
func disc(x: float, y: float, r: float, col_val: Variant) -> void:
	var col: Color = _eff_color(parse_color(col_val))
	if col.a <= 0.0005:
		return
	var before: String = composite
	composite = "disc"
	var rid: RID = _ensure_rid(false)
	composite = before
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_rect(rid, Rect2(x - r * 1.6, y - r * 1.6, r * 3.2, r * 3.2), col)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

# A hole in the world (rift.gdshader), open from 0 to 1.
func rift(x: float, y: float, r: float, open: float, col_val: Variant) -> void:
	if open <= 0.01:
		return
	var col: Color = parse_color(col_val)
	col.a = clampf(open, 0.0, 1.0)
	var before: String = composite
	composite = "rift"
	var rid: RID = _ensure_rid(false)
	composite = before
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_rect(rid, Rect2(x - r * 1.5, y - r * 1.5, r * 3.0, r * 3.0), col)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

# The body of an osu slider, in one piece (osu_slider.gdshader).
func slider_body(pts: PackedVector2Array, width: float, border: Color) -> void:
	if pts.size() < 2 or global_alpha <= 0.0005:
		return
	var few: PackedVector2Array = pts
	if pts.size() > 64:
		var line: Array[Vector2] = []
		line.assign(Array(pts))
		var off: float = 0.03
		while line.size() > 64: # never a corner lost: only the points that matter the least
			line = MapPack._thin(line, off)
			off *= 1.6
		few = PackedVector2Array(line)
	var box := Rect2(few[0], Vector2.ZERO)
	for p in few:
		box = box.expand(p)
	box = box.grow(width * 0.5 + 2.0)
	if _path_used >= _path_mats.size():
		var fresh := ShaderMaterial.new()
		fresh.shader = load("res://scripts/osu_slider.gdshader")
		_path_mats.append(fresh)
	var mat: ShaderMaterial = _path_mats[_path_used]
	var before: String = composite
	composite = "path%d" % _path_used
	_path_used += 1
	var count: int = few.size()
	few.resize(64)
	mat.set_shader_parameter("pts", few)
	mat.set_shader_parameter("n", count)
	mat.set_shader_parameter("box", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
	mat.set_shader_parameter("wide", width)
	mat.set_shader_parameter("border", border)
	var rid: RID = _ensure_rid(false)
	RenderingServer.canvas_item_set_material(rid, mat.get_rid())
	composite = before
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_rect(rid, box, Color(1.0, 1.0, 1.0, clampf(global_alpha, 0.0, 1.0)))
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

func _exit_tree() -> void:
	for rid in _rids:
		if rid.is_valid():
			RenderingServer.free_rid(rid)
	_rids.clear()

func begin_frame() -> void:
	for i in range(_rid_used):
		RenderingServer.canvas_item_clear(_rids[i])
	_rid_used = 0
	_path_used = 0
	_active_rid = RID()
	_active_comp = ""
	_active_smooth = false
	solid = false
	_stack.clear()
	_path = PackedVector2Array()
	_clip_poly = PackedVector2Array()
	_xform = Transform2D.IDENTITY
	global_alpha = 1.0
	fill_style = Color.WHITE
	stroke_style = Color.WHITE
	line_width = 1.0
	line_dash.clear()
	composite = "source-over"
	image_smoothing = false
	copy_strips.clear()
	copy_clip_y = Vector2(0.0, 256.0)

func _ensure_rid(need_smooth: bool) -> RID:
	if _active_rid.is_valid() and _active_comp == composite and _active_smooth == need_smooth and _active_solid == solid:
		return _active_rid
	var rid: RID
	if _rid_used < _rids.size():
		rid = _rids[_rid_used]
	else:
		rid = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(rid, get_canvas_item())
		_rids.append(rid)
	RenderingServer.canvas_item_set_draw_index(rid, _rid_used)
	_rid_used += 1
	if composite == "lighter":
		RenderingServer.canvas_item_set_material(rid, _add_mat.get_rid())
	elif composite == "difference":
		RenderingServer.canvas_item_set_material(rid, _diff_mat.get_rid())
	elif composite == "disc":
		RenderingServer.canvas_item_set_material(rid, _disc_mat.get_rid())
	elif composite == "rift":
		RenderingServer.canvas_item_set_material(rid, _rift_mat.get_rid())
	else:
		RenderingServer.canvas_item_set_material(rid, RID())
	var filt: int = RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if need_smooth else RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	RenderingServer.canvas_item_set_default_texture_filter(rid, filt)
	RenderingServer.canvas_item_set_visibility_layer(rid, 3 if solid else 1)
	_active_solid = solid
	_active_rid = rid
	_active_comp = composite
	_active_smooth = need_smooth
	return rid

func parse_color(c: Variant) -> Color:
	if c is Color:
		return c
	var s: String = str(c)
	if _color_cache.has(s):
		return _color_cache[s]
	var col: Color
	if s.begins_with("hsl("):
		var inner: String = s.substr(4, s.length() - 5).replace(",", " ").replace("%", "")
		var parts: PackedStringArray = inner.split(" ", false)
		var h: float = fposmod(float(parts[0]), 360.0) / 360.0
		var sat: float = float(parts[1]) / 100.0
		var lit: float = float(parts[2]) / 100.0
		col = _hsl_to_rgb(h, sat, lit)
	else:
		col = Color.from_string(s, Color.WHITE)
	_color_cache[s] = col
	return col

static func _hsl_to_rgb(h: float, s: float, l: float) -> Color:
	var q: float = l * (1.0 + s) if l < 0.5 else l + s - l * s
	var p: float = 2.0 * l - q
	return Color(_hue2rgb(p, q, h + 1.0 / 3.0), _hue2rgb(p, q, h), _hue2rgb(p, q, h - 1.0 / 3.0), 1.0)

static func _hue2rgb(p: float, q: float, t: float) -> float:
	var u: float = fposmod(t, 1.0)
	if u < 1.0 / 6.0:
		return p + (q - p) * 6.0 * u
	if u < 0.5:
		return q
	if u < 2.0 / 3.0:
		return p + (q - p) * (2.0 / 3.0 - u) * 6.0
	return p

func set_fill(c: Variant) -> void:
	fill_style = parse_color(c)

func set_stroke(c: Variant) -> void:
	stroke_style = parse_color(c)

func _eff_color(base: Color) -> Color:
	return Color(base.r, base.g, base.b, base.a * clampf(global_alpha, 0.0, 1.0))

func save() -> void:
	_stack.append({
		"xform": _xform,
		"squeeze": squeeze,
		"alpha": global_alpha,
		"fill": fill_style,
		"stroke": stroke_style,
		"lw": line_width,
		"dash": line_dash.duplicate(),
		"comp": composite,
		"smooth": image_smoothing,
		"clip": _clip_poly.duplicate(),
	})

func restore() -> void:
	if _stack.is_empty():
		return
	var st: Dictionary = _stack.pop_back()
	_xform = st["xform"]
	squeeze = st["squeeze"]
	global_alpha = st["alpha"]
	fill_style = st["fill"]
	stroke_style = st["stroke"]
	line_width = st["lw"]
	line_dash = st["dash"]
	composite = st["comp"]
	image_smoothing = st["smooth"]
	_clip_poly = st["clip"]

func setTransform(a: float, b: float, c: float, d: float, e: float, f: float) -> void:
	_xform = Transform2D(Vector2(a, b), Vector2(c, d), Vector2(e, f))

func translateXY(tx: float, ty: float) -> void:
	_xform = _xform * Transform2D(0.0, Vector2(tx, ty))

func rotateRad(angle: float) -> void:
	_xform = _xform * Transform2D(angle, Vector2.ZERO)

func scaleXY(sx: float, sy: float) -> void:
	_xform = _xform * Transform2D(Vector2(sx, 0.0), Vector2(0.0, sy), Vector2.ZERO)

# Widens the drawing around x = mid. Undone by restore().
func widen(mid: float, k: float) -> void:
	translateXY(mid, 0.0)
	scaleXY(k, 1.0)
	translateXY(-mid, 0.0)
	squeeze = k

# What follows keeps its proportions around this point. Undone by restore().
func unwiden(x: float, y: float) -> void:
	if squeeze == 1.0:
		return
	var here: Vector2 = _xform * Vector2(x, y)
	var a := Vector2(_xform.x.x / squeeze, _xform.x.y)
	var b := Vector2(_xform.y.x / squeeze, _xform.y.y)
	_xform = Transform2D(a, b, here - a * x - b * y)
	squeeze = 1.0

func begin_path() -> void:
	_path = PackedVector2Array()
	_path_closed = false
	_has_pen = false

func move_to(x: float, y: float) -> void:
	_pen = Vector2(x, y)
	_has_pen = true
	_path.append(_xform * _pen)

func line_to(x: float, y: float) -> void:
	_pen = Vector2(x, y)
	_has_pen = true
	_path.append(_xform * _pen)

func quadratic_curve_to(cpx: float, cpy: float, x: float, y: float) -> void:
	var p0: Vector2 = _pen if _has_pen else Vector2(x, y)
	var p1 := Vector2(cpx, cpy)
	var p2 := Vector2(x, y)
	var steps: int = 12
	for i in range(1, steps + 1):
		var t: float = float(i) / steps
		var u: float = 1.0 - t
		var pt: Vector2 = u * u * p0 + 2.0 * u * t * p1 + t * t * p2
		_path.append(_xform * pt)
	_pen = p2
	_has_pen = true

func rect_path(x: float, y: float, w: float, h: float) -> void:
	_path.append(_xform * Vector2(x, y))
	_path.append(_xform * Vector2(x + w, y))
	_path.append(_xform * Vector2(x + w, y + h))
	_path.append(_xform * Vector2(x, y + h))
	_pen = Vector2(x, y)
	_has_pen = true

func arc(cx: float, cy: float, r: float, start_a: float, end_a: float) -> void:
	ellipse(cx, cy, r, r, 0.0, start_a, end_a)

func ellipse(cx: float, cy: float, rx: float, ry: float, rot: float, start_a: float, end_a: float) -> void:
	var span: float = end_a - start_a
	var full: bool = absf(span) >= TAU - 0.01
	_path_closed = full
	var max_r: float = maxf(absf(rx), absf(ry))
	var segs: int = clampi(int(ceilf(absf(span) * maxf(4.0, max_r * 1.4))), 12, 48)
	var cr: float = cos(rot)
	var sr: float = sin(rot)
	var count: int = segs if full else (segs + 1)
	var c: Vector2 = _xform * Vector2(cx, cy)
	for i in range(count):
		var a: float = start_a + (TAU * float(i) / float(segs) if full else span * float(i) / float(segs))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var pt: Vector2 = _xform.basis_xform(Vector2(lx * cr - ly * sr, lx * sr + ly * cr))
		_path.append(c + Vector2(pt.x / squeeze, pt.y))
	_pen = Vector2(cx + cos(end_a) * rx * cr - sin(end_a) * ry * sr, cy + cos(end_a) * rx * sr + sin(end_a) * ry * cr)
	_has_pen = true

func round_rect(x: float, y: float, w: float, h: float, radius: float) -> void:
	var r: float = clampf(radius, 0.0, minf(absf(w), absf(h)) * 0.5)
	if r <= 0.05:
		rect_path(x, y, w, h)
		return
	var segs: int = 6
	var corners: Array = [
		[x + w - r, y + r, -PI * 0.5, 0.0],
		[x + w - r, y + h - r, 0.0, PI * 0.5],
		[x + r, y + h - r, PI * 0.5, PI],
		[x + r, y + r, PI, PI * 1.5],
	]
	for corner in corners:
		var ccx: float = corner[0]
		var ccy: float = corner[1]
		var a0: float = corner[2]
		var a1: float = corner[3]
		for i in range(segs + 1):
			var a: float = lerpf(a0, a1, float(i) / segs)
			_path.append(_xform * Vector2(ccx + cos(a) * r, ccy + sin(a) * r))
	_pen = Vector2(x + r, y)
	_has_pen = true

func clip() -> void:
	if _path.size() < 3:
		return
	if _clip_poly.is_empty():
		_clip_poly = _path.duplicate()
	else:
		var inter: Array[PackedVector2Array] = Geometry2D.intersect_polygons(_clip_poly, _path)
		_clip_poly = inter[0] if not inter.is_empty() else PackedVector2Array()

func _clean_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in poly:
		if out.is_empty() or out[out.size() - 1].distance_squared_to(pt) > 0.0025:
			out.append(pt)
	while out.size() >= 2 and out[out.size() - 1].distance_squared_to(out[0]) <= 0.0025:
		out.resize(out.size() - 1)
	return out

func _draw_poly_raw(poly: PackedVector2Array, col: Color) -> void:
	var clean: PackedVector2Array = _clean_poly(poly)
	if clean.size() < 3 or col.a <= 0.0005:
		return
	var rid: RID = _ensure_rid(false)
	var colors := PackedColorArray([col])
	if _clip_poly.is_empty():
		_add_poly(rid, clean, colors)
	else:
		var clipped: Array[PackedVector2Array] = Geometry2D.intersect_polygons(clean, _clip_poly)
		for part in clipped:
			var cp: PackedVector2Array = _clean_poly(part)
			if cp.size() >= 3:
				_add_poly(rid, cp, colors)

# A flat or crossed shape cannot be cut into triangles, and the engine then draws nothing at all: draw its outline hull instead.
func _add_poly(rid: RID, points: PackedVector2Array, colors: PackedColorArray) -> void:
	var cut: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if cut.is_empty():
		points = Geometry2D.convex_hull(points)
		if points.size() > 1 and points[0] == points[points.size() - 1]:
			points.remove_at(points.size() - 1)
		cut = Geometry2D.triangulate_polygon(points) if points.size() >= 3 else PackedInt32Array()
		if cut.is_empty():
			return
	RenderingServer.canvas_item_add_triangle_array(rid, cut, points, colors)

func fill() -> void:
	_draw_poly_raw(_path, _eff_color(fill_style))

func set_line_dash(dash: Array) -> void:
	line_dash.clear()
	for v in dash:
		line_dash.append(float(v))

func stroke() -> void:
	if _path.size() < 2:
		return
	var col: Color = _eff_color(stroke_style)
	if col.a <= 0.0005:
		return
	var rid: RID = _ensure_rid(false)
	var sx: float = _xform.get_scale().x
	var lw: float = maxf(0.5, line_width * absf(sx))
	var pts: PackedVector2Array = _path
	if _path_closed:
		pts = _path.duplicate()
		pts.append(_path[0])
	if line_dash.size() >= 2 and line_dash[0] > 0.0 and line_dash[1] > 0.0:
		var scale_f: float = maxf(0.01, absf(sx))
		var on_len: float = line_dash[0] * scale_f
		var off_len: float = line_dash[1] * scale_f
		var cycle: float = on_len + off_len
		var dist: float = 0.0
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg_len: float = a.distance_to(b)
			if seg_len < 0.001:
				continue
			var dir: Vector2 = (b - a) / seg_len
			var pos: float = 0.0
			while pos < seg_len:
				var phase: float = fposmod(dist + pos, cycle)
				if phase < on_len:
					var take: float = minf(on_len - phase, seg_len - pos)
					RenderingServer.canvas_item_add_line(rid, a + dir * pos, a + dir * (pos + take), col, lw, true)
					pos += take
				else:
					pos += minf(cycle - phase, seg_len - pos)
			dist += seg_len
		return
	RenderingServer.canvas_item_add_polyline(rid, pts, PackedColorArray([col]), lw, true)

func stroke_round_polyline(pts: PackedVector2Array, width: float, col_val: Variant) -> void:
	if pts.is_empty():
		return
	var col: Color = _eff_color(parse_color(col_val))
	if col.a <= 0.0005:
		return
	var rid: RID = _ensure_rid(false)
	var sx: float = maxf(0.01, absf(_xform.get_scale().x))
	var lw: float = maxf(0.5, width * sx)
	var r: float = lw * 0.5
	var xpts := PackedVector2Array()
	xpts.resize(pts.size())
	for i in range(pts.size()):
		xpts[i] = _xform * pts[i]
	if xpts.size() >= 2:
		RenderingServer.canvas_item_add_polyline(rid, xpts, PackedColorArray([col]), lw, true)
	for pt in xpts:
		RenderingServer.canvas_item_add_circle(rid, pt, r, col)

func fill_rect(x: float, y: float, w: float, h: float) -> void:
	if w <= 0.0 or h <= 0.0:
		return
	var col: Color = _eff_color(fill_style)
	if col.a <= 0.0005:
		return
	if _clip_poly.is_empty() and is_zero_approx(_xform.x.y) and is_zero_approx(_xform.y.x) and _xform.x.x > 0.0 and _xform.y.y > 0.0:
		var rid: RID = _ensure_rid(false)
		var p0: Vector2 = _xform * Vector2(x, y)
		var sz := Vector2(w * _xform.x.x, h * _xform.y.y)
		RenderingServer.canvas_item_add_rect(rid, Rect2(p0, sz), col)
		return
	var poly := PackedVector2Array([
		_xform * Vector2(x, y),
		_xform * Vector2(x + w, y),
		_xform * Vector2(x + w, y + h),
		_xform * Vector2(x, y + h),
	])
	_draw_poly_raw(poly, col)

func stroke_rect(x: float, y: float, w: float, h: float) -> void:
	begin_path()
	move_to(x, y)
	line_to(x + w, y)
	line_to(x + w, y + h)
	line_to(x, y + h)
	line_to(x, y)
	stroke()

func draw_image(tex: Texture2D, dx: float, dy: float, dw: float = -1.0, dh: float = -1.0) -> void:
	if tex == null:
		return
	var col := Color(1.0, 1.0, 1.0, clampf(global_alpha, 0.0, 1.0))
	if col.a <= 0.0005:
		return
	var tw: float = float(tex.get_width()) if dw < 0.0 else dw
	var th: float = float(tex.get_height()) if dh < 0.0 else dh
	var rid: RID = _ensure_rid(image_smoothing)
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_texture_rect(rid, Rect2(dx, dy, tw, th), tex.get_rid(), false, col)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

func draw_image_tinted(tex: Texture2D, dx: float, dy: float, dw: float, dh: float, tint: Variant) -> void:
	if tex == null:
		return
	var base: Color = parse_color(tint) if tint != null else Color.WHITE
	var col := Color(base.r, base.g, base.b, base.a * clampf(global_alpha, 0.0, 1.0))
	if col.a <= 0.0005:
		return
	var tw: float = float(tex.get_width()) if dw < 0.0 else dw
	var th: float = float(tex.get_height()) if dh < 0.0 else dh
	var rid: RID = _ensure_rid(image_smoothing)
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_texture_rect(rid, Rect2(dx, dy, tw, th), tex.get_rid(), false, col)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

# Letters come from one white picture: one call per letter. Empty RID = cut or invisible, draw it the slow way.
func letters_begin(tex: Texture2D) -> RID:
	if not _clip_poly.is_empty() or tex == null:
		return RID()
	var rid: RID = _ensure_rid(false)
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	return rid

func letters_end(rid: RID) -> void:
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

func draw_image_region(tex: Texture2D, sx: float, sy: float, sw: float, sh: float, dx: float, dy: float, dw: float, dh: float) -> void:
	if tex == null:
		return
	var col := Color(1.0, 1.0, 1.0, clampf(global_alpha, 0.0, 1.0))
	if col.a <= 0.0005:
		return
	var rid: RID = _ensure_rid(image_smoothing)
	RenderingServer.canvas_item_add_set_transform(rid, _xform)
	RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(dx, dy, dw, dh), tex.get_rid(), Rect2(sx, sy, sw, sh), col)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

func add_copy_strip(y: float, h: float, dx: float, x_min: float = -28.0, x_max: float = 428.0) -> void:
	if copy_strips.size() < 16:
		copy_strips.append(Vector4(y, h, dx, (x_min + 28.0) * 1000.0 + (x_max + 28.0)))
