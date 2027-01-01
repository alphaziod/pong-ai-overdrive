extends RefCounted

var jets: Array[GPUParticles2D] = []
var slot := 0

func setup(parent: Node2D, water: bool) -> void:
	var process := ParticleProcessMaterial.new()
	process.particle_flag_disable_z = true
	process.gravity = Vector3(0, -180 if water else 310, 0)
	process.direction = Vector3.RIGHT
	process.spread = 90
	process.initial_velocity_min = 52
	process.initial_velocity_max = 218
	process.damping_min = 36
	process.damping_max = 100
	process.scale_min = 0.36
	process.scale_max = 1.4
	process.color = Color(0.34, 1.4, 1.7, 0.83) if water else Color(2, 0.56, 0.13)
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	process.color_ramp = fade
	var dot := GradientTexture2D.new()
	dot.width = 4 if water else 3
	dot.height = 4 if water else 1
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.offsets = PackedFloat32Array([0, 0.7, 1])
	dot.gradient.colors = PackedColorArray([Color(1,1,1,0.12) if water else Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	for i in 6:
		var jet := GPUParticles2D.new()
		jet.amount = 32
		jet.texture = dot
		jet.lifetime = 0.39
		jet.preprocess = 0.06
		jet.one_shot = true
		jet.explosiveness = 0.94
		jet.process_material = process
		jet.position = Vector2(-60, -60)
		parent.add_child(jet)
		jet.emitting = true
		jets.append(jet)

func fire(p: Vector2, heavy: bool) -> void:
	var jet := jets[slot]
	slot = (slot + 1) % jets.size()
	jet.position = p
	jet.rotation = PI if p.x > 228 else 0
	jet.amount_ratio = 1.0 if heavy else 0.47
	jet.restart()
