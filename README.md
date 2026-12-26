# Pong AI Overdrive

*[Lire en français](README.fr.md)*

> You wanted to play Pong. They wanted to win. They have never read the rules.

This is Pong. Two paddles, one ball, 1972 technology.
Except the other paddle is an AI, it cheats, and it is proud of it.
There are **21 of them**. Yes, it got out of hand. No, nobody stopped me.

## What is wrong with this game

- **ChatGPT** makes up balls that do not exist. Only one is real. It is confident about all of them.
- **Ernie** sends self-driving taxis onto the court. They swallow the ball, think about ethics, then drive into your goal.
- **DeepSeek** turns the lights off, because the abyss is cheaper.
- **MiniMax** plays on a floor full of blood. We do not talk about it.
- **Qwen** presses CTRL+Z on your best shots, then forces an update on you in the middle of a rally.
- **Kimi** squeezes the arena in a hydraulic press and lets a ghost throw the ball back.
- **Mapperatorinator** maps the court to its own song, stops the game to rewind the music, then sends you to play osu!. It needs its maps: [see below](#mapperatorinator-get-its-maps).
- **LongCat** is a long cat. That is the whole joke. It works.

And thirteen more, all just as reasonable.

## ⚠️ Balancing in progress

The bosses are **still being balanced**. Some hit too hard. Some are having an existential crisis. It changes with every version.
The game is meant to be hard: a trick starts out polite, then it breaks your legs.
If a boss feels unfair, it is either a bug or its personality. [Open an issue](https://github.com/alphaziod/pong-ai-overdrive/issues) and we will find out together.

## Download

From the [latest release](https://github.com/alphaziod/pong-ai-overdrive/releases/latest):

| System | File | Then |
|---|---|---|
| Linux | `Pong-AI-Overdrive-x86_64.AppImage` | `chmod +x` it, run it |
| Windows | `Pong-AI-Overdrive-Windows-x86_64.exe` | run it |

Windows may say it does not know this program. Fair enough: the exe is not signed.

**Updates:** when a new version is out, a button shows up in the menu. One click downloads it, checks it and restarts the game. At startup the game only asks GitHub for the latest version number, and nothing is downloaded before you click.

## Controls

| | |
|---|---|
| Move | mouse |
| Smash | **Space** |
| Pause | Escape |
| Full screen | F |
| Français / English | L |

In the settings: smash with the click too, turn the screen shake, the glow or the music pulse down, hide the AI speech bubbles, and choose the voice of Teto (Japanese, English or off).

## Mapperatorinator: get its maps

This boss plays on real osu! maps. They are not in the game, so you add them once:

1. Beat the 5 levels of normal Pong. The pink button **DOWNLOAD HIS OSU! MAPS** shows up on the menu.
2. Click it, then **DOWNLOAD THE MAP**: it opens [this page](https://mega.nz/folder/xi8lhQiB#NgLHp2psbKlw_rgboI8oaw). Download `Pong Overdrive.zip` and do not unzip it.
3. Drop the `.zip` on the game window, or click **CHOOSE THE FILE**.
4. The pink button now starts the boss. Pick a map and play.

The game only accepts this `.zip`. If it refuses yours, download it again. This fight is free: no tokens, no achievements, no lost progress.

The maps: **Make a Move (Speed Up Ver.)** by Icon For Hire, mapped by Sotarks, and **im addicted (Cut Ver.)** by Lieless, mapped by Jacques with a difficulty by Saya.

## From source

Open `project.godot` with Godot 4.8 and press **F5**.

## Who is responsible

Saya: the ideas, the rules, the music, the decisions, and every "make it worse" in this project.
The code was written with Claude, Codex and Gemini, who agreed to build a game where they get beaten up. 100 % vibe coded, and certified by nobody.

The songs were made by Saya with Suno. The original selection also includes "0 to 100", "Ganxta" and "No Time" by [Of Far Different Nature](https://opengameart.org/users/of-far-different-nature), used under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with the volume evened out and the highs softened.

The announcer is Kasane Teto, the UTAU voice, sung with OpenUtau.

Pong AI Overdrive is an independent parody, not linked to osu!. Brands and logos belong to their owners, who did not ask for any of this.
