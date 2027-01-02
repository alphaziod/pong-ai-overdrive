class_name EclatPipeline
extends Node

# Direct port of reference-2/maquette-arcade/eclat.js multi-pass WebGL bloom pipeline:
# scene_vp -> bright (456x256) -> soften(a, 1) -> downsample+blur (114x64) -> soften(b, 2) -> mix.
# When glow_enabled is false (MODE LEGER), all bloom viewports are disabled and raw scene_vp is shown.

const WW: int = 456
const H: int = 256
const BW: int = 114
const BH: int = 64
# Cap internal 2D scene scale on mobile GPUs (Android phones & Switchroot Tegra X1) to stay locked at 60+ FPS.
const MOBILE_MAX_SCENE_SCALE: int = 3

const FLOOR: String = "res://core/arenes/%s.gdshader"

var scene_vp: SubViewport
var floor_vp: SubViewport # the lit arena, two texels per game pixel, drawn under everything
var floor_mat: ShaderMaterial
var floor_rect: TextureRect
var floor_id: String = ""
var floor_full: bool = false
var canvas: Canvas2D
var post_field_copy: BackBufferCopy
var pixelate_rect: ColorRect
var pixelate_mat: ShaderMaterial
var phone_rect: ColorRect
var phone_mat: ShaderMaterial
var night_rect: ColorRect
var night_mat: ShaderMaterial
var hud_canvas: Canvas2D
var pure_canvas: Canvas2D # over the light effects: what is drawn there keeps its exact colours
var glitch_copy: BackBufferCopy
var glitch_rect: ColorRect
var glitch_mat: ShaderMaterial

var _bloom_vps: Array[SubViewport] = []
# LUMIERE MAX: the field without its floor, the rays, two passes to remove the grain. Off, they cost nothing.
var _ray_vps: Array[SubViewport] = []
var _ray_mat: ShaderMaterial
var rays: float = 0.0
var _mix_mat: ShaderMaterial
var _mix_rect: ColorRect
var _raw_rect: ColorRect
var _around: ColorRect
var _around_mat: ShaderMaterial
var view: Rect2 = Rect2(0.0, 0.0, WW, H) # where the game is drawn on screen; smaller during a match
var _glow_enabled: bool = true

