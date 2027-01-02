extends CanvasLayer

# Standalone 2.5D Boot Intro sequence for Pong AI Overdrive.
# Skippable cleanly from frame 1 (Space / Enter / Left Click), zero external asset
# requirements (all pixel fonts, shaders, voxels, and SFX have built-in fallbacks).
signal intro_finished

const Cfg = preload("intro_config.gd")
const VoxelFactory = preload("voxel_factory.gd")
const PixelFont = preload("pixel_font.gd")
const AssemblyPlan = preload("assembly.gd")

@export var avatar: Texture2D
@export var tick_sound: AudioStream
@export_range(0.0, 1.0) var volume: float = 0.4
@export_range(0.0, 1.0) var shake: float = 1.0

# Optional injection of ArcadeGfx.font_map from main.gd (falls back cleanly under F6).
var glyphs: Dictionary = {}

# Public read-only animation states queried by core/renderer/main_menu.gd for seamless handoff.
var elapsed: float = 0.0
var title_scale: float = 0.0
var subtitle_scale: float = 0.0
var hud_scale: float = 0.0
var arena_scale: float = 0.0
var field_scale: float = 0.0

var timeline: Tween
var _whoosh_played: bool = false

@onready var panel: Sprite3D = $Stage/Rig/Panel
@onready var assembly: AssemblyPlan = $Stage/Rig/Assembly
@onready var claude: Node3D = $Stage/Rig/Claude
@onready var bubble: Sprite3D = $Stage/Rig/Bubble
@onready var camera: Camera3D = $Stage/Rig/Camera
@onready var tick: AudioStreamPlayer = $Tick
@onready var clack: AudioStreamPlayer = $Clack
@onready var whoosh: AudioStreamPlayer = $Whoosh

func _ready() -> void:
	$Display.texture = $Stage.get_texture()
	panel.texture = $Screen.get_texture()
	$Horizon.material.set_shader_parameter("exit_origin", Cfg.PRESENTER_SCREEN_POS_PX / (2.0 * Cfg.VIEWPORT_HALF_PX))

	var factory := VoxelFactory.new()
	claude.build(factory, avatar)
	assembly.build(factory, glyphs)

	var font: Font = PixelFont.make(glyphs)
	$Screen/Terminal.configure(font)
	$Stage/Rig/Panel/Hint.font = font
	$Stage/Rig/Panel/Hint.text = Cfg.SKIP_HINT

	# Scale the complete bubble, including its independent Label3D.
	bubble.texture = _speech_box()
	bubble.position = Cfg.screen_to_world(Cfg.BUBBLE_SCREEN_POS_PX, 18.0)
	$Stage/Rig/Bubble/Reply.font = font
	$Stage/Rig/Bubble/Reply.text = Cfg.CLAUDE_REPLY

	tick.stream = tick_sound if tick_sound else _blip()
	clack.stream = _clack()
	whoosh.stream = _whoosh()
	var vol_db: float = linear_to_db(maxf(0.001, volume))
	tick.volume_db = vol_db
	clack.volume_db = vol_db
	whoosh.volume_db = vol_db - 2.0
	# Play a lush, warm nostalgic retro-console startup chord + shimmer pad during console boot.
	# chainsaw.ogg then slams in brutally right on the 14.39s drop when the menu opens!
	if volume > 0.001:
		var boot_chime := AudioStreamPlayer.new()
		boot_chime.stream = _boot_chime()
		boot_chime.volume_db = vol_db - 1.5
		add_child(boot_chime)
		boot_chime.play()
		boot_chime.finished.connect(boot_chime.queue_free)

	timeline = create_tween().set_parallel()
	timeline.tween_method(_animate, 0.0, Cfg.TOTAL_DURATION_SEC, Cfg.TOTAL_DURATION_SEC)
	timeline.finished.connect(_finish)
	_animate(0.0)

func _input(event: InputEvent) -> void:
	# Always swallow input during console boot; only allow skipping if Cfg.SKIPPABLE is enabled.
	get_viewport().set_input_as_handled()
	if not Cfg.SKIPPABLE or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_finish()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_finish()

