# Contribuer au code

[English](CONTRIBUTING.md)

Une pull request traite un seul sujet. Décris le comportement avant et après, les étapes pour le reproduire et les vérifications effectuées. Si tu utilises un agent IA, donne-lui ce guide et relis ses modifications.

## Avant que l’agent modifie le code

1. Reproduis le problème ou définis un résultat observable. Suis le chemin depuis le point d’entrée jusqu’aux changements d’état. Lis les appels et les tests. Sépare les faits des hypothèses.
2. Nomme la responsabilité de chaque fichier à modifier. Cherche d’abord si le code existe déjà. Laisse de côté le nettoyage sans rapport et les modifications des autres contributeurs.
3. Identifie ce qui doit rester vrai entre les modes, les redémarrages et les sauvegardes. Si deux interprétations changent les règles du jeu, demande une précision avant de choisir.

## Où mettre le code

| Changement | Emplacement |
| --- | --- |
| Simulation commune et déroulement du match | `scripts/pong_core.gd` et `scripts/fight.gd` coordonnent la boucle. Isole chaque règle de match autonome dans un script de `scripts/fight/`. |
| Un adversaire | Son script dans `scripts/cheats/` contient ses cas particuliers. |
| Une map | Un script par map dans `scripts/cheats/maps/`, basé sur `map_behavior.gd` et enregistré dans `catalog.gd`. La logique rythmique commune va dans `scripts/cheats/mapper/`. |
| Affichage et interactions | Dessin dans `scripts/renderer/`, son via `scripts/sound_board.gd`, navigation dans `scripts/routing/`. |

**Un fichier, une responsabilité.** Si un bloc a son propre état, ses règles de réinitialisation et ses tests, donne-lui un script nommé et une interface courte. Pour clarifier un calcul isolé, une fonction locale suffit. Ajouter un titre dans un gros fichier ne sépare aucune responsabilité. Évite les fichiers fourre-tout et les fonctions qui se contentent de transmettre un appel.

Exemple concret, un décalage de timing propre à une map se corrige dans son script. Si les conditions sur les identifiants de maps s’accumulent dans la boucle commune, replace chaque cas dans sa map. Mutualise uniquement quand les appelants suivent la même règle.

## Pendant l’écriture du GDScript

- Une seule partie du code modifie chaque état. Le rendu lit le résultat. Il ne fait jamais avancer la simulation, ne donne aucun point et ne décide d’aucune collision.
- Respecte la boucle de jeu. Aucune téléportation, aucun tour sauté, aucun résultat forcé pour faire réussir un scénario.
- Type les interfaces. Définis chaque réglage une seule fois près du code concerné. Nomme son unité (`delay_sec`, `width_px`). Écris les identifiants et commentaires en anglais et explique les contraintes non évidentes.
- Valide les entrées externes dès leur lecture. En cas d’erreur, indique l’opération et la cause. Préserve la dernière sauvegarde valide si l’écriture échoue. Libère les ressources et déconnecte les signaux temporaires à la sortie ou au redémarrage.
- Supprime le code remplacé et les essais abandonnés. Si une correction échoue, reprends le diagnostic avant d’empiler des conditions ou des délais.

## Vérifier la contribution

Ajoute dans `tests/` un test qui exerce le vrai code. Couvre un cas normal et une limite ou un redémarrage. Pour un bug, montre que le test échoue avant la correction. Évite de recopier la formule du jeu pour calculer le résultat attendu.

Depuis la racine du dépôt sous Linux avec Godot 4.8, lance la suite concernée dans un profil temporaire. Remplace `core_test.gd` par le test voulu. Le sous-shell préserve ton environnement habituel.

```bash
(
  set -e
  profile=$(mktemp -d)
  export XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
  godot --headless --path . --import
  godot --headless --audio-driver Dummy --path . -s res://tests/core_test.gd
  # Pour une modification commune à plusieurs modes, lance aussi la suite complète ici
  # bash packaging/tests.sh "$(command -v godot)"
)
```

Lis les journaux même en cas de succès. Pour les contrôles, le rendu ou le son, lance aussi le jeu, utilise les commandes concernées et vérifie le résultat à l’écran ou à l’écoute. Distingue les tests automatisés, les essais manuels et les points non vérifiés.

Avant l’envoi, vérifie `git status --short` et relis le diff à commiter. Inclus les UID Godot nécessaires. Écarte les rapports générés, caches, chemins personnels, secrets, sauvegardes locales et ressources sans droit de redistribution.
