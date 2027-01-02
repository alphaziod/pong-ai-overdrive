extends RefCounted

# One nearest-neighbour texture per glyph keeps the multi-colour sprites out
# of the per-frame rectangle batch. White highlights share the same palette.
const PALETTE := {
	"w": "f0ffff", "m": "3dffb0", "t": "0dc0a0", "c": "35e0ff", "b": "3375e8",
	"p": "ff3fa4", "r": "b12772", "y": "ffd23f", "o": "ff813d", "v": "ae74ff",
	"d": "5233ad", "s": "91a6d8", "a": "506697", "k": "0b1230",
}
const ART := {
	"icones": ["..vvv..", ".vwwwv.", "vwkwkwv", "vwwwwwv", "vwkkkwv", ".vwwwv.", "..vvv.."],
	"barres": ["yy...yy", "yo...oy", "yo.w.oy", "yo...oy", "yo...oy", "yo...oy", "oo...oo"],
	"pseudos": [".wwwww.", ".ppppp.", "...p...", "...p...", "...p...", "...r...", "..rrr.."],
	"play": [
		"....ww.........", "....wwmm.......", "....wwmmmm.....", ".tt.wwmmmmmm...",
		"....wwmmmmmmmm.", "mmm.wwmmmmmmmmw", "....wmmmmmmmtt.",
		".tt.mmmmmmtt...", "....mmmmtt.....", "....mmtt.......", "....tt........."],
	"locked": [
		"....sssss....", "...swwwwss...", "..sw.....sa..", "..sw.....sa..", "..ss.....sa..",
		".wwwwwwwwwww.", ".wsssssssssa.", ".wssskkksssa.", ".sssskkksssa.",
		".ssssskssssa.", ".ssssskssssa.", ".aaaaaaaaaaa."],
	"over": [
		"p.............p", "pp...........pp", "pwp..wwwww..pwp", "pwwppwwwwwppwwp",
		"rpwwwwwwwwwwwpr", ".rppwwwwwwwppr.", "..wkkkwwwkkkw..", "..wkpkkkkkpkw..",
		"..wwppkkkppww..", "..pwwwrkrwwwp..", "...rpwwwwwpr...", "....rpwpwpr....", ".....r.r.r....."],
	"refit": [
		".........ccc...", "..y.....cww....", ".yyy...cwwb...c", "..y....cwwb..wc",
		".......cwwwcwwc", ".......cwwwwwcb", "......cwwccccb.", ".....cwwcb.....",
		"....cwwcb...m..", "...cwwcb...mmm.", "..cwwcb.....m..", ".cwwcb.........",
		"cwkcb..........", ".ccb..........."],
	"extra": [
		"..........w....", ".........wy....", "....c....wy....", "........wyyy...",
		"..c.wwwwwyyywww", ".....wyyyyyyyw.", "...pp.wyyyyyw..", "..ppr.wyyyyyo..",
		".pr..wyyowwyo..", "....pwo....wo..", "..ppr..vv......", ".pr..vv........", "....v.........."],
	"shop": [
		"..wwwwwwwwwww..", "..yyyywwwyyyy..", ".yyyywwwwwyyyy.", ".ooyywwwwwyyoo.",
		"ooyyywwwwwyyyoo", "ooooyywwwyyoooo", ".oo..oyyyo..oo.", ".y...........y.",
		".y.wwwww.yyy.y.", ".y.wcccb.yoy.y.", ".y.bbbcb.yoy.y.", ".y.......yoy.y.", "yyyyyyyyyyyyyyy"],
	"album": [
		"....bbbbb......", "..ccbbbbbcc....", "ccbb...........", "cb..wwwwwwwwwww",
		"cb..wcccccccccb", "cb..wcbbbbbbbcb", "cb..wcbbbwbbbcb", "cb..wcbbwwwbbcb",
		"cb..wcbwwwwwbcb", "cb..wcbbwwwbbcb", "cb..wcbbbwbbbcb", "cb..wcbbbbbbbcb",
		"cc..wcccccccccb", "....bbbbbbbbbbb"],
	"lore": [
		".wwwwww........", "wvvvvvvv.......", "wvddddddvvvvvv.", "wvdddddddddddv.",
		"wvvvvvvvvvvvvvv", "vvdddddwddddddv", "vddddwwwwwddddv", "vdddwkkkkkwdddv",
		"vddvwkckckwvddv", "vdddwkkkkkwdddv", "vddddwwwwwddddv", "vdddddddddddddv", ".vvvvvvvvvvvvv."],
	"settings": [
		".....www.....", "..w..www..w..", ".wwwwwwwwwww.", "..www...www..", "..ww.....ww..",
		"www...w...www", "www..www..www", "www...w...www", "..ww.....ww..", "..www...www..",
		".wwwwwwwwwww.", "..w..www..w..", ".....www....."],
	"wins": [
		"..wwwwwww..", "yyyyyyyyyyy", "y.yyyyyyy.y", "y.yyyyyyy.y", ".yoyyyyyoy.",
		"...oyyyo...", "....oyo....", ".....y.....", "...yyyyy...", "..ooooooo.."],
	"update": ["...ccc...", "...ccc...", "...ccc...", "ccccccccc", ".ccccccc.", "..ccccc..", "....c....", ".........", "ccccccccc"],
}
static var textures := {}

static func draw(g: Canvas2D, id: String, center: Vector2, scale: float = 1.0) -> void:
	if id == "pro":
		id = "over"
	if not textures.has(id):
		var rows: Array = ART[id]
		var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var pixel: String = rows[y][x]
				if pixel != ".":
					img.set_pixel(x, y, Color(PALETTE[pixel]))
		textures[id] = ImageTexture.create_from_image(img)
	var tex: Texture2D = textures[id]
	var size := tex.get_size() * scale
	var at := (center - size * 0.5).round()
	g.draw_image(tex, at.x, at.y, size.x, size.y)
