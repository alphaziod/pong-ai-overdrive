# Two bosses that are not in the game

*[Lire en français](README.fr.md)*

Mapperatorinator and Suno: code, images, sounds and tests, **without their music**.
The game never shows them: `.gdignore` makes Godot skip this folder, so nothing here is imported or exported.

Intentional (owner): never move these files into `assets/` or `scripts/` on `main`. `scripts/updater.gd` sees `mapper.gd` as a personal build and turns the update button off.

To get them back, in a copy of the project taken at the commit that last changed this folder:

```bash
cp -r boss-local/files/. .
git apply boss-local/hooks.patch
```

Then put `move.ogg` and the `tube*.ogg` files back in `assets/music/`. Without them the bosses have no song of their own.
