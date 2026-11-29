# PoC demo progress log (branch `feature/playable-demo`, formerly `Maximus`)

Running notes so a later session can pick up where this one stopped. Newest status is at the top of "Status". Target: proof of concept due 11/20/26, tutorial to hideout playable (wiki Schedule, week 3).

## How to run and verify

- Godot 4.7.2 is at `E:/System/Downloads/Godot_v4.7.2-stable_win64.exe/` (use the `_console.exe` for headless runs).
- Blender 5.2 is at `C:/Program Files/Blender Foundation/Blender 5.2/blender.exe`.
- Headless script run: `<godot_console> --headless --path . --script <file.gd>`.
- Wiki is a separate repo: `https://github.com/reymenli/rat-king.wiki.git` (GDD, TDD, Schedule).

## Audit: what `main` had on 11/17/26

Working: player move and mouse look, rat follow / stay / move-to with navmesh, bridge and stack (collision only), pressure plate, lever, gate and sliding door scenes, a button based command wheel, the full lab and hideout model kits.

Missing or broken for the PoC:

| Area | State on `main` |
|---|---|
| Camera | Fixed tilt on a spring arm, no shoulder offset, no right click aim |
| Command wheel | Clickable buttons off to the left, no pause, no hold and release, no cancel |
| Command targeting | Aimed rat is read but ignored, commands always hit all rats |
| Interact key | `interact` action exists but the player never calls `Interactable.interact` |
| Lever | `lever_sound` not assigned in `lever.tscn`, so toggling hits a null call |
| Pressure plate | Area mask is layer 1 but rats are on layer 3, so rats never press it. Default needs 10 rats |
| Button, cage, key | Scenes hold only the model, no scripts |
| Hazards, faint and rejoin | Not started |
| Recruiting world rats | Not started (Rat_Manager only recruits its own children) |
| Bridge / stack visuals | Box mesh sized wrong (`box.size` set twice), no rats shown |
| HUD, dialogue box | Not started |
| Level_Manager | Scene only, no script, no area switching |
| Levels | Only test rooms. No tutorial, hideout, left, right or final zone |
| Rat King model | Player is a capsule, no model or animations |

Branches: `origin/feature/plate-lever` and `origin/rat-development` are both already merged into `main` (they are behind it), nothing extra to pull from them.

## Plan

1. Gameplay code: GTA style camera with right click aim, hold Q radial wheel, interact, targeting, recruiting, faint and rejoin, button, cage, key, hazard, pipe, HUD, dialogue, Level_Manager.
2. Levels in `Scenes/levels/` (tutorial, hideout, left zone, right zone, final zone).
3. Rat King model and animations made in Blender, exported to `assets/models/characters/rat_king/`.
4. Polish and zone content.

## What exists now (all on branch `feature/playable-demo`)

**Run the game:** main scene is `Scenes/main_menu.tscn` (Play, Settings with volume and controls, Exit). Play loads `Scenes/level_manager.tscn`. It holds the player, Rat_Manager and HUD, and loads areas from `Scenes/levels/` into itself (`Level_Manager.go_to`).

**Controls:** WASD move, Space jump (no sprint, so a jump clears about 4.6 m and the 6 m pits need Bridge), mouse look, hold right click to aim (zoom), scroll to zoom, V first person, E interact, F11 fullscreen (also a checkbox in Settings), hold Q for the command wheel, Esc opens the pause menu (Resume, Settings with volume and controls, Main Menu, Quit). The pause menu is `main_menu.tscn` with `pause_menu = true`, under `PauseLayer` in `level_manager.tscn`.

**Command wheel** (`Scripts/command_wheel.gd`): drawn in code at the screen centre. Hold Q, move the mouse onto a slice, let go to pick. Letting go in the middle or right clicking cancels. The game is paused while it is open. Slices are greyed out when the bank is too small. Vehicle (20), Fist (30) and Ratazord (100) unlock once the bank is big enough.

**Collision layers:** 1 world, 2 player, 3 rats, 4 camera blockers (invisible lids over pipe mouths, only the camera spring arm hits them), 5 the scientist's guard box (only the player hits it). Rats do not collide with each other (mask 1), so they cannot jam on plates. Trigger areas are on no layer and mask the player (2) and/or rats (4). Interactables are found by the aim ray through an Area3D or body on layer 1. An interactable with a `trigger` area (levers) can only be used while the player stands inside it.

