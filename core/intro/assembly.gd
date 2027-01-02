extends Node3D

# Orchestrates the 10 live 2.5D build placements: P, O, N, G, Stamp/HUD, Arena,
# and Menu Rows 0..3. Drives Claude's flight arc, exact wrist-to-piece grip,
# blueprint slot previews, impact rings, and directional pixel spark bursts.
const Cfg = preload("intro_config.gd")

const SPARK_COUNT: int = 14
const RING_LIFETIME_SEC: float = 0.22

var parts: Array[Node3D] = []
var blueprint := Node3D.new()
var _blueprint_bars: Array[MeshInstance3D] = []
var _ring := Node3D.new()
var _ring_bars: Array[MeshInstance3D] = []
var sparks: Array[Node3D] = []
var built: int = 0

var _factory: RefCounted = null
var _last_station_px := Vector2(92.0, 132.0)
var _last_time_sec: float = -1.0

func build(factory: RefCounted, glyphs: Dictionary) -> void:
	_factory = factory
	for i in Cfg.DROP_TIMES_SEC.size():
		var part := Node3D.new()
		part.visible = false
		add_child(part)
		parts.append(part)
		_build_part_mesh(part, i, factory, glyphs)

	# Glowing wireframe corner-bracket blueprint showing the exact next snap slot.
	add_child(blueprint)
	blueprint.visible = false
	for _k in 8:
		_blueprint_bars.append(factory.box(blueprint, Vector3.ZERO, Vector3.ONE, "35e0ff"))

	# Expanding neon impact ring around each snapped piece.
	add_child(_ring)
	_ring.visible = false
	for _k in 4:
		_ring_bars.append(factory.box(_ring, Vector3.ZERO, Vector3.ONE, "eafcff"))

	# Crisp arcade sparks emitted on every lock-in.
	for j in SPARK_COUNT:
		var col: String = ["ffe45c", "eafcff", "35e0ff", "ff4fa6"][j % 4]
		var s: MeshInstance3D = factory.box(self, Vector3.ZERO, Vector3.ONE, col)
		s.visible = false
		sparks.append(s)

func _build_part_mesh(part: Node3D, idx: int, factory: RefCounted, glyphs: Dictionary) -> void:
	var col: String = Cfg.STEP_COLORS_HEX[idx]
	if idx < 4:
		# Full 3D voxel-extruded P, O, N, G matching the real 8px-per-cell menu title.
		var ch: String = "PONG"[idx]
		var rows: PackedStringArray = glyphs.get(ch, Cfg.FALLBACK_PONG_GLYPHS[idx].split("|"))
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != "#":
					continue
				var offset := Vector3((x - (rows[y].length() - 1) * 0.5) * 8.0, 16.0 - y * 8.0, -5.0)
				factory.box(part, offset, Vector3(8.0, 8.0, 10.0), col)
				if y == 0 or rows[y - 1][x] == ".":
					factory.box(part, offset + Vector3(0.0, 3.6, 5.1), Vector3(8.0, 1.2, 0.6), "eafcff")
		return

	if idx == 4:
		# Stylized cyber-badge cartridge for AI OVERDRIVE + 100% VIBE CODED + HUD sweep.
		factory.box(part, Vector3.ZERO, Vector3(26, 14, 8), "ff4f7a")
		factory.box(part, Vector3(0, 0, 4.4), Vector3(22, 10, 1.2), "140c2a")
		factory.box(part, Vector3(0, 2, 5.2), Vector3(16, 2.5, 1.0), "35e0ff")
		factory.box(part, Vector3(0, -2.5, 5.2), Vector3(12, 2.0, 1.0), "ffe45c")
		return

	if idx == 5:
		# Miniature neon Pong Arena module (mint border + dark grid + two tiny paddles & ball).
		factory.box(part, Vector3.ZERO, Vector3(32, 18, 8), "3dffb0")
		factory.box(part, Vector3(0, 0, 4.4), Vector3(28, 14, 1.2), "0a0f26")
		factory.box(part, Vector3(-9, 0, 5.3), Vector3(2.2, 7.5, 1.2), "35e0ff")
		factory.box(part, Vector3(9, 0, 5.3), Vector3(2.2, 7.5, 1.2), "ff4fa6")
		factory.box(part, Vector3(0, 1, 5.5), Vector3(3.0, 3.0, 1.5), "eafcff")
		return

	# Menu row UI module bars (color-coded to each row of buttons).
	factory.box(part, Vector3.ZERO, Vector3(30, 10, 7), col)
	factory.box(part, Vector3(0, 0, 3.9), Vector3(26, 6.5, 1.2), "0d1230")
	factory.box(part, Vector3(-4, 0, 4.7), Vector3(14, 2.2, 1.0), col)
	factory.box(part, Vector3(9, 0, 4.7), Vector3(3.5, 2.2, 1.0), "eafcff")

