# Outils de création du jeu

Depuis le dossier qui contient `project.godot`, lancer `tools/agents/source` pour voir les onze révisions. Sans argument, la commande reste hors ligne. Avec un nom, elle récupère uniquement les sources demandées dans `tools/agents/.cache` et renvoie le chemin absolu. Git et Python 3 suffisent pour ce sélecteur. Les versions sont fixées dans [sources.lock](sources.lock).

Ne lancer que le processus nécessaire à la tâche. Préférer une commande ponctuelle. Pour MCP, utiliser une connexion stdio temporaire dans la session de travail, fermer le client après usage et vérifier la fin du processus. Pour les extensions Godot, travailler sur une copie isolée et la fermer à la fin. Aucun enregistrement automatique dans les clients, aucun service au démarrage. Garder les caches, les modules tiers et les profils de test hors du dépôt. Vérifier la licence de la révision retenue avant diffusion.

## Recettes de cette arène

`bash tools/agents/rebuild atelier` exporte la planche de huit poses 32 × 44 de [Pelagia](pelagia.json) avec la CLI Rust. Le premier lancement compile Atelier si son binaire de développement est absent. Le chemin généré est affiché et comparé à la texture intégrée.

`bash tools/agents/rebuild hypbr` synthétise la fonte humide de MiniMax sur CPU. Python 3.10+, NumPy 1.24+ et Pillow 10+ sont nécessaires. La normale OpenGL et la carte ORM (occlusion, rugosité, métal) alimentent le shader des carreaux. Voir [la licence HypBR](HypBR-LICENSE). Les commandes laissent leurs sorties dans un dossier temporaire sans modifier le jeu.

## Choisir une source

| Clef | Usage et entrée après récupération |
| --- | --- |
| [atelier](https://github.com/marmikshah/atelier) | Pixel art, palettes, animation, atlas. Utiliser la recette ci-dessus. Pour MCP temporaire, exécuter le binaire avec `--compact`. Éviter l’installeur qui configure les clients. |
| [hypbr](https://github.com/wrong-nebula/hypbr) | Depuis les sources, `python3 -Bs -m hypbr.cli list`. Le sélecteur limite le téléchargement au générateur. |
| [materialpilot](https://github.com/SS-360/materialpilot) | Graphes de matériaux éditables. Requiert Material Maker 1.7, Godot 4.7 pour les sources et une session graphique pour les aperçus. Après compilation, `node packages/cli/dist/main.js doctor`. |
| [lumina-sfx](https://github.com/LuminaBench/lumina-sfx) | Bruitages par couches. Depuis les sources, `node scripts/choose.mjs "water bubbles" --clean`. Licence séparée pour la bibliothèque. Distribuer seulement les rendus autorisés. |
| [plinkfx](https://github.com/maximilianfeix/plinkfx) | Bruitages paramétriques et variantes. Après compilation, `node dist/cli.js list`. Sons CC0, code MIT. |
| [texelatlas](https://github.com/wrong-nebula/texelatlas) | Références de rendu, exemples WebGL2 et éclairage. Consulter la documentation, vérifier les droits de chaque exemple. |
| [sculta](https://github.com/wrong-nebula/sculta) | Modélisation de pièces mécaniques et export GLB. Voir les exemples du README et `cargo build --release`. |
| [bonedry](https://github.com/wrong-nebula/bonedry) | Squelettes et poses articulées. `cargo build --release -p bonedry-cli`. |
| [godot-mcp](https://github.com/Coding-Solo/godot-mcp) | Pont Godot sans installation permanente. Après compilation, `node build/index.js`. MIT. |
| [signalcompose](https://github.com/signalcompose/godot-mcp) | Intégration éditeur. Lire la licence Source-Available et le guide de `plugins/godot-mcp`. |
| [godot-mcp-pro](https://github.com/youichi-uda/godot-mcp-pro) | Tests interactifs sur copie de travail. Extension MIT, serveur Free Edition sous PolyForm Shield. Depuis `server/` après compilation, `node build/index.js`. |

Pour une vérification simple de scène, Godot et un profil XDG temporaire suffisent. Les ponts n’ont pas besoin de tourner ensemble. Contrôler le rendu en mouvement, le contraste de la balle, les alertes, l’extinction et le temps par image avant d’intégrer un asset.
