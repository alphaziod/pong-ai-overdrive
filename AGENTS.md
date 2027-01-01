# Instructions for coding agents

Read [CONTRIBUTING.md](CONTRIBUTING.md) before editing. The [French guide](CONTRIBUTING.fr.md) covers the same rules.

- Trace the real call path and identify the owner of the behavior before writing code.
- Keep one responsibility per file. Give independent state and lifecycle rules their own script. Keep map-specific code in its map and opponent-specific code in its opponent.
- Keep changes scoped. Remove superseded code, preserve unrelated work and keep local assets and saves out of commits.
- Exercise the real game path. Report the commands, observed results, errors and untested behavior. A passing exit code alone is insufficient.