func grip_offset(idx: int) -> Vector3:
	# Right edge of each carried piece so Claude's left hand (-X) grips cleanly
	# from the right side without overlapping his body or floating off the mesh.
	if idx == 0:
		return Vector3(12.0, 8.0, -2.0) # Top-right solid voxel of P
	if idx == 2:
		return Vector3(16.0, 0.0, -2.0) # N is 4 cells wide
	if idx < 4:
		return Vector3(12.0, 0.0, -2.0) # O and G are 3 cells wide
	if idx == 4:
		return Vector3(13.0, 0.0, -1.0)
	if idx == 5:
		return Vector3(16.0, 0.0, -1.0)
	return Vector3(15.0, 0.0, -1.0)

func _contact_point_px(idx: int) -> Vector2:
	# For full-width menu rows (6..9), Claude slams along a sweeping diagonal rail
	# across the rows instead of snapping to the exact same X every time.
	if idx >= 6:
		var rail_x: Array[float] = [258.0, 224.0, 186.0, 148.0]
		return Vector2(rail_x[idx - 6], Cfg.TARGET_SCREEN_POS_PX[idx].y)
	return Cfg.TARGET_SCREEN_POS_PX[idx]

func _station_px(idx: int) -> Vector2:
	var c: Vector2 = _contact_point_px(idx)
	if idx < 4:
		return c + Vector2(45.0, 8.0)
	if idx == 4:
		return c + Vector2(44.0, 8.0)
	if idx == 5:
		return c + Vector2(46.0, -2.0)
	return c + Vector2(44.0, -6.0)

func step(t: float, claude: Node3D) -> void:
	built = 0
	while built < Cfg.DROP_TIMES_SEC.size() and t >= Cfg.DROP_TIMES_SEC[built]:
		built += 1

	var total_steps: int = Cfg.DROP_TIMES_SEC.size()
	var is_building: bool = t >= Cfg.BUILD_START_SEC and built < total_steps
	var active_idx: int = mini(built, total_steps - 1)
	var step_start: float = Cfg.BUILD_START_SEC if active_idx == 0 else Cfg.DROP_TIMES_SEC[active_idx - 1]
	var step_end: float = Cfg.DROP_TIMES_SEC[active_idx]
	var u: float = clampf((t - step_start) / maxf(0.001, step_end - step_start), 0.0, 1.0)

	# Compute Claude's smooth screen-space flight path across all three phases.
	var typing_pos := Vector2(92.0, 132.0)
	var station_px: Vector2
	if t < Cfg.BUILD_START_SEC:
		station_px = typing_pos
	elif built < total_steps:
		var prev_pos: Vector2 = typing_pos if active_idx == 0 else _station_px(active_idx - 1)
		var next_pos: Vector2 = _station_px(active_idx)
		var move_u: float = smoothstep(0.04, 0.86, u)
		station_px = prev_pos.lerp(next_pos, move_u)
		# Crisp hop arc between placements.
		var arc_h: float = 18.0 if active_idx == 0 else 8.0
		station_px.y -= arc_h * sin(PI * u)
	else:
		# Smooth curved glide from the last placed row directly to presenter spot inside the arena.
		var home_u: float = smoothstep(Cfg.DROP_TIMES_SEC[-1], Cfg.PRESENTER_SETTLE_SEC, t)
		var last_pos: Vector2 = _station_px(total_steps - 1)
		station_px = last_pos.lerp(Cfg.PRESENTER_SCREEN_POS_PX, home_u)
		station_px -= Vector2(28.0, 12.0) * sin(PI * home_u)

	var velocity_px := Vector2.ZERO
	if _last_time_sec >= 0.0 and absf(t - _last_time_sec) > 0.0001 and absf(t - _last_time_sec) < 0.2:
		velocity_px = (station_px - _last_station_px) / (t - _last_time_sec)
	_last_station_px = station_px
	_last_time_sec = t

	# Carry trajectory & exact world-space wrist grip for the active piece.
	var lift: float = sin(PI * u) if is_building else 0.0
	var hold: float = smoothstep(0.10, 0.36, u) if is_building else 0.0
	var contact_px: Vector2 = _contact_point_px(active_idx)
	var start_carry_px: Vector2 = station_px - Vector2(28.0, -2.0)
	var piece_screen_px: Vector2 = start_carry_px.lerp(contact_px, smoothstep(0.15, 1.0, u))
	piece_screen_px.y -= (11.0 if active_idx < 4 else 6.0) * lift
	var piece_z: float = 28.0 * lift
	var piece_world: Vector3 = Cfg.screen_to_world(piece_screen_px, piece_z)
	var piece_rot := Vector3(-0.14, 0.52, -0.18) * lift

	var world_grip: Vector3 = piece_world + Basis.from_euler(piece_rot) * grip_offset(active_idx) * maxf(0.001, hold)
	var carry_weight: float = hold if is_building else 0.0
	var presenter_weight: float = smoothstep(Cfg.DROP_TIMES_SEC[-1], Cfg.PRESENTER_SETTLE_SEC, t)
	var impact_age: float = (t - Cfg.DROP_TIMES_SEC[built - 1]) if built > 0 else 10.0
	var impact_pulse: float = exp(-impact_age * 16.0) if built > 0 else 0.0

	claude.pose(t, station_px, world_grip, carry_weight, impact_pulse, presenter_weight, velocity_px)

	# Show ONLY the currently carried 3D piece! Once snapped (`j < built`), the real 2D
	# menu element immediately takes over with a white impact flash -> zero double-draw!
	for j in parts.size():
		var part: Node3D = parts[j]
		part.visible = is_building and j == built and hold > 0.01
		if not part.visible:
			continue
		part.position = piece_world
		part.rotation = piece_rot
		part.scale = Vector3.ONE * maxf(0.001, hold)

	_update_blueprint(is_building, active_idx, u)
	_update_impact_fx(impact_age)

