# Un boss qui n'est pas dans le jeu

*[Read in English](README.md)*

Suno : images, sons, arène, partitions et test, **sans ses musiques**.
Le jeu ne l'affiche jamais : grâce à `.gdignore`, Godot saute ce dossier, donc rien d'ici n'est importé ni exporté. Son code reste dans `scripts/cheats/suno.gd`, mais aucune liste de boss ne le cite.

Pour le récupérer, dans une copie du projet prise au commit qui a modifié ce dossier en dernier :

```bash
cp -r boss-local/files/. .
git apply boss-local/hooks.patch
```

Ensuite, remettre les `tube*.ogg` dans `assets/music/`. Sans eux, il n'a pas de musique à lui.

Mapperatorinator était ici. Il est maintenant dans le jeu, et les joueurs ajoutent ses maps eux-mêmes. Voulu (Saya) : `move.ogg` et les notes des maps ne sont jamais publiés. `scripts/updater.gd` prend la présence de `move.ogg` pour une version perso et coupe le bouton de mise à jour.
