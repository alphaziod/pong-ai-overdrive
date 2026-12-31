extends MapSelect

# Private projection of the beatmap selector during the psychological-horror takeover.
# Never mutates the real MapSelect route key, card cache, history, or pool.
const SLOT := 5
const ACID := "#ff204f"
const ICE := "#00eeff"
const VOID := "#06070c"
const PHOSPHOR := "#9cb0b8"
const GHOST := "#4a5863"
const ALIAS = preload("res://scripts/bonus/partition.gd").ALIAS

const RECORD := {
	"title": ALIAS, "artist": "???",
	"diff": "SR 12  //  OD 10", "mapper": "???", "bpm": 183, "end": 138.6,
	"count": 543, "ar": 10, "cs": 4.5, "od": 10,
}
const DEAD_RECORD := {
	"title": "------------", "artist": "0X0000 // NULL",
	"diff": "UNMAPPED", "mapper": "---", "bpm": 0, "end": 0.0,
	"count": 0, "ar": 0, "cs": 0, "od": 0,
}

var name_tag: String = "USER"
var pulse := 0.0
var corruption := 0.0
var local := 0.0
var stolen := {}

func prepare(data, player: String, quiet: bool, source: MapSelect) -> void:
	calm = quiet
	maps.clear()
	name_tag = player.left(16) if not player.is_empty() else "USER"
	stolen = RECORD.duplicate()
	stolen["mapper"] = name_tag
	stolen["diff"] = "SESSION // LOCKED"
	var list := MapPack.playable_list()
	for i in range(9):
		var key := "@%d" % i if list.is_empty() or i == SLOT else list[i % list.size()]
		maps.append(key)
		if key.begins_with("@"):
			_art[key] = data.background
		elif not _art.has(key):
			_art[key] = source._art[key] if source._art.has(key) else MapPack.art(key)

func _position_label() -> String:
	if corruption < 0.25:
		return "06/19"
	return "NULL" if corruption > 0.62 else "--/--"

func _lost(key: String) -> bool:
	if key == maps[SLOT]:
		return false
	return key.begins_with("@") or corruption > absf(float(maps.find(key) - SLOT)) * 0.16 + 0.08

func _details(key: String) -> Dictionary:
	if key == maps[SLOT]:
		return stolen if corruption > 0.48 else RECORD
	return DEAD_RECORD if _lost(key) else super._details(key)

func _tex(key: String) -> Texture2D:
	if key == maps[SLOT]:
		return _art.get(key, null)
	return null if _lost(key) else _art.get(key, null)

func _card_box(i: int) -> Rect2:
	var box := super._card_box(i)
	var d := float(i - SLOT)
	var detach := corruption * (0.35 if calm else 1.0)
	if i != SLOT:
		# Corroded neighbor cards sink slightly out of alignment as their memory unmaps.
		box.position.x += detach * (14.0 + absf(d) * 8.0)
		box.position.y += d * detach * 2.5
	if local > 24.0:
		var out := smoothstep(24.0, 25.8, local)
		box.position += Vector2(265.0, d * 42.0) * out
	return box

func _button(gfx: ArcadeGfx, g: Canvas2D, box: Rect2, label: String, color: String, id: String) -> void:
	# Escape/navigation controls progressively revoke left-to-right into dead blank slots.
	var dead_threshold: float = clampf((box.get_center().x + 28.0) / 380.0, 0.12, 0.85)
	if corruption > dead_threshold:
		super._button(gfx, g, box, "---", "#161a24", id)
	else:
		super._button(gfx, g, box, label, color, id)

func scene(b, r: PongArenaRenderer) -> void:
	local = b.beat - b.HUNT
	age = (local + 2.0) * pace
	since = age
	pulse = pow(1.0 - fposmod(local, 1.0), 2.0) if r.game.save.fx_pulse and not calm else 0.0
	corruption = smoothstep(3.5, 18.5, local)
	# Autonomous cold scroll: rolls from slot 2 onto slot 5 without the player touching the wheel, then locks dead-still.
	roll = 2.0 + 3.0 * smoothstep(0.6, 5.2, local)
	at = roundi(roll)
	hot = "play" if local >= 22.8 else ""
	var g := r.canvas
	var gfx := r.gfx
	var en: bool = r.game != null and r.game.locale != null and r.game.locale.english
	draw(gfx, g, pulse * (1.0 - 0.65 * corruption))
	if corruption <= 0.01:
		return

	# Progressive dead-air CRT phosphor dimming as the music drops into -32 dB silence toward Beat 32.
	var dead_air: float = smoothstep(17.0, 23.5, local)
	g.global_alpha = 0.22 * corruption + 0.28 * dead_air
	gfx.rect(-28.0, 0.0, 456.0, 256.0, VOID)

	# Subtle CRT horizontal scanlines + slow rolling VHS tracking dropout bar.
	g.global_alpha = 0.14 * corruption
	var y_scan: float = 0.0
	while y_scan < 256.0:
		gfx.rect(-28.0, y_scan, 456.0, 1.0, "#020306")
		y_scan += 3.0
	var track_y: float = fposmod(local * 19.0, 280.0) - 12.0
	g.global_alpha = 0.16 * corruption
	gfx.rect(-28.0, track_y, 456.0, 7.0, "#0c1218")
	gfx.rect(-28.0, track_y + 2.0, 456.0, 1.0, PHOSPHOR)

	# Cold clinical OSD / tape-deck intrusion telemetry (replaces kitsch eyeballs & name spam).
	var osd_a: float = smoothstep(4.5, 9.0, local) * (1.0 - smoothstep(24.0, 25.4, local))
	if osd_a > 0.02:
		g.global_alpha = 0.72 * osd_a
		var sec_whole: int = maxi(0, int(floor(local * b.BEAT)))
		var frames: int = posmod(int(floor(local * b.BEAT * 30.0)), 30)
		gfx.rect(-20.0, 208.0, 198.0, 22.0, "#05070c")
		gfx.rect(-20.0, 208.0, 2.0, 22.0, ACID if local >= 19.5 else PHOSPHOR)
		var status_line: String = ("HID_0 : AUTHORITY LOST" if en else "HID_0 : AUTORITE PERDUE") if corruption > 0.55 else ("HID_0 : INPUT DRIFT" if en else "HID_0 : DERIVE POINTEUR")
		gfx.draw_raw_text(status_line, -13.0, 211.0, PHOSPHOR)
		gfx.draw_raw_text("TC 00:00:%02d:%02d  //  LOCK" % [sec_whole, frames], -13.0, 221.0, GHOST)

	# Brief, ice-cold dissociative whisper right in the dead-air silence before the boss clicks PLAY.
	if local > 19.6 and local < 22.7:
		var whisper_a: float = sin(PI * clampf((local - 19.6) / 3.1, 0.0, 1.0)) * 0.62
		g.global_alpha = whisper_a
		var msg: String = "THAT IS NO LONGER YOUR HAND." if en else "CE N'EST PLUS TA MAIN."
		gfx.draw_raw_text(msg, -13.0, 30.0, PHOSPHOR)

	g.global_alpha = 1.0
	# Sparse surgical 1-2px horizontal analog sync slips on discrete ticks.
	if not calm:
		var tick := int(local * 5.0)
		if tick % 7 in [0, 3]:
			for i in range(4):
				var sy := fposmod(float(tick * 29 + i * 61), 246.0)
				g.add_copy_strip(sy, 1.0 + float(i % 2), roundf(sin(float(i + tick)) * corruption * 11.0))
