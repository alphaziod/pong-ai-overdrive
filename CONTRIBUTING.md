# Contributing code

[Français](CONTRIBUTING.fr.md)

Keep a pull request focused on one change. Describe the behavior before and after, how to reproduce it, and how you checked it. If an AI agent writes code for you, give it this guide and review its diff.

## Before an agent edits code

1. Reproduce the problem or define an observable acceptance criterion. Trace the entry point, callers, state changes and tests. Separate evidence from guesses.
2. Name the responsibility of each file you intend to change. Check for an existing implementation first. Keep unrelated cleanup and other people's edits out of the patch.
3. Identify what must stay true across modes, retries and saved games. If two interpretations change the rules, ask before choosing one.

## Where code belongs

| Change | Owner |
| --- | --- |
| Common simulation and match flow | `scripts/pong_core.gd` and `scripts/fight.gd` coordinate the loop. Put distinct match rules in focused scripts under `scripts/fight/`. |
| One opponent | Its script under `scripts/cheats/`. Keep its special cases there. |
| One map | One script under `scripts/cheats/maps/` using `map_behavior.gd`. Register it in `catalog.gd`. Shared rhythm logic lives in `scripts/cheats/mapper/`. |
| Presentation and input | Draw in `scripts/renderer/`, play sound through `scripts/sound_board.gd`, handle navigation in `scripts/routing/`. |

**Split by reason to change.** If the new block has its own state, reset rules and tests, give it a named script with a small interface. If it only clarifies one calculation, use a local function. A new heading inside a long file does not separate responsibilities. Avoid catch-all helpers and one-line wrappers.

For example, a timing correction for one map belongs in that map's script. A growing list of map IDs inside the shared update loop is a reason to move the logic back to each map. Extract shared behavior only when the callers follow the same rule.

## While writing GDScript

- Give each piece of state one owner. Rendering reads the result. It must never advance the simulation, award points or decide a collision.
- Preserve the normal game loop. No teleporting, skipped turns or forced outcomes to make a scenario pass.
- Use typed interfaces. Define a tuning value once near its owner, name its unit (`delay_sec`, `width_px`) and explain non-obvious constraints in English. Keep identifiers and comments in English.
- Validate external input at the boundary. Report the failing operation and reason. Preserve the last good save if writing fails. Release resources and disconnect temporary listeners on exit or restart.
- Remove the replaced path and abandoned experiments. If a fix fails, revisit the evidence before adding another guard or delay.

## Verify the change

Add a regression test under `tests/` that exercises the real code. Cover a normal case and a boundary or restart. For a bug, show that the test fails before the fix. Keep expected results independent of the production formula.

From the repository root on Linux with Godot 4.8, run the relevant suite in a disposable profile. Replace `core_test.gd` with the suite you need. The subshell keeps your usual environment intact.

```bash
(
  set -e
  profile=$(mktemp -d)
  export XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
  godot --headless --path . --import
  godot --headless --audio-driver Dummy --path . -s res://tests/core_test.gd
  # For changes shared across modes, also run the full suite here
  # bash packaging/tests.sh "$(command -v godot)"
)
```

Read the logs even on success. For input or presentation changes, also run the game, use the affected controls and check the visible or audible result. State which checks were automated, which were manual and what remains unverified.

Before submitting, inspect `git status --short` and the staged diff. Include required Godot UIDs. Exclude generated reports, caches, personal paths, credentials, local saves and assets you cannot redistribute.
