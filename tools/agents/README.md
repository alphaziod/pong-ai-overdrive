# External Agent Asset & Verification Toolchain (On-Demand)

From the directory containing `project.godot`, run `tools/agents/source` to list all 16 pinned external tools. Without arguments, the script stays completely offline. Passing a key fetches only that pinned revision into `tools/agents/.cache` (git-ignored) and prints its absolute path. Revisions are locked in [sources.lock](sources.lock).

## Usage Policy (No Global Install, Zero Idle Daemons)

- **Never install globally or register persistent MCP servers** in user/editor client configs.
- Launch only the specific tool required for the current asset or verification task, prefer one-shot CLI invocations or a short-lived stdio MCP session scoped to the active work step, and terminate the process as soon as the step finishes.
- When running Godot editor bridges or visual checks, operate on an isolated XDG profile (`XDG_DATA_HOME` in a temporary directory) so player saves are never touched.
- Keep `.cache/`, compiled binaries, and scratch outputs out of Git. Check each tool's license before shipping generated assets.

## Existing Arena Recipes

- `bash tools/agents/rebuild atelier` exports the 8-pose 32x44 sprite sheet for [Pelagia](pelagia.json) using the Rust `atelier` CLI (builds on first run if missing) and compares it against the integrated texture.
- `bash tools/agents/rebuild hypbr` synthesizes MiniMax's wet cast-iron PBR maps (OpenGL Normal + ORM) on CPU using Python 3.10+, NumPy, and Pillow. See [HypBR-LICENSE](HypBR-LICENSE).

## Pinned Tool Catalog

### `wrong-nebula` 2D/3D Asset Pipeline (Git-versioned, Rust-native, local)

| Key | Purpose & Entry Point After Fetch |
| --- | --- |
| [planner](https://github.com/wrong-nebula/planner) | Single MCP orchestrator driving Clipen, Sculta, Hullyeah, BoneDry, Jolteon & RootCause in parallel with DAG dependency resolution and SHA-256 caching (~3x lower context footprint than loading 6 MCPs separately). Build via `cargo build --release`. |
| [clipen](https://github.com/wrong-nebula/clipen) | Clean 2D vector art (HUD, UI, icons, badges, crisp-alpha SVG/PNG sprites) with visual audit sheets and direct 2D-to-3D extrusion handoff. |
| [sculta](https://github.com/wrong-nebula/sculta) | Parametric hard-surface 3D modeling (paddles, arena props, bosses, weapons) exporting directly to `.glb` / `.gltf` with geometric linting and automatic rollback. `cargo build --release`. |
| [hullyeah](https://github.com/wrong-nebula/hullyeah) | Game-ready 3D mesh optimizer for Godot: quad retopo / QEM decimation, UV packing, Normal + AO + ORM glTF baking, LODs, and convex collision hulls in milliseconds. |
| [bonedry](https://github.com/wrong-nebula/bonedry) | Automatic per-part rigging, mechanical joints, and procedural animations exported to `.glb`. `cargo build --release -p bonedry-cli`. |
| [jolteon](https://github.com/wrong-nebula/jolteon) | OpenPBR / path-tracing renderer for high-quality pre-rendered 2D sprites and visual agent previews. |
| [rootcause](https://github.com/wrong-nebula/rootcause) | Procedural environment and terrain generation feeding into the 3D/2.5D pipeline. |
| [texelatlas](https://github.com/wrong-nebula/texelatlas) | Rendering and lighting reference gallery / WebGL2 examples. Check license per example before reusing. |
| [hypbr](https://github.com/wrong-nebula/hypbr) | CPU procedural PBR texture generator (`python3 -Bs -m hypbr.cli list`). Sparse checkout limited to `hypbr/`. |

### Pixel Art, Materials, Offline SFX & Godot Bridges

| Key | Purpose & Entry Point After Fetch |
| --- | --- |
| [atelier](https://github.com/marmikshah/atelier) | Git-versioned pixel art, palettes, animations, and Godot-ready texture atlases (`--compact` for temporary stdio MCP; avoid installers that mutate client configs). |
| [materialpilot](https://github.com/SS-360/materialpilot) | Editable `.ptex` procedural PBR material graphs for Material Maker & Godot (`node packages/cli/dist/main.js doctor`). |
| [lumina-sfx](https://github.com/LuminaBench/lumina-sfx) | Offline layered foley & SFX studio (`node scripts/choose.mjs "water bubbles" --clean`). Check sample library license before distributing renders. |
| [plinkfx](https://github.com/maximilianfeix/plinkfx) | Pure-code CC0 procedural game SFX (hits, UI, lasers, loops) calibrated to BS.1770 LUFS / -1 dBTP with deterministic variants (`node dist/cli.js list`). |
| [godot-mcp](https://github.com/Coding-Solo/godot-mcp) | Lightweight Godot MCP bridge (`node build/index.js`, MIT). |
| [signalcompose](https://github.com/signalcompose/godot-mcp) | Editor integration bridge (`plugins/godot-mcp`). Review Source-Available license before use. |
| [godot-mcp-pro](https://github.com/youichi-uda/godot-mcp-pro) | Interactive scene/runtime testing bridge on an isolated working copy (`server/` -> `node build/index.js`, PolyForm Shield Free Edition). |

## Verification Reminder

Do not run all bridges simultaneously. Always validate motion readability, ball/UI contrast, frame timing (< 16.67 ms at 1080p), and clean headless test passes before integrating any generated asset.
