extends Node3D

# Articulated 2.5D voxel Claude mascot matching assets/img/claude.png silhouette.
# Hierarchy ensures shoulders stay attached to the animated torso while arms and
# hands resolve cleanly in rig-local space with zero detachment or face clipping.
const Cfg = preload("intro_config.gd")

const COLOR_BODY := "e68356"
const COLOR_BODY_TOP := "ffbe82"
const COLOR_BODY_SHADE := "c65a3c"
const COLOR_ARM := "d96d46"
const COLOR_HAND := "ff9c5e"
const COLOR_EYE := "140e28"
const KEY_COLORS: Array[String] = ["35e0ff", "647eff", "a748e1", "ff3fa4"]

const TYPING_STROKE_PERIOD_SEC: float = 0.068
const ARM_THICKNESS_PX: float = 8.5

var body := Node3D.new()
var board := Node3D.new()
var lid := Node3D.new()
var eyes: Array[Node3D] = []
var _eye_base_pos: Array[Vector3] = []
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var hands: Array[Node3D] = []
var keys: Array[Node3D] = []
var _cli_lines: Array[MeshInstance3D] = []

func build(factory: RefCounted, avatar: Texture2D = null) -> void:
	add_child(body)
	add_child(board)

	# Keep avatar optional fallback if an external caller injects a custom sprite,
	# otherwise construct the full 2.5D voxel Claude matching the game's terracotta sprite.
	if avatar != null and false:
		var sprite := Sprite3D.new()
		sprite.texture = avatar
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.pixel_size = 96.0 / maxf(avatar.get_width(), avatar.get_height())
		body.add_child(sprite)
	else:
		# Main voxel body + subtle top/bottom pixel bevels for crisp 2.5D readability.
		factory.box(body, Vector3.ZERO, Vector3(72, 46, 32), COLOR_BODY)
		factory.box(body, Vector3(0, 22.0, 15.8), Vector3(72, 2.5, 1.4), COLOR_BODY_TOP)
		factory.box(body, Vector3(0, -21.5, 15.8), Vector3(72, 3.5, 1.4), COLOR_BODY_SHADE)
		# Signature pixel-art ear/side nubs matching claude.png silhouette.
		for side in [-1, 1]:
			factory.box(body, Vector3(39 * side, -2, 0), Vector3(8, 12, 18), COLOR_BODY)
			var eye_pos := Vector3(19 * side, 6, 16.6)
			eyes.append(factory.box(body, eye_pos, Vector3(6, 12, 2.2), COLOR_EYE))
			_eye_base_pos.append(eye_pos)
			for fx in [14, 26]:
				feet.append(factory.box(body, Vector3(fx * side, -28, 0), Vector3(6.5, 11, 12), COLOR_BODY))
			arms.append(factory.box(self, Vector3.ZERO, Vector3.ONE, COLOR_ARM))
			hands.append(factory.box(self, Vector3.ZERO, Vector3(13, 10.5, 11), COLOR_HAND))

	_build_cli_deck(factory)