func _init() -> void:
	scene_vp = SubViewport.new()
	scene_vp.size = Vector2i(WW * 3, H * 3)
	scene_vp.size_2d_override = Vector2i(WW, H)
	scene_vp.size_2d_override_stretch = true
	scene_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	scene_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(scene_vp)

	floor_vp = SubViewport.new()
	floor_vp.size = Vector2i(WW * 2, 400)
	floor_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	floor_mat = ShaderMaterial.new()
	var lit := ColorRect.new()
	lit.size = Vector2(WW * 2, 400)
	lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit.material = floor_mat
	floor_vp.add_child(lit)
	add_child(floor_vp)
	move_child(floor_vp, 0) # drawn before the scene that shows it
	floor_rect = TextureRect.new()
	floor_rect.texture = floor_vp.get_texture()
	floor_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_rect.position = Vector2(0.0, 46.0)
	floor_rect.size = Vector2(WW, 200.0)
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_rect.visible = false
	scene_vp.add_child(floor_rect)

	canvas = Canvas2D.new()
	scene_vp.add_child(canvas)

	post_field_copy = BackBufferCopy.new()
	post_field_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	post_field_copy.visible = false
	scene_vp.add_child(post_field_copy)

	pixelate_mat = ShaderMaterial.new()
	pixelate_mat.shader = preload("res://core/internlm_pixel.gdshader")
	pixelate_rect = ColorRect.new()
	pixelate_rect.position = Vector2(0.0, 46.0)
	pixelate_rect.size = Vector2(float(WW), 200.0)
	pixelate_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixelate_rect.material = pixelate_mat
	pixelate_rect.visible = false
	scene_vp.add_child(pixelate_rect)

	phone_mat = ShaderMaterial.new()
	phone_mat.shader = preload("res://core/gemma_phone.gdshader")
	phone_rect = ColorRect.new()
	phone_rect.position = Vector2(0.0, 46.0)
	phone_rect.size = Vector2(float(WW), 200.0)
	phone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_rect.material = phone_mat
	phone_rect.visible = false
	scene_vp.add_child(phone_rect)

	night_mat = ShaderMaterial.new()
	night_mat.shader = preload("res://core/abyss.gdshader")
	night_rect = ColorRect.new()
	night_rect.position = Vector2(0.0, 46.0)
	night_rect.size = Vector2(float(WW), 200.0)
	night_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_rect.material = night_mat
	night_rect.visible = false
	scene_vp.add_child(night_rect)

	hud_canvas = Canvas2D.new()
	scene_vp.add_child(hud_canvas)

	glitch_copy = BackBufferCopy.new()
	glitch_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	glitch_copy.visible = false
	scene_vp.add_child(glitch_copy)

	glitch_mat = ShaderMaterial.new()
	glitch_mat.shader = preload("res://core/glitch_strips.gdshader")
	glitch_rect = ColorRect.new()
	glitch_rect.size = Vector2(WW, H)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch_rect.material = glitch_mat
	glitch_rect.visible = false
	scene_vp.add_child(glitch_rect)

	# Pass 1: bright (456x256) - eclat.js:13, 39
	var bright_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/eclat_bright.gdshader"), {"T": scene_vp.get_texture()})
	# Pass 2: soften(a, 1) - eclat.js:32, 39
	var a_h_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/eclat_blur.gdshader"), {"T": bright_vp.get_texture(), "d": Vector2(1.0 / float(WW), 0.0)})
	var a_v_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/eclat_blur.gdshader"), {"T": a_h_vp.get_texture(), "d": Vector2(0.0, 1.0 / float(H))})
	# Pass 3: downsample to b (114x64) + soften(b, 2) - eclat.js:39
	var b0_vp: SubViewport = _make_pass_vp(BW, BH, preload("res://core/eclat_blur.gdshader"), {"T": a_v_vp.get_texture(), "d": Vector2(1.0 / float(WW), 0.0)})
	var b1_h_vp: SubViewport = _make_pass_vp(BW, BH, preload("res://core/eclat_blur.gdshader"), {"T": b0_vp.get_texture(), "d": Vector2(1.0 / float(BW), 0.0)})
	var b1_v_vp: SubViewport = _make_pass_vp(BW, BH, preload("res://core/eclat_blur.gdshader"), {"T": b1_h_vp.get_texture(), "d": Vector2(0.0, 1.0 / float(BH))})
	var b2_h_vp: SubViewport = _make_pass_vp(BW, BH, preload("res://core/eclat_blur.gdshader"), {"T": b1_v_vp.get_texture(), "d": Vector2(2.0 / float(BW), 0.0)})
	var b2_v_vp: SubViewport = _make_pass_vp(BW, BH, preload("res://core/eclat_blur.gdshader"), {"T": b2_h_vp.get_texture(), "d": Vector2(0.0, 2.0 / float(BH))})

	var over_vp := SubViewport.new() # the same canvas as the scene, seen without the floor and the screen effects
	over_vp.size = Vector2i(WW * 2, H * 2)
	over_vp.size_2d_override = Vector2i(WW, H)
	over_vp.size_2d_override_stretch = true
	over_vp.transparent_bg = true
	over_vp.world_2d = scene_vp.world_2d
	over_vp.canvas_cull_mask = 2
	canvas.visibility_layer = 3
	add_child(over_vp)
	_ray_vps.append(over_vp)
	var ray_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/rays.gdshader"), {"S": over_vp.get_texture(), "F": floor_vp.get_texture()}, _ray_vps)
	_ray_mat = (ray_vp.get_child(0) as ColorRect).material
	var g_h_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/rays_blur.gdshader"), {"T": ray_vp.get_texture(), "d": Vector2(1.0 / float(WW), 0.0)}, _ray_vps)
	var g_v_vp: SubViewport = _make_pass_vp(WW, H, preload("res://core/rays_blur.gdshader"), {"T": g_h_vp.get_texture(), "d": Vector2(0.0, 1.0 / float(H))}, _ray_vps)
	for vp in _ray_vps:
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

	# Final display: raw_rect (MODE LEGER) or mix_rect (Normal glow).
	var raw_shader := Shader.new()
	raw_shader.code = "shader_type canvas_item;\nuniform sampler2D T : filter_linear, repeat_disable;\nvoid fragment() { COLOR = texture(T, UV); }\n"
	var raw_mat := ShaderMaterial.new()
	raw_mat.shader = raw_shader
	raw_mat.set_shader_parameter("T", scene_vp.get_texture())
	_raw_rect = ColorRect.new()
	_raw_rect.size = Vector2(WW, H)
	_raw_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raw_rect.material = raw_mat
	_raw_rect.visible = false
	add_child(_raw_rect)

	_mix_mat = ShaderMaterial.new()
	_mix_mat.shader = preload("res://core/eclat_mix.gdshader")
	_mix_mat.set_shader_parameter("T", scene_vp.get_texture())
	_mix_mat.set_shader_parameter("A", a_v_vp.get_texture())
	_mix_mat.set_shader_parameter("B", b2_v_vp.get_texture())
	_mix_mat.set_shader_parameter("G", g_v_vp.get_texture())
	_mix_mat.set_shader_parameter("K", over_vp.get_texture())
	_mix_rect = ColorRect.new()
	_mix_rect.size = Vector2(WW, H)
	_mix_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mix_rect.material = _mix_mat
	add_child(_mix_rect)
	pure_canvas = Canvas2D.new()
	add_child(pure_canvas)

	_around_mat = ShaderMaterial.new()
	_around_mat.shader = preload("res://core/surround.gdshader")
	_around = ColorRect.new()
	_around.size = Vector2(WW, H)
	_around.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_around.material = _around_mat
	add_child(_around)

