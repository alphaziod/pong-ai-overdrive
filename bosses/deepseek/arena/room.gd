extends "res://core/reworks/arena.gd"

const Fauna = preload("fauna.gd")
var sea := preload("../deepseek.gd").new()
var fish := Fauna.new()
var water := preload("current.gd").new()
const Arm = preload("arm.gd")
var arms := [Arm.new(-1),Arm.new(1)]
var pressure := preload("pressure.gd").new()

func _init() -> void:
	rules = sea

func _ready() -> void:
	setup(preload("../shaders/trench.gdshader"), true, preload("../shaders/immersion.gdshader"))

	surface.set_shader_parameter("canyon", preload("trench.png"))
	add_child(fish)
	move_child(fish,stage.get_index())
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(water)

func event(kind: String, data: Dictionary) -> void:
	if kind == "spell" and data.get("cue") == "burst":
		var p := at(data.x,data.y)
		var axis := Vector2(data.velocity.x * PongArenaRenderer.WIDE,data.velocity.y).normalized()
		pressure.launch(p,axis)
		water.jet(p,axis)
		return
	super.event(kind,data)

func react(kind: String, p: Vector2, heavy: bool) -> void:
	water.spray(p,42 if heavy else (18 if kind == "spell" else 9))

func animate(f: OverdriveFight, dt: float) -> void:
	var target := f.balls[0].y if not f.balls.is_empty() else f.them
	fish.swim(time,dt,maxf(power,sea.dark),target)
	pressure.step(self,dt)
	water.step(f,dt,time)
	lens.set_shader_parameter("motion",0.0 if reduced else 1.0)
	lamp.position = fish.bulb
	lamp.energy = (1.0-sea.dark)*(1.26+.1*sin(time*2.7))
	var ball := Vector2(-500,-500)
	if not f.balls.is_empty() and f.hold<=0:
		ball = at(f.balls[0].x,f.balls[0].y)
	elif not sea.compressed.is_empty():
		var held: PongBall = sea.compressed[0].ball
		ball = at(held.x,held.y)
	surface.set_shader_parameter("ball",ball)
	ambient.color = Color("c2d4eb").lerp(Color("122238"), sea.dark)
	surface.set_shader_parameter("lure", lamp.position)
	surface.set_shader_parameter("motion",0.0 if reduced else 1.0)
	surface.set_shader_parameter("warning",1.0 if f.soon > 0 else 0.0)
	var armed := sea.active and sea.attack=="flipper" and (sea.turn < sea.strokes or sea.flash>0)
	for arm in arms:
		var tracking: bool = armed and arm.side == sea.arm
		arm.step(dt,armed,tracking,at(sea.tip.x,sea.tip.y),sea.flash/sea.SNAP_SEC)

func paint() -> void:
	fish.jellyfish(stage,time)
	fish.light_organ(stage,time,1.0-sea.dark)
	for arm in arms:
		arm.draw(stage,time)
	water.wake(stage,time)
