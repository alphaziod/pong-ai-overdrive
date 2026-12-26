# Deux boss qui ne sont pas dans le jeu

*[Read in English](README.md)*

Mapperatorinator et Suno : code, images, sons et tests, **sans leurs musiques**.
Le jeu ne les affiche jamais : grâce à `.gdignore`, Godot saute ce dossier, donc rien d'ici n'est importé ni exporté.

Voulu (Saya) : ne jamais déplacer ces fichiers dans `assets/` ou `scripts/` sur `main`. `scripts/updater.gd` prend la présence de `mapper.gd` pour une version perso et coupe le bouton de mise à jour.

Pour les récupérer, dans une copie du projet prise au commit qui a modifié ce dossier en dernier :

```bash
cp -r boss-local/files/. .
git apply boss-local/hooks.patch
```

Ensuite, remettre `move.ogg` et les `tube*.ogg` dans `assets/music/`. Sans eux, les deux boss n'ont pas de musique à eux.
