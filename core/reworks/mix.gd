extends RefCounted

var core_filter := AudioEffectLowPassFilter.new()
var clips: Dictionary = {}
var layers: Dictionary = {}
var variation := 19000.0

static func bus(label: String) -> int:
	var idx := AudioServer.get_bus_index(label)
	if idx < 0:
		idx = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(idx, label)
		AudioServer.set_bus_send(idx, "Master")
	return idx

func mount() -> void:
	bus("SFX_Boss")
	bus("Ambience")
	core_filter.cutoff_hz = 19000
	core_filter.resonance = 0.1
	AudioServer.add_bus_effect(bus("SFX_Core"), core_filter)

func reset() -> void:
	var idx := bus("SFX_Core")
	for j in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx,j) == core_filter:
			AudioServer.remove_bus_effect(idx,j)
			break
	AudioServer.set_bus_volume_db(bus("Ambience"),0)

func load_room(id: String) -> void:
	clips.clear()
	layers = load("res://bosses/%s/sfx/layers.gd" % id).EVENTS
	for list in layers.values():
		for sound in list:
			if not clips.has(sound):
				clips[sound] = load("res://bosses/%s/sfx/%s.wav" % [id, sound])

func strike(board: PongSoundBoard, kind: String, data: Dictionary) -> void:
	var cue: String = data.get("cue",kind)
	if board.muted or (board.bank != null and (board.bank.muted or board.bank.master_vol <= 0.001)):
		return
	var levels: Dictionary = layers.get(cue,{})
	for sound in levels:
		var player := board._next()
		player.bus = "SFX_Boss"
		player.stream = clips[sound]
		player.pitch_scale = 1.0 if cue in ["hiss","squeeze"] else randf_range(.96,1.04)
		player.volume_db = levels[sound]
		player.play()

func update(dt: float, duck: float, in_duel: bool) -> void:
	variation = lerpf(variation,19000,1-exp(-dt*12))
	core_filter.cutoff_hz = 19000 if in_duel else variation
	# Arena beds measured ~31 dB below the song. Bring the texture up without riding the music.
	AudioServer.set_bus_volume_db(bus("Ambience"), 14.0 if in_duel else linear_to_db(maxf(0.1,duck)))
