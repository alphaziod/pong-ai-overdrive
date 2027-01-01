# Pong AI Overdrive — architecture de la bêta

## Moteur partagé
- `scenes/main.tscn` démarre `core/main.gd`.
- `core/` possède la boucle, les entrées, la balle et les raquettes.
- `core/fight/` orchestre les rounds, le service, le rythme et les collisions.
- `core/renderer/` dessine le terrain commun et le HUD.
- `core/cheats/` abrite le contrat BossCheat, le registre et les modes spéciaux.
- `core/reworks/` contient le sélecteur, la scène de base, les particules et le mix.

## Boss actifs
- Une refonte vit dans `bosses/<id>/`. Chaque dossier suit le même plan.
- `<id>.tscn` contient le terrain. `<id>.gd` porte ses règles de combat.
- `arena/` anime la salle et ses éléments. `shaders/` traite ses matériaux.
- `sfx/` fournit les échantillons et les couches sonores par événement.
- Enregistrer la scène dans `ReworkRoster.SCENES`. Tester le duel et la reprise.
- Le drapeau `ReworkRoster.ENABLED` remplace uniquement Full Cheat par Refontes.
- Overdrive classique conserve son parcours. Un duel bêta ne valide aucun palier.

## Création des ressources
- [Outils des agents](tools/agents/README.md) et recettes Atelier et HypBR. Aucun serveur lancé par le jeu.

## Archives jouables
**NE PAS TOUCHER `bosses_old/`.**
- Le registre classique instancie les classes Legacy des vingt boss.
- Les correctifs communs appartiennent à `core/`. Aucune branche bêta dans les archives.
- Après migration complète, basculer le registre et les tests avant de retirer les archives.
- Vérifier les UID, les imports, puis les tests avec un profil Godot isolé.