**Scripts added:** `level_manager`, `hud`, `timed_button`, `cage`, `key`, `hazard`, `pipe`, `dialogue_trigger`, `main_menu`, `point_modifier`, `cheese_pickup`, `trophy_cheese`, `final_encounter`, `win_screen`. **Changed:** `player` (camera, aim, interact, hurt), `command_wheel`, `rat_manager` (targeting, recruiting, `gather`), `rats` (faint and rejoin, arrival, unstuck), `rat_structure` (rats fill the bridge and stack), `interactable` (shared highlight and prompt), `lever`, `pressure_plate` (label, mask fix), `gate` (buttons), `sliding_door` (now extends gate).

**Levels** are in `Scenes/levels/` and are edited in the Godot editor.

| Area | Content |
|---|---|
| `tutorial.tscn` | recruit 2 rats, lever door, plate door (Go To), key and cage (4 rats), Stack to a timed button, Bridge over a spike pit, plate and lever gate, pipe to hideout |
| `hideout.tscn` | hub with four tubes (tutorial, left, right, sealed final), furniture, loitering rats |
| `left_zone.tscn` | two plates (one command per rat), electrified pit, cage (6 rats), lever on a ledge |
| `right_zone.tscn` | timed button with spike slalom, key on a ledge, cage (6 rats), plate and lever door |
| `final_zone.tscn` | cracked wall (Giant Fist), live floor hall (Vehicle), second cracked wall, scientist encounter with the 100th rat, Ratazord, cheese |

**Test:** `tools/smoke_test.gd` plays the tutorial, zone pipes, final zone and win screen by script and prints PASS / FAIL (61 checks, all passed on 11/28/26). It reaches the final zone with the "Skip to the cheese" shortcut. It depends on the current level layouts and node names, so it will break once the levels are changed. Run it after gameplay changes:

    <godot_console> --headless --path . --script tools/smoke_test.gd

**Rat King model:** `assets/models/characters/rat_king/SK_RatKing.glb`, source in `blender/rat-king-character.blend`. Clips: Idle, Walk, Run, Jump, Interact, Ow, Command.

The player plays the clips from `player.gd` `_animate()` (Walk, Jump, Idle; the Run clip is not used), on interact (Interact), on a hazard (Ow) and on a wheel command (Command). `tools/post_import.gd` loops Idle, Walk, Run and Brace.

**Rat structure clips:** the three squad rats in `rat-king-lab.blend` have Brace (loops), Form and HopOut, exported in `SK_Rat_{E,F,G}.glb`.

`rat_structure.gd` mixes the three rat models, plays Form (staggered) then Brace when a Bridge or Stack is built, and `release()` plays HopOut before freeing the structure.

## Character direction (from the user, 11/17/26)

- **Rat King:** a mutated rat with human-like traits: rat head and build (long snout, big ears, pink hands and tail, hunched), dressed in a navy suit, white shirt, red tie, black sunglasses and a gold crown. No brow, no tank top, no cape. Personality close to Deadlock's Rat King: gruff New York street rat, calls his rats idiots but they're his idiots, obsessed with the cheese.
- **Scientist:** human-looking and regular, not a giant-headed Megamind: white lab coat, blue shirt, red tie, glasses, white hair with a receding hairline. His dialogue can still be the cackling mad scientist.
- **Dialogue:** casual, lowercase is fine, rough grammar on purpose. Keep it short. Control hints go in [brackets].
- **Modeling rules** (research notes): build each body part separately, never fuse arms into the torso, exaggerated proportions first (no stacked primitives poking through each other), clear silhouette, detail only on the face, expressive eyes, limited palette with light/dark gradients, an attitude in the rest pose.

## Known gaps and decisions

Bugs and what to check while playing are tracked in `docs/BUGS.md`.

