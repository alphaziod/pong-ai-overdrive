class_name OpenAICheat
extends BossCheat

# Direct port of ChatGPT's two hallucinations (invented balls + TRIO) from
# reference-2/maquette-arcade/overdrive.js:144-165, 213, 256-259, 289-291.

func id() -> String:
	return "openai"

func display_name() -> String:
	return "HALLUCINATION"

func intro_line() -> String:
	return "UNE SEULE BALLE EST VRAIE. PEUT-ETRE."

func boss_title() -> String:
	return "SEIGNEUR DES 12 ETAPES"

func hack_line() -> String:
	return "+ BALLES = VRAIES + INVENTEES"

func start(fight: OverdriveFight) -> void:
	fight.hallu = fight.forced_variant if fight.forced_variant >= 0 else fight.rng.next_int(2)

func always(fight: OverdriveFight, dt: float) -> void:
	fight.trio.step(fight, dt)
	if fight.is_cheat_active("openai") and fight.hallu == 1 and not fight.trio.active():
		for ball in fight.balls:
			if ball.vx < 0.0 and ball.was > 0.0 and ball.x > 340.0:
				fight.trio.start(fight, ball)
				break
	fight.fakes.step(fight, dt)

func outplayed(_fight: OverdriveFight) -> bool:
	return true

func clear(fight: OverdriveFight) -> void:
	fight.fakes.clear()
	fight.trio.clear()
