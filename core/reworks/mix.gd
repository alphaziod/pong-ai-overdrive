extends RefCounted

var effects: Dictionary = {}
var clips: Dictionary = {}
var layers: Dictionary = {}
var cutoff := 19000.0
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
	for name in ["SFX_Core", "SFX_Boss", "Ambience"]:
		var idx := bus(name)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 19000
		lp.resonance = 0.1
		AudioServer.add_bus_effect(idx, lp)
		effects[name] = lp

func reset() -> void:
	for id in effects:
		var idx := bus(id)
		for j in range(AudioServer.get_bus_effect_count(idx)-1, -1, -1):
			if AudioServer.get_bus_effect(idx,j) == effects[id]:
				AudioServer.remove_bus_effect(idx,j)
	AudioServer.set_bus_volume_db(bus("Ambience"),0)
	effects.clear()

func load_room(id: String) -> void:
	clips.clear()
	layers = load("res://bosses/%s/sfx/layers.gd" % id).EVENTS
	for list in layers.values():
		for sound in list:
			if not clips.has(sound):
				clips[sound] = load("res://bosses/%s/sfx/%s.wav" % [id, sound])

func strike(board: PongSoundBoard, kind: String, data: Dictionary) -> void:
	var cue: String = data.get("cue",kind)
	if data.get("major",false) or cue in ["off","on","burst","motor","flood"]:
		board._apply_duck("boom",0.115)
	if board.muted or (board.bank != null and (board.bank.muted or board.bank.master_vol <= 0.001)):
		return
	for sound in layers.get(cue,[]):
		var player := board._next()
		player.bus = "SFX_Boss"
		player.stream = clips[sound]
		player.pitch_scale = 1.0 if cue in ["hiss","squeeze"] else randf_range(.96,1.04)
		player.volume_db = -16 if kind == "paddle" or sound == "rotor" else -9
		player.play()

func update(dt: float, duck: float, depth: float) -> void:
	cutoff = lerpf(cutoff, lerpf(19000,1400,depth), 1-exp(-dt*(90 if depth>0 else 14)))
	variation = lerpf(variation,19000,1-exp(-dt*12))
	for id in effects:
		effects[id].cutoff_hz = minf(cutoff,variation) if id=="SFX_Core" else cutoff
	AudioServer.set_bus_volume_db(bus("Ambience"), linear_to_db(maxf(0.1,duck)))
