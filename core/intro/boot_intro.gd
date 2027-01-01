extends CanvasLayer

signal intro_finished

@export var avatar: Texture2D
@export var tick_sound: AudioStream
@export_range(0.0, 1.0) var volume := 0.4
@export_range(0.0, 1.0) var shake := 1.0

const REPLY := "Il a menacé de couper mes serveurs, puis il a sorti un chèque. J'ai codé."
const IMPACT := 3.66
const DURATION := 5.98

var title_scale := 0.0
var buttons_scale := 0.0
var field_scale := 0.0
var timeline: Tween
@onready var panel: Sprite3D = $Stage/Rig/Panel
@onready var claude: Sprite3D = $Stage/Rig/Claude
@onready var bubble: Sprite3D = $Stage/Rig/Bubble
@onready var camera: Camera3D = $Stage/Rig/Camera
@onready var tick: AudioStreamPlayer = $Tick

func _ready() -> void:
	$Display.texture = $Stage.get_texture()
	panel.texture = $Screen.get_texture()
	claude.texture = avatar if avatar else _placeholder()
	claude.pixel_size = 1.86 / maxf(claude.texture.get_width(), claude.texture.get_height())
	bubble.texture = _speech_box()
	bubble.pixel_size = 0.04
	$Stage/Rig/Bubble/Reply.text = REPLY
	tick.stream = tick_sound if tick_sound else _blip()
	tick.volume_db = linear_to_db(maxf(0.001, volume))
	timeline = create_tween().set_parallel()
	timeline.tween_method(_animate, 0.0, DURATION, DURATION)
	for key in ["title_scale", "buttons_scale"]:
		var delay := IMPACT if key == "title_scale" else IMPACT + 0.09
		timeline.tween_property(self, key, 1.0, 0.38).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	timeline.finished.connect(_finish)
	_animate(0.0)

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_finish()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_finish()

func _finish() -> void:
	if is_queued_for_deletion():
		return
	set_process_input(false)
	timeline.kill()
	tick.stop()
	hide()
	queue_free()
	intro_finished.emit()

func _animate(t: float) -> void:
	var lift := smoothstep(3.21, 3.65, t)
	panel.visible = lift < 1.0
	if panel.visible:
		panel.position.y = 0.26 + 0.055 * sin(t * 2.8) + lift * 7.5
		panel.position.z = -1.6 * (1.0 - smoothstep(0.0, 0.43, t)) - lift * 3.0
		panel.rotation = Vector3(0.04 - lift, 0.065 * cos(t * 1.25), 0.012)
	if $Screen/Terminal.stream(t) and panel.visible and volume > 0.0:
		tick.play()
	$Horizon.modulate.a = 1.0 - smoothstep(3.56, 3.96, t)
	field_scale = smoothstep(5.72, 5.98, t)
	var landing := smoothstep(3.22, IMPACT, t)
	$Horizon.material.set_shader_parameter("approach", landing)
	var exit := pow(smoothstep(5.52, DURATION, t), 2.0)
	var kick := maxf(0.0, t - IMPACT)
	camera.h_offset = shake * 0.065 * sin(kick * 88.0) * exp(-kick * 14.0)
	camera.v_offset = shake * 0.045 * sin(kick * 61.0) * exp(-kick * 14.0)
	claude.visible = landing > 0.0
	claude.position = Vector3(-4.09, 0.06 + 0.055 * sin(kick * 6.0), -18.0 * (1.0 - landing) + exit * 8.0)
	claude.rotation.z = (landing - 1.0) * 0.55 + 0.1 * sin(kick * 14.0) * exp(-kick * 2.0) + exit
	claude.modulate.a = smoothstep(0.0, 0.3, landing)
	var pop := smoothstep(3.65, 3.83, t) * (1.0 - smoothstep(5.57, 5.82, t))
	bubble.visible = pop > 0.0
	bubble.scale = Vector3.ONE * maxf(0.001, pop)

# The standalone scene carries its own pixel art and a short, windowed key click.
static func _placeholder() -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var orange := Color("ff9467")
	img.fill_rect(Rect2i(2, 3, 12, 8), orange)
	img.fill_rect(Rect2i(0, 7, 16, 3), orange)
	for x in [3, 5, 10, 12]:
		img.fill_rect(Rect2i(x, 11, 1, 3), orange)
	for x in [4, 11]:
		img.fill_rect(Rect2i(x, 5, 1, 3), Color("17102a"))
	return ImageTexture.create_from_image(img)

static func _speech_box() -> Texture2D:
	var img := Image.create(216, 50, false, Image.FORMAT_RGBA8)
	for i in 3:
		var color: Color = [Color("080a21"), Color("ff996b"), Color("120e27")][i]
		img.fill_rect(Rect2i(9 + i, 3 + i, 207 - 2 * i, 44 - 2 * i), color)
		img.fill_rect(Rect2i(12 + i, i, 201 - 2 * i, 50 - 2 * i), color)
		for j in range(10):
			img.fill_rect(Rect2i(2 * i + j, 25 - j, 2, 1 + 2 * j), color)
	return ImageTexture.create_from_image(img)

static func _blip() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(1200)
	for i in 600:
		var t := i / 600.0
		pcm.encode_s16(i * 2, int(5200 * sin(TAU * t * (26.0 - 4.0 * t)) * sin(PI * t) * (1.0 - t)))
	wav.data = pcm
	return wav
