# Pong AI Overdrive

*[Read in English](README.md)*

> Tu voulais jouer à Pong. Elles voulaient gagner. Elles n'ont jamais lu les règles.

C'est Pong. Deux raquettes, une balle, la technologie de 1972.
Sauf qu'en face c'est une IA, qu'elle triche, et qu'elle en est fière.
Il y en a **20**. Oui, c'est parti en vrille. Non, personne ne m'a arrêté.

## Ce qui ne va pas dans ce jeu

- **ChatGPT** invente des balles qui n'existent pas. Une seule est vraie. Il est sûr de lui pour toutes.
- **Ernie** envoie des taxis sans chauffeur sur le terrain. Ils avalent la balle, réfléchissent à l'éthique, puis foncent dans ton but.
- **DeepSeek** éteint la lumière, parce que les abysses, c'est moins cher.
- **MiniMax** joue sur un sol plein de sang. On n'en parle pas.
- **Qwen** fait CTRL+Z sur tes meilleurs coups, puis te colle une mise à jour en plein échange.
- **Kimi** écrase l'arène dans une presse hydraulique et laisse un fantôme te relancer la balle.
- **LongCat** est un chat long. C'est toute la blague. Elle marche.

Et treize autres, tout aussi raisonnables.

## ⚠️ Équilibrage en cours

Les boss sont **encore en train d'être équilibrés**. Certains tapent trop fort. D'autres sont en pleine crise existentielle. Ça change à chaque version.
Le jeu est fait pour être dur : une triche commence poliment, puis elle te casse les jambes.
Si un boss te paraît injuste, c'est soit un bug, soit sa personnalité. [Ouvre un ticket](https://github.com/alphaziod/pong-ai-overdrive/issues), on saura lequel des deux.

## Télécharger

Dans la [dernière version](https://github.com/alphaziod/pong-ai-overdrive/releases/latest) :

| Système | Fichier | Ensuite |
|---|---|---|
| Linux | `Pong-AI-Overdrive-x86_64.AppImage` | `chmod +x`, puis lance-le |
| Windows | `Pong-AI-Overdrive-Windows-x86_64.exe` | lance-le |

Windows peut dire qu'il ne connaît pas ce programme. Normal : l'exe n'est pas signé.

**Mises à jour :** quand une nouvelle version sort, un bouton apparaît dans le menu. Un clic la télécharge, la vérifie et relance le jeu. Au démarrage, le jeu demande seulement à GitHub le numéro de la dernière version, et rien n'est téléchargé avant ton clic.

## Débloquer Mapperatorinator

Mapperatorinator est un boss bonus qui se débloque avec un fichier `.zip` externe (non inclus dans le jeu). Tu l'ajoutes une seule fois :

1. Bats les 5 niveaux du Pong normal. Le bouton rose **DEBLOQUER MAPPERATORINATOR** apparaît dans le menu.
2. Clique dessus, puis sur **TELECHARGER LE .ZIP** : ça ouvre la [page MEGA](https://mega.nz/folder/xi8lhQiB#NgLHp2psbKlw_rgboI8oaw). Télécharge `Pong Overdrive.zip` et ne le décompresse pas.
3. Glisse le `.zip` sur la fenêtre du jeu, ou clique sur **CHOISIR LE FICHIER**.
4. Le bouton rose lance maintenant Mapperatorinator.

Le jeu n'accepte que le dernier `.zip`. S'il refuse le tien ou demande une mise à jour, retélécharge `Pong Overdrive.zip`. Ce combat est libre : pas de tokens, pas de succès, pas de progression perdue.

## Commandes

| | |
|---|---|
| Bouger | souris |
| Smasher | **Espace** |
| Pause | Échap |
| Plein écran | F |
| Français / English | L |

## Depuis les sources

Ouvre `project.godot` avec Godot 4.8 et appuie sur **F5**.

## Les responsables

- **Saya** : les idées, les règles, la musique, les décisions, et toutes les conneries dans le jeu (dont chaque « non, encore pire »).
- **Dev** : **Claude Opus 5.6**, **Gemini Neon**, **Gemini Carbon** et **GPT Astra**, qui ont accepté de construire un jeu où ils se font taper dessus. 100 % vibe codé, et certifié par personne.
- **Images** : générées avec **MiniMax** et **Kimi**.
- **Musiques** : faites par Saya avec Suno. La sélection d'origine comprend aussi « 0 to 100 », « Ganxta » et « No Time » de [Of Far Different Nature](https://opengameart.org/users/of-far-different-nature), utilisés sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) avec égalisation du volume et atténuation des aigus.

Pong AI Overdrive est une parodie indépendante. Les marques et logos appartiennent à leurs propriétaires, qui n'ont rien demandé.