func _finish() -> void:
	if is_queued_for_deletion():
		return
	set_process_input(false)
	if timeline != null:
		timeline.kill()
	tick.stop()
	clack.stop()
	whoosh.stop()
	hide()
	queue_free()
	intro_finished.emit()

# Per-letter reveal scale (0..3 for P, O, N, G) with crisp overshoot settle on snap.
func letter_scale(idx: int) -> float:
	if idx < 0 or idx >= 4:
		return 1.0
	var age: float = elapsed - Cfg.DROP_TIMES_SEC[idx]
	if age < 0.0:
		return 0.0
	return 1.0 + 0.22 * sin(age * 24.0) * exp(-age * 13.0)

# Brief white-hot lock-in flash intensity (1 -> 0) right after letter `idx` snaps in.
func letter_flash(idx: int) -> float:
	if idx < 0 or idx >= 4:
		return 0.0
	var age: float = elapsed - Cfg.DROP_TIMES_SEC[idx]
	if age < 0.0 or age > Cfg.LETTER_FLASH_SEC:
		return 0.0
	return 1.0 - (age / Cfg.LETTER_FLASH_SEC)

# The four reveal beats place Play and three consecutive pairs of tiles.
func row_scale(row: int) -> float:
	var age: float = elapsed - Cfg.DROP_TIMES_SEC[6 + row]
	if age < 0.0:
		return 0.0
	var base: float = smoothstep(0.0, Cfg.ROW_SETTLE_DURATION_SEC, age)
	return base + 0.055 * sin(age * 22.0) * exp(-age * 8.0)

# Horizontal slide offset (pixels) for row `row` as it slots smoothly into place.
func row_offset_x(row: int) -> float:
	var age: float = elapsed - Cfg.DROP_TIMES_SEC[6 + row]
	if age < 0.0:
		return Cfg.ROW_SLIDE_DISTANCE_PX
	var settle: float = smoothstep(0.0, Cfg.ROW_SETTLE_DURATION_SEC, age)
	return (1.0 - settle) * Cfg.ROW_SLIDE_DISTANCE_PX

# Brief neon flash pulse on a menu row right as Claude slams it in.
func row_flash(row: int) -> float:
	var age: float = elapsed - Cfg.DROP_TIMES_SEC[6 + row]
	if age < 0.0 or age > Cfg.LETTER_FLASH_SEC:
		return 0.0
	return 1.0 - (age / Cfg.LETTER_FLASH_SEC)

