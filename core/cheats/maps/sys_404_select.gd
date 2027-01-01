extends RefCounted

# Selection-only graphics. No song, cover or gameplay RNG is read before launch.
const PIN := Rect2(205, 2, 145, 18)
const RED := "#ff2047"
const CYAN := "#24f5ff"
const INK := "#0b020c"

static func _tick(t: float, calm: bool) -> int:
	return 0 if calm else int(t * 15.0)

static func _noise(tick: int, n: int) -> float:
	return fposmod(sin(tick * 73.1 + n * 9.79) * 9143.0, 1.0)

static func _title(gfx: ArcadeGfx, x: float, y: float, size: float, tick: int) -> void:
	var split := size * (0.32 + pow(_noise(tick, 7), 5.0) * 1.75)
	gfx.mid("SYS_404", x - split, y + 0.6, CYAN, size)
	gfx.mid("SYS_404", x + split, y - 0.6, RED, size)
	gfx.mid("SYS_404", x, y, "#fff6ee", size)

static func _eye(gfx: ArcadeGfx, x: float, y: float, scale: float, tick: int) -> void:
	var slit := 0.22 if tick % 53 in [30, 31] else 1.0
	for i in range(-6, 7):
		var span := (19.0 - 2.8 * absf(i)) * scale
		var dx := (_noise(tick, i) - 0.5) * 2.0 * scale
		gfx.rect(x - span + dx, y + i * scale * slit, span * 2.0, scale, RED if abs(i) < 5 else "#911534")
	var pupil := x + roundf(sin(float(tick / 9) * 3.8) * 3.0) * scale
	gfx.rect(pupil - 3.0 * scale, y - 6.0 * scale, 6.0 * scale, 13.0 * scale, INK)
	gfx.rect(pupil - scale, y - scale, 2.0 * scale, 3.0 * scale * slit, "#ffffff")

static func pin(gfx: ArcadeGfx, g: Canvas2D, age: float, ready: bool, hot: bool, calm: bool) -> void:
	var k := _tick(age, calm)
	gfx.rect(PIN.position.x, 2, PIN.size.x, 18, "#670b24" if hot else "#31091c")
	gfx.rect(PIN.position.x, 2, 3, 18, RED)
	_eye(gfx, 222, 11, 0.6, k)
	_title(gfx, 262, 7, 1.65, k)
	gfx.mid("OPEN" if ready else "LOCKED", 318, 8, "#ffcb81" if ready else "#ff7583")
	g.global_alpha = 0.55
	gfx.rect(208 + _noise(k, 2) * 70, 18, 60, 1, CYAN)
	g.global_alpha = 1.0

static func background(gfx: ArcadeGfx, g: Canvas2D, age: float, seen: float, calm: bool) -> void:
	var k := _tick(age, calm)
	g.global_alpha = seen
	gfx.rect(-28, 0, 456, 256, "#10020c")
	for i in 45:
		var y := 23.0 + _noise(k / 3, i) * 212.0
		g.global_alpha = seen * (0.09 if i % 4 else 0.24)
		gfx.rect(-28 + _noise(k, i + 56) * 425, y, 4 + _noise(k, i) * 164, 1 + i % 4, RED if i % 6 else CYAN)
	g.global_alpha = seen * 0.14
	_eye(gfx, 315, 185, 7.0, k)
	g.global_alpha = 1.0
	if not calm and k % 23 in [3, 4, 5, 6, 7]:
		for i in 5:
			g.add_copy_strip(34 + _noise(k, 88 + i) * 170, 2 + i, 19 if i % 2 else -23)

static func details(gfx: ArcadeGfx, g: Canvas2D, age: float, ready: bool, calm: bool) -> void:
	var k := _tick(age, calm)
	gfx.rect(-18, 36, 206, 184, "#230315")
	gfx.rect(-16, 38, 202, 180, INK)
	gfx.rect(-18, 36, 3, 184, RED)
	gfx.draw_raw_text("20 / 20", -6, 47, RED, 1.4)
	gfx.right("ERR404_CORRUPT", 176, 48, "#ff8798")
	_eye(gfx, 85, 82, 3.45, k)
	_title(gfx, 85, 116, 5.0, k)
	for i in 47:
		var span := 2.0 + _noise(k / 2, i) * (15.0 if i % 2 else 8.0)
		gfx.rect(-7 + 4 * i, 166 - span, 1 if i % 4 else 3, span, RED if i % 7 else CYAN)
	gfx.mid("NE CLIQUE PAS" if ready else "ACCES REFUSE", 85, 177, "#ff4266", 2)
	if ready:
		gfx.mid("K1 / K2   +   PONG", 85, 199, "#f5d6e5", 1.3)
	# Broken console spills out of the card. Only the image moves, never the hit boxes.
	var step := k % 39
	if not calm and step < 12:
		var y := 152 + int(_noise(k / 3, 11) * 28)
		var x := 217 + int(_noise(k / 3, 44) * 31)
		var msg := ["! SYS_404.DAT // READ FAULT", "> WATCHDOG... TIMEOUT", "> KERNEL PANIC 0X00000404"]
		for row in mini(3, 1 + step / 3):
			g.global_alpha = 0.84
			gfx.rect(x - 4, y + row * 11, 140 - 8 * row, 10, "#410012")
			gfx.draw_raw_text(msg[row], x + roundf(_noise(k, row) * 6), y + row * 11 + 2, RED if row != 1 else CYAN)
	g.global_alpha = 0.65
	for i in 4:
		gfx.rect(-12 + _noise(k, 42+i) * 106, 57 + _noise(k, 8+i) * 88, _noise(k, i) * 68, 1.5, RED if i % 2 else CYAN)
	g.global_alpha = 1.0

static func card(gfx: ArcadeGfx, g: Canvas2D, b: Rect2, age: float, ready: bool, focused: bool, calm: bool) -> void:
	var k := _tick(age, calm)
	var x := b.position.x
	var y := b.position.y
	for i in 18:
		var shift := roundf((_noise(k, i) - 0.5) * (11.0 if focused else 5.0))
		var left := x + (17 - i) * 0.4 + shift
		gfx.rect(left - 2, y + i * 2, b.size.x + 12, 2, RED if i != 16 else CYAN)
		if i > 0 and i < 17:
			gfx.rect(left + 3, y + i * 2, b.size.x + 12, 2, "#390419" if focused else "#180416")
	_eye(gfx, x + 36, y + 18, 1.2, k)
	_title(gfx, x + 103, y + 7, 2.35, k)
	gfx.draw_raw_text("RUN // 404" if ready else "LOCKED // 404", x + 70, y + 24, "#ffb0ac")
	gfx.right("!!" if ready else "X", 410, y + 9, RED, 3)
	g.global_alpha = 0.58
	gfx.rect(x - 6, y + 21, 22 + _noise(k, 8) * 81, 1, CYAN)
	g.global_alpha = 1.0

static func play(gfx: ArcadeGfx, _g: Canvas2D, age: float, ready: bool, hot: bool, calm: bool) -> void:
	var k := _tick(age, calm)
	var shift := roundf(_noise(k, 8) * 5)
	gfx.rect(330 - shift, 226, 106, 30, RED if ready else "#6c0b27")
	gfx.rect(334, 228, 98, 26, "#97002a" if hot and ready else INK)
	gfx.rect(339 + shift, 252, 81, 1, CYAN)
	gfx.mid("LANCER" if ready else "VERROUILLE", 381, 236, "#ffffff" if ready else "#ff7189", 2)