func _make_pass_vp(w: int, h: int, shader: Shader, params: Dictionary, group: Array[SubViewport] = _bloom_vps) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key, params[key])
	var r := ColorRect.new()
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = mat
	vp.add_child(r)
	add_child(vp)
	group.append(vp)
	return vp

func set_glow_enabled(enabled: bool) -> void:
	if _glow_enabled == enabled:
		return
	_glow_enabled = enabled
	var mode: SubViewport.UpdateMode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	for vp in _bloom_vps:
		vp.render_target_update_mode = mode
	_mix_rect.visible = enabled
	_raw_rect.visible = not enabled

# k: how strong; 0 turns the rays off. balls: positions in the picture, strength, 1 when smashed.
func set_rays(k: float, balls: PackedVector4Array = PackedVector4Array()) -> void:
	if (k > 0.0) != (rays > 0.0):
		for vp in _ray_vps:
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if k > 0.0 else SubViewport.UPDATE_DISABLED
	rays = k
	_mix_mat.set_shader_parameter("rays", k)
	if k <= 0.0:
		return
	_ray_mat.set_shader_parameter("balls", balls)
	_ray_mat.set_shader_parameter("rows", Vector2(0.0, 256.0) if floor_full else Vector2(46.0, 246.0))
	_ray_mat.set_shader_parameter("f_area", Vector2(floor_rect.position.y, floor_rect.size.y))

# Intentional (owner): same page as the web version, arcade.js fit(): the game fills the window at 98.5 %.
# move: the shake of the picture (box_move). The mouse ignores it.
func set_view(k: float, move: Vector4 = Vector4(0.0, 0.0, 1.0, 0.0)) -> void:
	var size := Vector2(WW, H) * k
	view = Rect2((Vector2(WW, H) - size) * 0.5, size)
	for r in [_mix_rect, _raw_rect]:
		r.size = view.size
		r.pivot_offset = view.size * 0.5
		r.position = view.position + Vector2(move.x, move.y)
		r.scale = Vector2(move.z, move.z)
		r.rotation = move.w
	var mid: Vector2 = view.get_center() + Vector2(move.x, move.y)
	pure_canvas.transform = Transform2D(move.w, Vector2.ONE * k * move.z, 0.0, mid) * Transform2D(0.0, Vector2(WW, H) * -0.5)
	_around_mat.set_shader_parameter("box", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))
	_around_mat.set_shader_parameter("move", move)

# From the screen to the game, whatever the size of the arena.
func to_game(at: Vector2) -> Vector2:
	return (at - view.position) / view.size * Vector2(WW, H)

func sync_scene_resolution(win_size: Vector2i, part: float = 1.0) -> void:
	var max_scale: int = MOBILE_MAX_SCENE_SCALE if (OS.has_feature("android") or OS.has_feature("mobile")) else 6
	var scale_k: int = clampi(int(ceilf(part * minf(float(win_size.x) / float(WW), float(win_size.y) / float(H)) - 0.01)), 2, max_scale)
	var target := Vector2i(WW * scale_k, H * scale_k)
	if scene_vp.size != target:
		scene_vp.size = target