func _update_blueprint(active: bool, idx: int, u: float) -> void:
	blueprint.visible = active and u > 0.06 and u < 0.99
	if not blueprint.visible:
		return
	var target_px: Vector2 = _contact_point_px(idx)
	blueprint.position = Cfg.screen_to_world(target_px, -2.0)
	var half_w: float = 17.0 if idx == 2 else (13.0 if idx < 4 else 18.0)
	var half_h: float = 21.0 if idx < 4 else (10.0 if idx == 5 else 7.0)
	var corner_len: float = 6.0
	var pulse: float = 1.0 + 0.06 * sin(u * PI * 4.0)
	blueprint.scale = Vector3.ONE * pulse
	var corners := [
		Vector2(-half_w, half_h), Vector2(half_w, half_h),
		Vector2(-half_w, -half_h), Vector2(half_w, -half_h),
	]
	for c_idx in 4:
		var corner: Vector2 = corners[c_idx]
		var sx: float = -signf(corner.x)
		var sy: float = -signf(corner.y)
		var h_bar: MeshInstance3D = _blueprint_bars[c_idx * 2]
		var v_bar: MeshInstance3D = _blueprint_bars[c_idx * 2 + 1]
		h_bar.position = Vector3(corner.x + sx * corner_len * 0.5, corner.y, 0.0)
		h_bar.scale = Vector3(corner_len, 1.4, 1.0)
		v_bar.position = Vector3(corner.x, corner.y + sy * corner_len * 0.5, 0.0)
		v_bar.scale = Vector3(1.4, corner_len, 1.0)

func _update_impact_fx(age: float) -> void:
	var has_hit: bool = built > 0 and age >= 0.0
	var last_idx: int = maxi(0, built - 1)
	var origin_px: Vector2 = _contact_point_px(last_idx)

	# Expanding neon pixel ring right at the snapped block.
	_ring.visible = has_hit and age < RING_LIFETIME_SEC
	if _ring.visible:
		var ru: float = age / RING_LIFETIME_SEC
		_ring.position = Cfg.screen_to_world(origin_px, 4.0)
		var rw: float = lerpf(18.0, 44.0 if last_idx >= 5 else 34.0, smoothstep(0.0, 1.0, ru))
		var rh: float = lerpf(14.0, 28.0 if last_idx < 4 else 18.0, smoothstep(0.0, 1.0, ru))
		var thick: float = maxf(0.4, 2.4 * (1.0 - ru))
		_ring_bars[0].position = Vector3(0.0, rh, 0.0)
		_ring_bars[0].scale = Vector3(rw * 2.0, thick, 1.2)
		_ring_bars[1].position = Vector3(0.0, -rh, 0.0)
		_ring_bars[1].scale = Vector3(rw * 2.0, thick, 1.2)
		_ring_bars[2].position = Vector3(-rw, 0.0, 0.0)
		_ring_bars[2].scale = Vector3(thick, rh * 2.0, 1.2)
		_ring_bars[3].position = Vector3(rw, 0.0, 0.0)
		_ring_bars[3].scale = Vector3(thick, rh * 2.0, 1.2)

	# Directional pixel sparks with arcade gravity arc.
	for j in sparks.size():
		var spark: MeshInstance3D = sparks[j]
		spark.visible = has_hit and age < Cfg.SPARK_LIFETIME_SEC
		if not spark.visible:
			continue
		var su: float = age / Cfg.SPARK_LIFETIME_SEC
		var angle: float = float(j) * TAU / float(sparks.size()) + float(last_idx) * 0.37
		var axis := Vector2.from_angle(angle)
		var speed: float = 110.0 + float(j % 3) * 42.0
		var pos_px: Vector2 = origin_px + axis * (8.0 + age * speed)
		var world_p: Vector3 = Cfg.screen_to_world(pos_px, 6.0)
		spark.position = Vector3(world_p.x, world_p.y - 220.0 * age * age, 6.0)
		spark.rotation.z = -angle
		spark.scale = Vector3(6.5, 2.0, 2.0) * (1.0 - su)