func _animate(t: float) -> void:
	elapsed = t

	# Phase 1 -> 2: Disclaimer terminal floats gently, then cleanly zips/docks into
	# Claude's handheld CLI instead of squashing text flat on screen.
	var panel_in: float = smoothstep(0.0, 0.42, t)
	var dock_u: float = smoothstep(Cfg.TERMINAL_DOCK_START_SEC, Cfg.TERMINAL_DOCK_END_SEC, t)
	panel.visible = dock_u < 1.0
	if panel.visible:
		var rest_pos := Vector3(68.0, -4.0 + 3.0 * sin(t * 2.6), -36.0 * (1.0 - panel_in))
		var dock_pos: Vector3 = claude.position + Vector3(18.0, -4.0, 8.0)
		panel.position = rest_pos.lerp(dock_pos, dock_u * dock_u)
		panel.rotation = Vector3(0.02, -0.065 * (1.0 - dock_u) + 0.025 * cos(t * 1.4), -0.08 * dock_u)
		panel.scale = Vector3.ONE * maxf(0.001, 1.0 - dock_u * dock_u)
		$Stage/Rig/Panel/Hint.modulate.a = 1.0 - smoothstep(Cfg.TERMINAL_DOCK_START_SEC - 0.12, Cfg.TERMINAL_DOCK_START_SEC + 0.08, t)

	var placed_before: int = assembly.built
	assembly.step(t, claude)
	var token_stepped: bool = $Screen/Terminal.stream(t)

	if volume > 0.0:
		if assembly.built > placed_before:
			# Rising pentatonic/harmonic pitch combo as Claude snaps each block in.
			var combo_steps: Array[float] = [0.92, 1.00, 1.12, 1.26, 1.38, 0.86, 1.02, 1.10, 1.19, 1.32]
			clack.pitch_scale = combo_steps[mini(assembly.built - 1, combo_steps.size() - 1)]
			clack.play()
		if token_stepped and panel.visible:
			tick.pitch_scale = 0.96 + 0.08 * fposmod(t * 17.0, 1.0)
			tick.play()
		if t >= Cfg.EXIT_START_SEC and not _whoosh_played:
			_whoosh_played = true
			whoosh.play()

	# Horizon veil lifts smoothly as building begins; exit burst fires on Z-launch.
	var veil: float = 1.0 - smoothstep(Cfg.HORIZON_FADE_START_SEC, Cfg.HORIZON_FADE_END_SEC, t)
	var exit_burst: float = smoothstep(Cfg.EXIT_START_SEC, Cfg.EXIT_END_SEC, t)
	$Horizon.material.set_shader_parameter("veil_alpha", veil)
	$Horizon.material.set_shader_parameter("exit_burst", exit_burst)
	$Horizon.visible = veil > 0.001 or exit_burst > 0.001

	# Menu reveal states synced 1-to-1 with Claude's live placements.
	title_scale = 1.0 if t >= Cfg.DROP_TIMES_SEC[0] else 0.0
	var sub_age: float = t - Cfg.DROP_TIMES_SEC[4]
	subtitle_scale = (smoothstep(0.0, 0.14, sub_age) + 0.10 * sin(sub_age * 24.0) * exp(-sub_age * 10.0)) if sub_age >= 0.0 else 0.0
	hud_scale = smoothstep(0.0, 0.18, sub_age) if sub_age >= 0.0 else 0.0

	var arena_age: float = t - Cfg.DROP_TIMES_SEC[5]
	arena_scale = (smoothstep(0.0, 0.20, arena_age) + 0.04 * sin(arena_age * 22.0) * exp(-arena_age * 9.0)) if arena_age >= 0.0 else 0.0
	field_scale = smoothstep(Cfg.ARENA_CONTENT_IN_START_SEC, Cfg.ARENA_CONTENT_IN_END_SEC, t)

	# Crisp micro camera kick on EVERY single placement (stronger on G, Stamp, and Arena).
	var cam_hx: float = 0.0
	var cam_vy: float = 0.0
	if assembly.built > 0:
		var last_hit_idx: int = assembly.built - 1
		var kick_age: float = maxf(0.0, t - Cfg.DROP_TIMES_SEC[last_hit_idx])
		var amp: float = 1.15 if last_hit_idx in [3, 4, 5] else 0.65
		var decay: float = exp(-kick_age * 18.0)
		cam_hx = shake * amp * Cfg.CAMERA_SHAKE_X_PX * sin(kick_age * 88.0) * decay
		cam_vy = shake * amp * Cfg.CAMERA_SHAKE_Y_PX * sin(kick_age * 63.0) * decay
	camera.h_offset = cam_hx
	camera.v_offset = cam_vy

	# Phase 3 speech bubble: pops cleanly right next to Claude (inside arena, pointer
	# aimed directly at Claude's center-right, zero overlap over buttons or title).
	var bubble_in: float = smoothstep(Cfg.BUBBLE_IN_START_SEC, Cfg.BUBBLE_IN_END_SEC, t)
	var bubble_out: float = 1.0 - smoothstep(Cfg.BUBBLE_OUT_START_SEC, Cfg.BUBBLE_OUT_END_SEC, t)
	var pop: float = bubble_in * bubble_out
	bubble.visible = pop > 0.001
	if bubble.visible:
		var bounce: float = 1.0 + 0.06 * sin((t - Cfg.BUBBLE_IN_START_SEC) * 20.0) * exp(-maxf(0.0, t - Cfg.BUBBLE_IN_START_SEC) * 10.0)
		bubble.scale = Vector3.ONE * maxf(0.001, pop * bounce * Cfg.BUBBLE_SCALE)

