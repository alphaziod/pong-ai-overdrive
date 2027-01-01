extends RefCounted

# Beats from acceptance, loaded from encrypted vault anim.json into RAM (never stored plaintext in script).
var cues: Array = []
var index := 0
var channels := {}

func configure(anim: Dictionary) -> void:
	cues = anim.get("cues", [])
	index = 0

# Why: skips earlier intro cues cleanly when launching the dedicated fast restart animation at start_beat.
func seek_to_beat(start_beat: float) -> void:
	index = 0
	while index < cues.size() and float(cues[index][0]) < start_beat - 0.05:
		index += 1

func sound(board:PongSoundBoard, key:String, pitch:float, gain:float) -> void:
	if board.muted or board.bank.muted or board.bank.master_vol<=0.001 or not board.streams.has(key):
		return
	var channel := board._next()
	channel.stream = board.streams[key]
	channel.bus = board.SFX_BUS
	channel.pitch_scale = pitch
	channel.volume_db = board.SFX_DB + gain
	channel.play()
	channels[channel] = channel.stream

func intro(board:PongSoundBoard, beat:float) -> void:
	while index < cues.size() and float(cues[index][0]) <= beat:
		var cue: Array = cues[index]
		index += 1
		# Don't dump missed cues in a burst after a stall.
		if beat - float(cue[0]) < 0.60:
			sound(board, str(cue[1]), float(cue[2]), float(cue[3]))

func stop(board:PongSoundBoard) -> void:
	for channel in channels:
		if channel.stream==channels[channel]:
			channel.stop()
	channels.clear()
	board.whir_left = 0.0
	board.whir.stop()
	board.whir.volume_db = -80.0

func play_events(board:PongSoundBoard, events:Array) -> void:
	for e in events:
		var d:Dictionary = e.data
		match e.kind:
			"swing":
				sound(board,"whoosh",1.0,-2)
			"wall":
				sound(board,"wall",1.0,-3)
			"paddle":
				var pitch := 1.07 if d.side==0 else 0.89
				sound(board,"smash" if d.smash else board.hit_key(d.rally),pitch,-3)
			"goal":
				sound(board,"point_win" if d.side==0 else "point_lose",1.0,-1)
				sound(board,"crush" if d.damage>11 else "boom",0.94,-6)
			"spin":
				var ratio := clampf(d.hits/10.0,0,1)
				sound(board,"wall",0.85+0.38*ratio,-3)
				if d.hits==10:
					sound(board,"power",1.1,-3)
				if not board.muted and not board.bank.muted:
					board.event({"kind":"spin","data":{"hand":1.5,"u":ratio*0.70}})
	events.clear()
