# My Avocado Journey

Half an avocado. One seed. A very interested cat.

This is the first playable slice: **the kitchen boss fight**, with an opening scene, an ending, and a room you can take apart voxel by voxel.

![The kitchen](docs/screenshot.png)

## Play it

1. Open Godot 4.8 and choose **Import**, then pick `project.godot` in this folder.
2. Wait a few seconds the first time while it imports.
3. Press **F5**.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move, look | W A S D, mouse | Left stick, right stick |
| Jump (twice when you are without the seed) | Space | A |
| Dash | Shift | X |
| Throw the seed, hold for power | Left mouse | RT |
| Slam, needs the seed | Right mouse | B |
| Call the seed, hold while standing still | E | Y |
| Pause, restart, music, controls list | Esc, R, M, Tab | Start, none, none, Back |

Any key skips the opening.

## How the fight works

- **With the seed** you are slow, but you can throw and slam. **Without it** you are fast, can double jump, and everything wants your seed.
- When the cat crouches and wiggles, a **!** appears and a red ring marks where it will land. That is your cue to dash.
- A pouncing cat cannot stop. If it hits furniture or a wall it gets **dizzy**. That is when you throw the seed at its head or slam next to it.
- If it steals the seed, run it down and touch its **tail**.
- **Freshness** is your health. Hits take real chunks out of you. Smash boxes, bags and the fruit bowl to find lime.
- You can shoot the lamp down onto the cat.

## Change things without code

| I want to change... | Go here |
|---|---|
| Every line of text | `scripts/game/story.gd` |
| Speed, jumps, throw power, damage | Open `scenes/main.tscn`, click **Avocado**, look at the Inspector |
| How tough or fast the cat is, and its **coat** | Same scene, click **Cat** |
| Furniture placement | Open `scenes/kitchen.tscn` and drag it around |
| Colours and shapes of props and cat | Open the `.vox` files in `assets/` with MagicaVoxel (free) |
| Sounds and music | Replace the `.wav` with the same name in `assets/audio` |
| Keys | `scripts/game/controls.gd` |

## What is where

```
scenes/          main game, kitchen, lighting
scripts/voxel/   the destruction engine: grids, meshing, falling pieces, debris
scripts/player/  avocado, seed, camera
scripts/cat/     cat.gd is the brain, cat_rig.gd is the body
scripts/level/   the room and pickups
scripts/game/    story text, game flow, HUD, sound
assets/hero/     your original 2023 avocado, converted from avocado.blend
tools/           Python scripts that generated the assets
```

`tools/build_kitchen_scene.py` overwrites `kitchen.tscn`. Do not run it after you have moved furniture by hand.

## Before this goes on Steam

- The avocado, his rig and his three animations are Ionut's own work.
- The cat, the props, every sound, the music and the text are **AI-made placeholders**. Whatever is still in the game at release has to be declared on the Steam page, so replace what you can.
- The font is Pixelify Sans, free for commercial use under the Open Font License. Keep `PixelifySans-OFL.txt` next to it.

## Make a Windows build

**Project > Export > Windows > Export Project.** Godot offers to download the export templates the first time. The preset already includes the `.vox` files; without that setting a build would start with an empty kitchen.