# Crisp pixel-art speech bubble with left-pointing tail directly aimed at Claude.
static func _speech_box() -> Texture2D:
	var img := Image.create(224, 52, false, Image.FORMAT_RGBA8)
	for i in 3:
		var color: Color = [Color("07081c"), Color("ff996b"), Color("110d26")][i]
		img.fill_rect(Rect2i(11 + i, 3 + i, 213 - 2 * i, 46 - 2 * i), color)
		img.fill_rect(Rect2i(14 + i, i, 207 - 2 * i, 52 - 2 * i), color)
		for j in range(11):
			img.fill_rect(Rect2i(2 * i + j, 26 - j, 2, 1 + 2 * j), color)
	return ImageTexture.create_from_image(img)

# Procedural lush, warm nostalgic retro-console boot soundscape (~5.2s):
# deep warm analog pad + nostalgic staggered crystal bells (evoking classic 2000s console startup).
static func _boot_chime() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var frames: int = 124800 # 5.20s nostalgic swell & resonant tail
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	# Warm Fmaj9 nostalgic pad (F2, C3, G3, A3, E4) + staggered dreamy bells (A4, C5, E5, G5)
	var pad_f: Array[float] = [87.31, 130.81, 196.0, 220.0, 329.63]
	var bell_f: Array[float] = [440.0, 523.25, 659.25, 783.99]
	for i in frames:
		var sec: float = float(i) / 24000.0
		var pad_env: float = minf(1.0, sec / 0.65) * exp(-maxf(0.0, sec - 1.1) * 0.68)
		var acc: float = 0.0
		for k in pad_f.size():
			var detune: float = 1.0 + (0.003 if k % 2 == 0 else -0.003)
			acc += (sin(TAU * pad_f[k] * sec) + 0.35 * sin(TAU * pad_f[k] * detune * sec)) * (0.14 if k < 2 else 0.09)
		acc *= pad_env
		for b in bell_f.size():
			var bs: float = sec - (0.35 + float(b) * 0.24)
			if bs > 0.0:
				var b_env: float = minf(1.0, bs / 0.025) * exp(-bs * 1.45)
				acc += (sin(TAU * bell_f[b] * bs) + 0.22 * sin(TAU * bell_f[b] * 2.0 * bs)) * b_env * 0.13
		pcm.encode_s16(i * 2, int(clampf(acc, -1.0, 1.0) * 15500.0))
	wav.data = pcm
	return wav

# Procedural crisp mechanical key-tick for token streaming.
static func _blip() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(1080)
	for i in 540:
		var u: float = float(i) / 540.0
		var env: float = sin(PI * u) * (1.0 - u)
		var sample: float = sin(TAU * u * (29.0 - 5.0 * u)) * env
		pcm.encode_s16(i * 2, int(5200.0 * sample))
	wav.data = pcm
	return wav

# Procedural tactile arcade block lock-in clack (punchy low thump + crisp click transient).
static func _clack() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(4400)
	for i in 2200:
		var sec: float = float(i) / 24000.0
		var thump: float = sin(TAU * (132.0 * sec + 6.5 * (1.0 - exp(-sec * 90.0))))
		var snap: float = sin(float(i * i) * 0.041) * exp(-sec * 190.0)
		var tone: float = sin(TAU * 520.0 * sec) * exp(-sec * 42.0) * 0.25
		pcm.encode_s16(i * 2, int(11800.0 * (thump * exp(-sec * 52.0) + snap * 0.45 + tone)))
	wav.data = pcm
	return wav

# Procedural rising synth swoop for Claude's 2.5D Z-exit.
static func _whoosh() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(14400)
	for i in 7200:
		var u: float = float(i) / 7200.0
		var env: float = sin(PI * u) * (1.0 - 0.35 * u)
		var sweep: float = sin(TAU * (180.0 + 620.0 * u * u) * (float(i) / 24000.0))
		var air: float = sin(float(i) * 1.37 + sin(float(i) * 0.19) * 6.0) * 0.22
		pcm.encode_s16(i * 2, int(6800.0 * (sweep * 0.65 + air) * env))
	wav.data = pcm
	return wav
