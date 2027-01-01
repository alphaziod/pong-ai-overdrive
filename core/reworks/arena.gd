extends SubViewport

const Bursts = preload("bursts.gd")
var rules: ReworkRule
var stage := Node2D.new()
var lamp := PointLight2D.new()
var ambient := CanvasModulate.new()
var surface := ShaderMaterial.new()
var lens := ShaderMaterial.new()
var pool := Bursts.new()
var impact := Vector2.ZERO
var power := 0.0
var time := 0.0
var elapsed := 0.0
var reduced := false
var glow := Environment.new()

func setup(floor_shader: Shader, water: bool) -> void:
	world_2d = World2D.new()
	var env := WorldEnvironment.new()
	glow.background_mode = Environment.BG_CANVAS
	glow.glow_enabled = true
	glow.glow_hdr_threshold = 1.15
	glow.glow_intensity = 0.64
	env.environment = glow
	add_child(env)
	add_child(ambient)
	ambient.color = Color("7c899e" if water else "b4afb9")
	surface.shader = floor_shader
	add_child(plate(surface))
	add_child(stage)
	stage.draw.connect(paint)
	pool.setup(stage, water)
	var beam := GradientTexture2D.new()
	beam.width = 256
	beam.height = 256
	beam.fill = GradientTexture2D.FILL_RADIAL
	beam.fill_from = Vector2(0.5, 0.5)
	beam.fill_to = Vector2(1, 0.5)
	beam.gradient = Gradient.new()
	beam.gradient.colors = PackedColorArray([Color.WHITE, Color.BLACK])
	lamp.texture = beam
	lamp.texture_scale = 1.25
	lamp.height = 0.4
	lamp.color = Color("47e7ff" if water else "a4cfff")
	add_child(lamp)
	lens.shader = preload("lens.gdshader")
	lens.set_shader_parameter("water", water)
	add_child(plate(lens))

func plate(mat: ShaderMaterial) -> Polygon2D:
	var quad := Polygon2D.new()
	quad.polygon = PackedVector2Array([Vector2.ZERO, Vector2(456,0), Vector2(456,200), Vector2(0,200)])
	quad.uv = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	quad.material = mat
	return quad

func at(x: float, y: float) -> Vector2:
	return Vector2(PongArenaRenderer.wide_x(x) + 28, y - 46)

func event(kind: String, data: Dictionary) -> void:
	if kind not in ["goal", "paddle", "spell"]:
		return
	var p := at(data.x, data.y)
	var heavy: bool = kind == "goal" or data.get("smash", false) or data.get("major", false)
	if heavy or power < 0.05:
		impact = p
		power = 1.0 if heavy else 0.36
	pool.fire(p, heavy)
	react(kind, p, heavy)

func update_frame(view: PongArenaRenderer) -> void:
	var dt := clampf(view.now - elapsed, 0, 0.05)
	elapsed = view.now
	time += dt
	power = maxf(0, power - dt * 4.8)
	reduced = view.fx_budget.reduce_motion
	glow.glow_enabled = view.game.save.fx_glow and not view.game.light_mode
	surface.set_shader_parameter("clock", time)
	surface.set_shader_parameter("impact", impact)
	surface.set_shader_parameter("power", power)
	lens.set_shader_parameter("clock", time)
	lens.set_shader_parameter("impact", impact)
	lens.set_shader_parameter("power", 0 if reduced else power)
	animate(view.fight, dt)
	stage.queue_redraw()

func paint() -> void:
	pass

func animate(_f: OverdriveFight, _dt: float) -> void:
	pass

func react(_kind: String, _p: Vector2, _heavy: bool) -> void:
	pass