- Bridge costs rats (team decision, 11/28/26): it needs 6 from the bank, which are tied up until Follow releases it. Stack needs 4 the same way. The wiki GDD still says both are free. The tutorial gives exactly 6 rats.
- **Farming rats is expected for now:** the areas hold only 22 unique recruitable rats before the final zone (tutorial 6, left 8, right 8) and Giant Fist needs 30. Areas reload on every visit, so rats can be recruited again until the team updates the levels. The GDD calls for 100 rats on the map, 99 before the scientist.
- Sprint was removed (user call, the maps are small). A walking jump clears about 4.6 m, pits are 6 m (3 cells) wide and Bridge is 6.6 m (`RAT_LENGTH` 1.1 per rat), so Bridge is the only way over. The old low ceilings over pits are gone.
- Commands go to: the rat under the crosshair, else the rats tagged with left click (yellow arrow, HUD shows the count), else every rat out. Tags clear after each command.
- While the wheel hovers Bridge or Stack, a see-through box shows where it will be built (green ok, red not enough rats or in the air). Structures are built the way the camera looks.
- Holding right click raises the Rat King's right arm toward the crosshair (`Scripts/point_modifier.gd`, a SkeletonModifier3D on top of the walk clips).
- Hideout tubes have a name sign and an invisible camera-only lid so the camera cannot slide into the dark pipe.
- Hazards send the player back to the last safe ground (teleport) instead of a physics knockback.
- Rats that cannot reach the player (closed door, ledge, pit) pop up next to the player after 1 second.
- "Go To" (the teammate's MOVE_TO command) sits in the wheel's eighth slot instead of "???".
- No sounds or music yet.
- HUD rat sticker is text only. Dialogue headshots are static renders (no expressions yet).
- The smoke test gate check was flaky once (random rat spawn spots). It prints rat positions if it fails again.

## Status

- 11/18/26: Rat King sunglasses placed by raycasting the face (sit in front of it, top bar, glints), gem seated on the tilted crown. Bridge/Stack can't be built while standing on rats, and Stack needs headroom (no stacking out of the map). Giant Fist always plays, it only breaks a wall when one is under the crosshair.
- 11/18/26: final zone rebuilt: cracked wall (Giant Fist), 8 m live floor hall (Vehicle), second cracked wall, then the scientist guards the cheese (blocks on collision layer 5, player only). Walking up plays the cutscene where the 100th rat runs out from behind him; Ratazord needs 100 and its mech smacks him aside. Cheese on the hideout table shows the win screen every time it's touched. Rat King and Scientist rebuilt from separate parts; the Rat King's parts are weighted only to their own bones.
- 11/17/26: Vehicle (20, faster, no jump, floor hazards don't hurt, Follow gets off), Giant Fist (30, aim at the cracked wall in the final zone), Ratazord (99, final zone only: breaks the glass, scientist flies off, 100th rat joins), cheese pickup, trophy cheese on the hideout table and win screen. Rats follow in single file along the player's path. Dialogue box stripe removed, glass panes shrunk so frames stop flickering. User feedback still TODO: the fused Rat King and Scientist models were rejected. Rat King must have a suit, sunglasses and a real crown, no unibrow, no tank top, arms must not fuse with the belly, keep the more rat-like shape. Scientist: normal head size, not Megamind (closer to the PvZ scientist zombie).
- 11/17/26: Rat King and Scientist rebuilt to the character direction. The Rat King is rigged with the same bone names and 7 clips, the Scientist is static and stands behind the glass in the final zone. Portraits re-rendered from them by `blender/make_portraits.py`.
- 11/17/26: dialogue cut to 13 short triggers with a royal Rat King and a clinical Scientist voice, control hints in [brackets]. Lines auto-advance (no Enter), play once per run (`Level_Manager.dialogue_seen`), and the box shows a headshot (`assets/ui/portraits/`, rendered by `blender/make_portraits.py`, Scientist is a placeholder bust). Pause menu Settings has "Skip to the cheese" (99 rats, both wings done, loads the final zone) for testing.
- 11/17/26: Esc pause menu, rat tagging, build ghost, aim point, no sprint with 6 m pits, tube signs, camera fixes (shoulder pulled in near walls, pipe lids). Smoke test 0 failures over repeated runs.
- 11/17/26: rat Brace, Form and HopOut clips added and used by Bridge and Stack. Smoke test 0 failures.
- 11/17/26: main menu and settings added (week 4 schedule item). Next: sounds, win screen, rat sticker, then zone polish.
- 11/17/26: step 3 done. Rat King model and 7 clips in the game, aim camera tuned. Next: polish (sounds, menus, rat sticker) and zone content.
- 11/17/26: plan steps 1 and 2 done and pushed. All five areas load, the scripted playthrough passes 34 of 34. Next: Rat King model and animations (step 3).
- 11/17/26: audit finished, branch created, plan written. Code work starting.
