extends RefCounted

# Baked by tools/pack_vaults.py. No parsing or file access during play.
const FPS := 60
const FRAMES := 339 * FPS
const INDEX_SIZE := (FRAMES + 1) * 4
const STRIDE := 25
const LIMIT := 48
var frames := PackedByteArray()
var images: Array[Texture2D] = []

func _init() -> void:
	if MapPack.has_s20_vault():
		var vf: PackedByteArray = MapPack.vault_file("sb/frames")
		if vf.is_empty():
			return
		frames = vf
		for i in range(64):
			var ib: PackedByteArray = MapPack.vault_file("sb/%d.png" % i)
			if ib.is_empty():
				break
			var image := Image.new()
			if image.load_png_from_buffer(ib) != OK:
				frames.clear()
				break
			images.append(ImageTexture.create_from_image(image))
		return
	var path := MapPack.HOME + "sys-404/storyboard.zip"
	var zip := ZIPReader.new()
	if not FileAccess.file_exists(path) or zip.open(path) != OK:
		return
	frames = zip.read_file("frames")
	for i in range(64):
		var name := "%d.png" % i
		if not zip.file_exists(name):
			break
		var image := Image.new()
		if image.load_png_from_buffer(zip.read_file(name)) != OK:
			frames.clear()
			break
		images.append(ImageTexture.create_from_image(image))
	zip.close()

func draw(g: Canvas2D, song_seconds: float, full: bool) -> void:
	if frames.size() < INDEX_SIZE:
		return
	var i := clampi(floori(song_seconds * FPS), 0, FRAMES - 1) * 4
	var first := INDEX_SIZE + frames.decode_u32(i)
	var end := INDEX_SIZE + frames.decode_u32(i + 4)
	if end > frames.size() or end - first > STRIDE * LIMIT or (end - first) % STRIDE != 0:
		return
	var k := ArcadeGfx.WW / 854.0
	var dim := 0.21 if full else 0.26
	for pos in range(first, end, STRIDE):
		var index := frames[pos + 20]
		if index >= images.size():
			continue
		var x := 200.0 + k * frames.decode_float(pos)
		var y := 128.0 + k * frames.decode_float(pos + 4)
		var w := k * frames.decode_float(pos + 8)
		var h := k * frames.decode_float(pos + 12)
		var rotation := frames.decode_float(pos + 16)
		# Dim RGB as well as alpha so even overlapping sprites stay behind the notes.
		var tint := Color(frames[pos+21] * dim / 255.0, frames[pos+22] * dim / 255.0, frames[pos+23] * dim / 255.0, frames[pos+24] / 255.0)
		if rotation != 0.0:
			g.save()
			g.translateXY(x, y)
			g.rotateRad(rotation)
			g.draw_image_tinted(images[index], -w * 0.5, -h * 0.5, w, h, tint)
			g.restore()
		else:
			g.draw_image_tinted(images[index], x - w * 0.5, y - h * 0.5, w, h, tint)
