# A boss that is not in the game

*[Lire en français](README.fr.md)*

Suno: images, sounds, arena, charts and test, **without its music**.
The game never shows it: `.gdignore` makes Godot skip this folder, so nothing here is imported or exported. Its code stays in `scripts/cheats/suno.gd`, but no list of bosses names it.

To get it back, in a copy of the project taken at the commit that last changed this folder:

```bash
cp -r boss-local/files/. .
git apply boss-local/hooks.patch
```

Then put the `tube*.ogg` files back in `assets/music/`. Without them it has no song of its own.

Mapperatorinator used to be here. It is now in the game, and players add its maps themselves. Intentional (owner): `move.ogg` and the notes of the maps are never published. `scripts/updater.gd` sees `move.ogg` as a personal build and turns the update button off.