# The floor of this boss; "" = none (menu, normal Pong, MODE LEGER).
var floor_face: Texture2D
func set_floor(ai_id: String, face: Texture2D = null, tint: Color = Color.WHITE, full: bool = false) -> void:
	if ai_id == floor_id and full == floor_full:
		if floor_rect.visible and floor_face != face: # same boss, another map: its picture
			floor_mat.set_shader_parameter("face", face)
		floor_face = face
		return
	floor_face = face
	floor_id = ai_id
	floor_full = full
	floor_rect.visible = not ai_id.is_empty()
	floor_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if floor_rect.visible else SubViewport.UPDATE_DISABLED
	if floor_rect.visible:
		var top: float = 0.0 if full else 46.0
		var high: float = float(H) if full else 200.0
		floor_vp.size = Vector2i(WW * 2, int(high) * 2)
		(floor_vp.get_child(0) as ColorRect).size = Vector2(floor_vp.size)
		floor_rect.position = Vector2(0.0, top)
		floor_rect.size = Vector2(WW, high)
		floor_mat.shader = load(FLOOR % ai_id)
		floor_mat.set_shader_parameter("area", Vector2(top, high))
		floor_mat.set_shader_parameter("face", face)
		floor_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))

func light_floor(values: Dictionary) -> void:
	for key in values:
		floor_mat.set_shader_parameter(key, values[key])

func set_pixelate(enabled: bool, block_k: float = 10.0) -> void:
	pixelate_rect.visible = enabled
	if enabled:
		pixelate_mat.set_shader_parameter("block_k", block_k)
	post_field_copy.visible = pixelate_rect.visible or phone_rect.visible

func set_phone(enabled: bool, phone_k: float = 0.0, phone_a: float = 0.0) -> void:
	phone_rect.visible = enabled
	if enabled:
		phone_mat.set_shader_parameter("phone_k", phone_k)
		phone_mat.set_shader_parameter("phone_a", phone_a)
	post_field_copy.visible = pixelate_rect.visible or phone_rect.visible

# DeepSeek's lantern. Positions in the match; the picture starts 28 px more to the left.
func set_night(k: float, lamp: Vector2, reach: float, balls: Array[Vector3], seen: float = 0.36, paddles := Vector2.ZERO) -> void:
	night_rect.visible = k > 0.0
	if k <= 0.0:
		return
	var side := Vector2(ArcadeGfx.SIDE, 0.0)
	var spots := PackedVector2Array()
	for b in balls:
		if b.z > 0.0:
			spots.append(Vector2(b.x, b.y) + side)
	night_mat.set_shader_parameter("ball_count", spots.size())
	while spots.size() < 4:
		spots.append(Vector2(-99.0, -99.0))
	night_mat.set_shader_parameter("balls", spots)
	night_mat.set_shader_parameter("lamp", lamp + side)
	night_mat.set_shader_parameter("reach", reach)
	night_mat.set_shader_parameter("seen", seen)
	night_mat.set_shader_parameter("paddles", paddles)
	night_mat.set_shader_parameter("night", k)

func update_uniforms(rings: Array[Vector4], lights: Array[Vector3], light_colors: Array[Vector3], heat: float, split: float, now: float) -> void:
	var strips: Array[Vector4] = []
	for s in canvas.copy_strips:
		strips.append(s)
	for s in hud_canvas.copy_strips:
		strips.append(s)
	if strips.is_empty():
		glitch_copy.visible = false
		glitch_rect.visible = false
	else:
		glitch_copy.visible = true
		glitch_rect.visible = true
		var padded: Array[Vector4] = []
		for i in range(16):
			padded.append(strips[i] if i < strips.size() else Vector4.ZERO)
		glitch_mat.set_shader_parameter("strip_count", mini(16, strips.size()))
		glitch_mat.set_shader_parameter("strips", padded)
	if not _glow_enabled:
		return
	_mix_mat.set_shader_parameter("R", rings)
	_mix_mat.set_shader_parameter("L", lights)
	_mix_mat.set_shader_parameter("C", light_colors)
	_mix_mat.set_shader_parameter("heat", heat)
	_mix_mat.set_shader_parameter("split", split)
	_mix_mat.set_shader_parameter("rows", Vector2(0.0, 256.0) if floor_full else Vector2(46.0, 247.0))
	_mix_mat.set_shader_parameter("t", fmod(now, 1000.0))
