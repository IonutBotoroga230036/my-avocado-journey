# My Avocado Journey

Half an avocado. One seed. A very interested cat.

A story-driven game in which everything is made of voxels and everything can be broken.

![The kitchen](docs/screenshot.png)

## Play it

1. Open Godot 4.8 and choose **Import**, then pick `project.godot` in this folder.
2. Wait a few seconds the first time while it imports.
3. Press **F5**. The game starts in the main menu.

To jump straight into a chapter while you work on it, open its scene (`scenes/chapter_2.tscn`) and press **F6**.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move, look | W A S D, mouse | Left stick, right stick |
| Jump (twice when you are without the seed) | Space | A |
| Climb | Walk or jump against any edge | same |
| Dash | Shift | X |
| Throw the seed, hold for power | Left mouse | RT |
| String | Right mouse | LT |
| Switch the string: take me there / come here | Q or mouse wheel | LB |
| Slam, needs the seed | Ctrl, C or F | B |
| Call the seed, hold while standing still | E | Y |
| Pause, restart, music, controls list | Esc, R, M, Tab | Start, none, none, Back |

Any key skips an opening scene.

## The wishbone bow

The sight shows what would happen before you shoot.

- **Green, "take me there"**: hold to fly to whatever you hit. If there is an edge close above, he pulls himself up.
- **Blue, "come here"**: it comes to you instead. Small things fly, chairs get dragged, and from anything fixed it rips out a chunk.
- **Red cross**: toothpicks do not stick in metal and glass.
- **Tap instead of hold** and a bit of string stays behind. Cats cannot resist string.

It works the same with and without the seed.

## How the cat fight works

- **With the seed** you are slow, but you can throw and slam. **Without it** you are fast and can double jump. Call it with E and it finds its way back from any floor.
- When the cat crouches and wiggles, a **!** appears and a red ring marks where it will land. That is your cue to dash.
- A pouncing cat cannot stop. If it hits furniture or a wall it gets **dizzy**. That is when you throw the seed at its head or slam next to it.
- Twice it jumps on a counter and pushes things onto you. Leave some string dangling in front of something solid and it comes down headfirst.
- If it steals the seed, run it down and touch its **tail**.
- **Freshness** is your health. Hits take real chunks out of you. Smash boxes, bags and the fruit bowl to find lime.
- You can shoot down the lamp, or rip two legs out from under the table.

At the end you get a receipt with everything you did.

## Change things without code

| I want to change... | Go here |
|---|---|
| Every line of text, and what is on the receipt | `scripts/game/story.gd` |
| Speed, jumps, climbing, throw power | Open `scenes/chapter_2.tscn`, click **Avocado**, look at the Inspector |
| How tough or fast the cat is, and its **coat** | Same scene, click **Cat** |
| Furniture placement | Open `scenes/kitchen.tscn` and drag it around |
| Colours and shapes of props and cat | Open the `.vox` files in `assets/` with MagicaVoxel (free) |
| Sounds and music | Replace the `.wav` with the same name in `assets/audio` |
| Keys | `scripts/game/controls.gd` |
| Default volume and other settings | `scripts/game/save.gd` |

## What is where

```
scenes/          main menu, one scene per chapter, the rooms, lighting
scripts/voxel/   the destruction engine: grids, meshing, falling pieces, debris
scripts/player/  avocado, seed, bow and string, camera
scripts/cat/     cat.gd is the brain, cat_rig.gd is the body
scripts/level/   the rooms and pickups
scripts/game/    story text, game flow, menus, HUD, sound, saving, statistics, receipt
assets/hero/     your original 2023 avocado, converted from avocado.blend
tools/           Python scripts that generated the assets
```

`game.gd` is what all chapters share. A new chapter is a script that extends `Game` plus a scene, and one line in `Story.CHAPTERS`.

Settings, progress and statistics are stored in `user://save.cfg` (Project > Open User Data Folder).

`tools/build_kitchen_scene.py` overwrites `kitchen.tscn`. Do not run it after you have moved furniture by hand.

## Before this goes on Steam

- The avocado, his rig and his three animations are Ionut's own work.
- The cat, the props, every sound, the music and the text are **AI-made placeholders**. Whatever is still in the game at release has to be declared on the Steam page, so replace what you can.
- The font is Pixelify Sans, free for commercial use under the Open Font License, with the digits 2 and 5 redrawn. Keep `PixelifySans-OFL.txt` next to it.

## Make a Windows build

**Project > Export > Windows > Export Project.** Godot offers to download the export templates the first time. The preset already includes the `.vox` files; without that setting a build would start with an empty kitchen.
