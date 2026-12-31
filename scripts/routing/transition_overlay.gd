class_name TransitionOverlay
extends RefCounted

## Single source of truth for the unified glitch placeholder transition.
## Reuses the exact block-reveal visual language of `TransitionView.draw_back`
## so unfinished/placeholder screen transitions stay visually cohesive with the
## osu! menu <-> game aesthetic until dedicated animations replace each site.

const TransitionView = preload("res://scripts/cheats/mapper/transition_view.gd")

## Duration in seconds of the unified glitch placeholder transition.
## Tuned short enough to feel responsive on quick restarts/retries while
## remaining readable across the radial block-reveal pass. Valid range: > 0.05.
const GLITCH_PLACEHOLDER_DUR_SEC: float = 0.55

## Animation tick rate in Hz driving deterministic block slip and CRT tear noise.
const GLITCH_TICK_HZ: float = 14.0

## Brief post-reveal serve hold in seconds after a blocking match restart/retry
## so the player sees the court clearly before the ball launches.
const GLITCH_POST_HOLD_SEC: float = 0.25

var active: bool = false
var route_name: String = ""
var elapsed_sec: float = 0.0
var duration_sec: float = GLITCH_PLACEHOLDER_DUR_SEC
var block_gameplay: bool = false
var trigger_count: int = 0
var last_route: String = ""
var _on_complete: Callable = Callable()

## Starts (or restarts) the unified glitch placeholder transition for `p_route_name`.
## Set `p_block_gameplay = true` when restarting/retrying a live match so simulation
## and audio stay paused until the reveal finishes.
func trigger(p_route_name: String, p_block_gameplay: bool = false, p_duration_sec: float = GLITCH_PLACEHOLDER_DUR_SEC, p_on_complete: Callable = Callable()) -> void:
	if p_route_name.is_empty():
		push_error("TransitionOverlay.trigger called with empty route_name")
	if p_duration_sec <= 0.0:
		push_error("TransitionOverlay.trigger received non-positive duration: %s" % p_duration_sec)
		p_duration_sec = GLITCH_PLACEHOLDER_DUR_SEC
	active = true
	route_name = p_route_name
	last_route = p_route_name
	elapsed_sec = 0.0
	duration_sec = p_duration_sec
	block_gameplay = p_block_gameplay
	_on_complete = p_on_complete
	trigger_count += 1

## Cancels any active transition without firing its completion callback.
func cancel() -> void:
	active = false
	route_name = ""
	elapsed_sec = 0.0
	block_gameplay = false
	_on_complete = Callable()

## True while gameplay simulation should wait for the glitch reveal to finish.
func blocks_gameplay() -> bool:
	return active and block_gameplay

## Normalized progress [0.0 .. 1.0]; 0.0 = fully covered, 1.0 = fully revealed.
func progress() -> float:
	if not active:
		return 1.0
	return clampf(elapsed_sec / maxf(0.001, duration_sec), 0.0, 1.0)

## Advances the transition timer by `dt` seconds. Returns true while still active.
func step(dt: float) -> bool:
	if not active:
		return false
	elapsed_sec += maxf(0.0, dt)
	if elapsed_sec >= duration_sec:
		active = false
		block_gameplay = false
		var cb: Callable = _on_complete
		_on_complete = Callable()
		if cb.is_valid():
			cb.call()
		return false
	return true

## Renders the unified glitch block reveal over the full 456x256 HUD canvas.
func draw(gfx: ArcadeGfx, g: Canvas2D, light_mode: bool) -> void:
	if not active or gfx == null or g == null:
		return
	g.save()
	var strip_count_before: int = g.copy_strips.size()
	var u: float = progress()
	var tick: int = int(elapsed_sec * GLITCH_TICK_HZ)
	TransitionView.draw_back(null, gfx, g, u, tick)
	# Calm / light mode disables heavy horizontal screen tearing while keeping the block wipe.
	if light_mode and g.copy_strips.size() > strip_count_before:
		g.copy_strips.resize(strip_count_before)
	g.global_alpha = 1.0
	g.restore()