func _build_cli_deck(factory: RefCounted) -> void:
	# Compact cyber-CLI terminal deck: acts as Claude's typing keyboard during Phase 1,
	# then flips open its glowing `>_` lid to become his handheld CLI during Phase 2 & 3.
	board.position = Vector3(14, -38, 30)
	board.rotation = Vector3(0.30, 0.25, 0.0)
	factory.box(board, Vector3(0, -3, 0), Vector3(92, 7.5, 34), "282258")
	factory.box(board, Vector3(0, 1.0, 0), Vector3(92, 2.0, 34), "7064bc")
	factory.box(board, Vector3(0, 2.0, 0), Vector3(88, 1.8, 30), "0d1230")
	for i in 4:
		factory.box(board, Vector3(-33 + 22 * i, -3, 17.2), Vector3(22, 2.2, 1.0), KEY_COLORS[i])
	for row in 3:
		for col in 8:
			var key := Node3D.new()
			board.add_child(key)
			key.position = Vector3((col - 3.5) * 10.6, 4.8, (row - 1) * 10.2)
			var col_hex: String = KEY_COLORS[col / 2]
			factory.box(key, Vector3.ZERO, Vector3(8.6, 4.6, 8.6), col_hex if row == 0 else "464382")
			factory.box(key, Vector3(0, 2.4, 0), Vector3(4.8, 0.6, 2.0), "eafcff" if row == 0 else col_hex)
			keys.append(key)

	# Hinged glowing CLI screen (`>_` prompt + animated streaming code bars).
	board.add_child(lid)
	lid.position = Vector3(0, 6.5, -15)
	lid.rotation.x = -0.18
	factory.box(lid, Vector3(0, 28, 0), Vector3(90, 54, 4.5), "4f4694")
	factory.box(lid, Vector3(0, 28, 2.5), Vector3(84, 48, 2.0), "090e24")
	factory.box(lid, Vector3(0, 51, 2.8), Vector3(84, 3.0, 1.5), "35e0ff")
	# Crisp pixel `>` chevron in mint green.
	for i in 5:
		factory.box(lid, Vector3(-28 + (2 - absi(2 - i)) * 5.2, 39 - i * 5.2, 4.2), Vector3(5.6, 5.6, 1.8), "3dffb0")
	# Blinking `_` cursor + three animated code lines on the handheld CLI screen.
	_cli_lines.append(factory.box(lid, Vector3(-8, 18, 4.2), Vector3(20, 5.2, 1.8), "35e0ff"))
	_cli_lines.append(factory.box(lid, Vector3(14, 36, 4.2), Vector3(30, 4.2, 1.6), "5875ff"))
	_cli_lines.append(factory.box(lid, Vector3(10, 27, 4.2), Vector3(22, 4.2, 1.6), "ff4fa6"))

