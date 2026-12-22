# My Avocado Journey

Half an avocado. One seed. A very interested cat.

A story-driven game in which everything is made of voxels and everything can be broken.

![The fridge](docs/fridge.png)

![The kitchen](docs/screenshot.png)

## Play it

1. Open Godot 4.8 and choose **Import**, then pick `project.godot` in this folder.
2. Wait a few seconds the first time while it imports.
3. Press **F5**. The game starts in the main menu.

To jump straight into a chapter while you work on it, open its scene (`scenes/chapter_1.tscn` or `chapter_2.tscn`) and press **F6**. In the editor every finished chapter is open in the menu.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move, look | W A S D, mouse | Left stick, right stick |
| Jump (twice when you are without the seed) | Space | A |
| Climb | Walk or jump against any edge | same |
| Dash | Shift | X |
| Switch between seed and bow | Q, mouse wheel, 1, 2 | LB |
| Seed: throw, hold for power | Left mouse | RT |
| Seed: slam | Right mouse, Ctrl | LT, B |
| Bow: take me there, hold to fly | Left mouse | RT |
| Bow: come here | Right mouse | LT |
| Call the seed, hold while standing still | E | Y |
| Pause, restart, music, controls list | Esc, R, M, Tab | Start, none, none, Back |

Hold Enter (or Y) to skip a scene. How long texts stay on screen, and whether tips appear at the bottom or in the corner, is up to you: Settings > Time to read and Tips.

On a receipt, S (or X) saves it as a picture in your Pictures folder.

## Chapter 1: The Fridge

Mom comes home, the avocado gets cut in half, and the half with the seed wakes up in the vegetable drawer. Six shelves up is the only way out. Every shelf teaches something: climbing, dashing, throwing, being light without the seed, butter, jelly, and finally the bow.

Falling puts you back at the last spot. Continue in the menu takes you to the shelf you had reached.

## Chapter 2: The Kitchen

The seed rolls off, and the cat wakes up. For somebody who is 1.7 units tall this room is 90 long, 71 wide and 28 high. The clock on the wall shows the real time.

- **With the seed** you are slow, but you can throw and slam. **Without it** you are fast and can double jump. Call it with E and it finds its way back from any floor.
- When the cat crouches and wiggles, a **!** appears and a red ring marks where it will land. That is your cue to dash.
- A pouncing cat cannot stop. If it hits furniture or a wall it gets **dizzy**. That is when you throw the seed at its head or slam next to it.
- Twice it jumps on a counter and pushes things onto you. Leave some string dangling in front of something solid and it comes down headfirst.
- If it steals the seed, run it down and touch its **tail**.
- **Freshness** is your health. Hits take real chunks out of you. Smash boxes, bags and the fruit bowl to find lime.
- You can shoot down the lamp, or rip two legs out from under the table.

## The wishbone bow

- The sight shows what a toothpick would hit. **Green arrow up**: "take me there" works. **Blue arrow down**: "come here" works. **Red cross**: toothpicks do not stick in metal and glass.
- "Come here" makes small things fly to you, drags chairs, and rips chunks out of anything fixed.
- **Tap** "take me there" instead of holding it and a bit of string stays behind. Cats cannot resist string.
- You have **two toothpicks**. They grow back while you stand on the ground.
- Every chapter gives him one toy and takes it away at the end. The bow does not fit through the cat flap.

At the end of each chapter you get a receipt with everything you did.

## Change things without code

| I want to change... | Go here |
|---|---|
| Every line of text, and what is on the receipt | `scripts/game/story.gd` |
| Speed, jumps, climbing, throw power | Open a chapter scene, click **Avocado**, look at the Inspector |
| How many toothpicks, how fast the string pulls | The numbers at the top of `scripts/player/bow.gd` |
| How tough or fast the cat is, and its **coat** | Open `scenes/chapter_2.tscn`, click **Cat** |
| Where food and furniture stand | Open `scenes/fridge.tscn` or `scenes/kitchen.tscn` and drag it around |
| How big the kitchen is, where the window and the cat flap are | The numbers at the top of `scripts/level/kitchen.gd` |
| Shelves, holes and light of the fridge | The lists at the top of `scripts/level/fridge.gd` |
| Colours and shapes of props and cat | Open the `.vox` files in `assets/` with MagicaVoxel (free). The kitchen uses the finer ones in `assets/props/fine` |
| The portrait of the boss | Paint over `tools/art/cat_portrait.png` (44 x 50 pixels), then run `python build_wall_props.py` in `tools/` |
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
docs/            GAME_DESIGN.md: story and ideas (spoilers). roadmap.xlsx: what comes next, and the balancing list
```

`game.gd` is what all chapters share. A new chapter is a script that extends `Game` plus a scene, and one line in `Story.CHAPTERS`.

Settings, progress and statistics are stored in `user://save.cfg` (Project > Open User Data Folder).

**How it stays fast:** neighbouring voxels that look the same are drawn as one bigger face, a whole piece of furniture is one draw call, and a wall nobody has hit yet is a single picture. Only what breaks turns into real voxels. The kitchen has about 3.5 million of them and needs fewer than 200 draw calls.

`tools/build_kitchen_scene.py` and `tools/build_fridge_scene.py` overwrite `kitchen.tscn` and `fridge.tscn`. Do not run them after you have moved things by hand.

## Before this goes on Steam

- The avocado, his rig and his three animations are Ionut's own work.
- The cat, the food, the furniture, Mom's hands, the old lemon, every sound, the music and the text are **AI-made placeholders**. Whatever is still in the game at release has to be declared on the Steam page, so replace what you can.
- The font is Pixelify Sans, free for commercial use under the Open Font License, with the digits 2 and 5 redrawn. Keep `PixelifySans-OFL.txt` next to it.

## Make a Windows build

**Project > Export > Windows > Export Project.** Godot offers to download the export templates the first time. The preset already includes the `.vox` files; without that setting a build would start with an empty kitchen.