func pose(
	t: float,
	station_px: Vector2,
	world_grip: Vector3,
	carry_weight: float,
	impact_pulse: float,
	presenter_weight: float,
	velocity_px: Vector2
) -> void:
	var enter: float = smoothstep(0.0, 0.42, t)
	# Stop typing right as the screen finishes its last character, then hold a
	# "ready-to-build" anticipation stance while the player reads the disclaimer.
	var typing_done: float = smoothstep(Cfg.TYPING_END_SEC, Cfg.TYPING_END_SEC + 0.24, t)
	var typing_active: float = 1.0 - smoothstep(Cfg.TYPING_END_SEC - 0.04, Cfg.TYPING_END_SEC + 0.08, t)
	# Claude grabs his handheld CLI at BUILD_START_SEC (while the console boot card stays readable)
	# so he visibly scrambles to assemble the dashboard simultaneously with console boot.
	var cli_lift: float = smoothstep(Cfg.BUILD_START_SEC - 0.06, Cfg.BUILD_START_SEC + 0.24, t)
	var prep_stance: float = typing_done * (1.0 - cli_lift)
	var build_crouch: float = sin(PI * clampf((t - (Cfg.BUILD_START_SEC - 0.20)) / 0.20, 0.0, 1.0))
	var exit_u: float = smoothstep(Cfg.EXIT_START_SEC, Cfg.EXIT_END_SEC, t)
	var exit_crouch: float = sin(PI * clampf((t - (Cfg.EXIT_START_SEC - 0.10)) / 0.16, 0.0, 1.0))

	# Overall scale: heroic size while typing (0.96), nimble builder size (0.58),
	# comfortable presenter size beside the speech bubble (0.44).
	var base_scale: float = lerpf(0.94, 0.56, cli_lift)
	base_scale = lerpf(base_scale, Cfg.PRESENTER_SCALE, presenter_weight)
	var z_depth: float = -140.0 * (1.0 - enter) + 255.0 * exit_u * exit_u

	var world_pos: Vector3 = Cfg.screen_to_world(station_px, 0.0)
	position = Vector3(world_pos.x, world_pos.y + 12.0 * sin(PI * enter) + 24.0 * exit_u, z_depth)
	scale = Vector3.ONE * base_scale

	# Alive squash-and-stretch + velocity banking so Claude feels expressive and weighty.
	var bank_z: float = clampf(-velocity_px.x * 0.00055, -0.22, 0.22) * cli_lift * (1.0 - presenter_weight)
	var yaw_y: float = 0.72 * (1.0 - enter) + 0.22 * (1.0 - cli_lift)
	yaw_y += lerpf(-0.18, 0.22, presenter_weight) * cli_lift + 0.10 * sin(t * 3.4)
	var pitch_x: float = 0.14 * (1.0 - presenter_weight) + 0.06 * sin(t * 4.2) - 0.10 * prep_stance - 0.22 * exit_u
	body.position = Vector3(0.0, 2.2 * sin(t * 6.5) + 3.0 * prep_stance - 4.0 * build_crouch - 4.5 * impact_pulse - 5.5 * exit_crouch, 0.0)
	body.rotation = Vector3(pitch_x, yaw_y - 0.16 * prep_stance, bank_z + 0.12 * impact_pulse + exit_u * 0.75)

	var sx: float = 1.0 + 0.14 * impact_pulse + 0.10 * build_crouch + 0.12 * exit_crouch - 0.08 * exit_u
	var sy: float = 1.0 - 0.16 * impact_pulse - 0.12 * build_crouch - 0.14 * exit_crouch + 0.16 * exit_u
	body.scale = Vector3(sx, sy, 1.0)

	# Expressive eyes: blink naturally + glance toward terminal / player (ready) / build target.
	var blink_dist: float = minf(minf(absf(t - 0.42), absf(t - 2.38)), absf(t - 7.40))
	var eye_open: float = smoothstep(0.014, 0.068, blink_dist)
	var look_dir := Vector2.ZERO
	if cli_lift < 0.5:
		if prep_stance > 0.5:
			# Done typing: brief confident glance at the player, then up-left toward the build zone.
			var ready_aim: float = smoothstep(Cfg.BUILD_START_SEC - 0.30, Cfg.BUILD_START_SEC - 0.04, t)
			look_dir = Vector2(lerpf(0.15, -0.65, ready_aim), lerpf(0.05, 0.55, ready_aim))
		else:
			look_dir = Vector2(0.85, 0.1) # Looking right toward the disclaimer terminal
	elif presenter_weight > 0.5:
		look_dir = Vector2(0.45 * sin(t * 2.1), 0.08) # Cheeky glance at player / bubble
	else:
		look_dir = Vector2(-0.85, -0.15) # Focused left on the block being placed
	for idx in eyes.size():
		eyes[idx].scale.y = lerpf(1.4, 12.0, eye_open)
		eyes[idx].position = _eye_base_pos[idx] + Vector3(look_dir.x * 2.6, look_dir.y * 1.8, 0.0)

	# Playful alternating foot paddle cycle.
	var trot_amp: float = lerpf(0.32, 0.62, cli_lift * (1.0 - presenter_weight * 0.6))
	for idx in feet.size():
		feet[idx].rotation.x = trot_amp * sin(t * 16.0 + idx * 1.7)

	# CLI deck transitions smoothly from front typing keyboard -> cradled right-hand CLI.
	# Kept cleanly forward (+Z) and outward (+X) so the glowing `>_` screen never clips Claude's torso.
	var board_typing_pos := Vector3(14, -38, 30)
	var board_build_pos := Vector3(60, -4, 22)
	var board_present_pos := Vector3(54, -14, 26)
	board.position = board_typing_pos.lerp(board_build_pos, cli_lift).lerp(board_present_pos, presenter_weight)
	board.rotation = Vector3(
		lerpf(0.30, 0.10, cli_lift),
		lerpf(0.24, -0.18, cli_lift) + 0.08 * presenter_weight + 0.06 * cos(t * 3.8),
		lerpf(0.0, -0.04, cli_lift)
	)
	var deck_scale: float = lerpf(1.0, 0.52, cli_lift)
	deck_scale = lerpf(deck_scale, 0.44, presenter_weight) * (1.0 - exit_u * 0.55)
	board.scale = Vector3.ONE * maxf(0.001, deck_scale)
	lid.scale.y = maxf(0.001, cli_lift)

	# Animate live code pulse on the handheld CLI screen.
	if _cli_lines.size() >= 3:
		_cli_lines[0].visible = int(floor(t * 8.0)) % 2 == 0
		_cli_lines[1].scale.x = 18.0 + 14.0 * (0.5 + 0.5 * sin(t * 11.0))
		_cli_lines[2].scale.x = 14.0 + 12.0 * (0.5 + 0.5 * cos(t * 13.0))

	# Reset key depression before applying active typing strokes.
	for k in keys:
		k.position.y = 4.8

	# Compute exact rig-local inverse directly so hand placement matches world_grip
	# deterministically even before a scene-tree transform propagation pass.
	var inv_self: Transform3D = transform.affine_inverse()
	var grip_local: Vector3 = inv_self * world_grip

	for i in hands.size():
		var side: float = -1.0 if i == 0 else 1.0
		var phase: float = t / TYPING_STROKE_PERIOD_SEC - float(i)
		var key_idx: int = 8 + 4 * i + posmod(floori(phase * 0.5), 4)
		var key_node: Node3D = keys[key_idx]
		var press_down: float = maxf(0.0, cos(phase * PI)) * typing_active * (1.0 - cli_lift)
		key_node.position.y -= 2.4 * press_down

		var shoulder: Vector3 = body.transform * Vector3(34.0 * side, -4.0, 6.0)
		var typing_hand: Vector3 = board.transform * key_node.position + Vector3(0.0, 14.0 - press_down * 8.0, 0.0)

		var target_hand: Vector3
		if i == 0:
			# Left arm (-X): types -> lifts off keys in a ready-to-build poise during reading hold
			# -> carries & snaps each menu block -> rests naturally while presenting.
			var prep_left: Vector3 = shoulder + Vector3(-16.0, 6.0 + 2.8 * sin(t * 7.0), 18.0)
			var idle_left: Vector3 = shoulder + Vector3(-12.0, -8.0 + 2.5 * sin(t * 6.5), 6.0)
			target_hand = typing_hand.lerp(prep_left, typing_done)
			target_hand = target_hand.lerp(idle_left, cli_lift)
			target_hand = target_hand.lerp(grip_local, carry_weight)
			target_hand = target_hand.lerp(idle_left, presenter_weight)
		else:
			# Right arm (+X): types -> grips the CLI deck edge to prepare lifting it -> cradles deck cleanly.
			var prep_right: Vector3 = board.position + Vector3(26.0, 6.0 + 1.5 * sin(t * 6.0), 6.0)
			var hold_cli: Vector3 = board.position + Vector3(-16.0, -2.0, 4.0)
			target_hand = typing_hand.lerp(prep_right, typing_done)
			target_hand = target_hand.lerp(hold_cli, cli_lift)

		hands[i].position = target_hand
		hands[i].rotation.z = -side * 0.14 * (1.0 - press_down)

		var arm_vec: Vector3 = target_hand - shoulder
		var arm_len: float = maxf(0.5, arm_vec.length())
		var dir: Vector3 = arm_vec / arm_len
		var up_ref: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.96 else Vector3.FORWARD
		var arm_basis: Basis = Basis.looking_at(dir, up_ref).scaled_local(Vector3(ARM_THICKNESS_PX, ARM_THICKNESS_PX, arm_len))
		arms[i].transform = Transform3D(arm_basis, (shoulder + target_hand) * 0.5)
