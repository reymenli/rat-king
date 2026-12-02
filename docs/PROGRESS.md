# PoC demo progress log (`main`)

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

## What exists now (all on `main`)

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

- 12/02/26: wall pieces (and corner post, pillar) no longer flicker where rows stack. The dark base strip of an upper wall shared faces with the top strip of the wall below, so it now sticks out 1 mm. Rat King: the MLG glasses are their own mesh (`Glasses`), a flat-ish pixel plate with stepped lenses and arms back to the head, and the ears sit against the head again. The crown is smaller and clear of the ears, one point faces the front with jewels mirrored left and right, and the lapels, pocket flaps and pocket square now follow the jacket instead of sinking into it. Scientist: eyebrows and mouth now sit on the skull (the brows floated in front of it and the mouth was half sunk into the chin).
- 12/01/26: merged `feat/right-wing`. Right wing: the start room opens into the spike hall, spikes moved plus one more, level reorganised into Navigation/Walls/Floors, navmesh re-baked. Our right-wing changes were re-applied on top: lab tube wall, green tubes, signs removed, dialogue rooms. A white lintel covers the seam under the wall row left above the opening. Both open-door fixes were combined in `gate.gd`: doors snap to their pose on load, including doors with nothing wired.
- 12/01/26 (not committed): final zone cracked-wall openings get a white lintel (`Lintel1`, `Lintel2` under Geometry) covering the seam between the upper wall row and the hall ceiling, which flickered once the wall was smashed. Lab wall pieces are 3.005 m tall and overlap the row above by 5 mm, so any other opening cut into a wall can show the same seam.
- 12/01/26 (not committed): all lab signage removed (arrows, rat-only paw, electric and spike signs). A yellow TOXIC CHEESE / MUTAGENIC. DO NOT EAT. board with a biohazard symbol hangs behind the cheese in the final zone (`Scenes/props/toxic_sign.tscn`, symbol public domain, `assets/ui/signs/`). It hints at why the Rat King is mutated. Glass case lifted 1 cm off the pedestal to stop the flicker.
- 12/01/26 (not committed): dialogue lines appear whole (no typing effect). One E (or Enter) goes straight to the next line, and on the last line closes the box. Lines still move on by themselves after a reading-time guess, to be replaced by the voice clip length. The [E] prompt now clears via the hovered node's tree_exiting signal (the earlier per-frame check never told the HUD).
- 12/01/26 (not committed): the [E] prompt no longer sticks after going through a tube (player.gd drops a hovered interactable that was freed with the old level). Lab levels (tutorial, both wings, final zone) use `Scenes/props/lab_tube_wall.tscn` (white panel, black baseboard, teal stripe, trim, round hole) instead of the 3D brick tube wall. Their tubes are plain grey (`pipe.tres`) and the plank signs are gone, keeping the text labels.
- 12/01/26 (not committed): dialogue triggers have a `room` name. A trigger only cuts off lines from a different room; ones in the same room queue (tutorial cage room, both wings' start rooms, final zone hall). Fixes the scientist's cage line being cut off two steps past the door.
- 12/01/26 (not committed): E is the one interaction key. Tubes and both cheeses need E (`Scripts/use_spot.gd` gives an Area3D an [E] prompt; `pipe.gd`, `cheese_pickup.gd`, `trophy_cheese.gd` use it). While a dialogue line shows, E (or Enter) skips it first (`HUD._input`). Dialogue box uses Comic Sans (SystemFont, falls back to Comic Neue / default when it's not installed). Rat and key counters use icons (Microsoft Fluent Emoji, MIT, `assets/ui/icons/`). Hideout: tube walls are flat brick with a round hole (`Scenes/props/brick_tube_wall.tscn`, CSG), tubes plain grey (`assets/materials/pipe.tres`), plank signs and the flaming barrel removed, barrels/crates/TV crate recoloured to the table wood (`assets/materials/wood_recolor.tres`). Cage is a simple built scene (`Scenes/cage.tscn`) with its own Unlock/Open animations. Smoke test presses E through `use()`; headless can't capture the mouse, so it calls the hovered thing directly after giving the HUD first go.
- 12/01/26 (not committed): fixed doors starting open. `Scenes/sliding_door.tscn` saves both leaves at the open spot (x ±0.88) and `gate.gd` never posed them on load. Every door now jumps to the end of Close (or Open, if its wiring is already satisfied) in `_ready`. Smoke test checks the leaf positions in the tutorial and both zones.
- 12/01/26 (not committed): control hints written in [brackets] in a dialogue line are pulled onto their own row under the spoken text, smaller, italic and mint green (`HUD._format_line`, the Line label has BBCode on). Level text keeps writing hints in brackets as before.
- 12/01/26 (not committed): Ratazord works anywhere once you have 100 rats. With no scientist around, the mech forms and charges up to 8 m toward the crosshair (or straight ahead), then shrinks away, with a Rat King line.
- 12/01/26 (not committed): dialogue box has no scroll bar any more. The line text fits its content and the box grows upward for long lines. Planned: every dialogue line will get a voice line. When the audio arrives, `HUD._next_line` should play it and time the line to the clip length instead of the reading-time guess. Interrupting or skipping with Enter should stop the clip.
- 12/01/26 (not committed): dialogue follows the player. Walking into a dialogue trigger cuts off whatever is still playing (`HUD.say(..., interrupt = true)`); scripted scenes still queue their lines. Enter finishes typing a line, a second Enter skips to the next; the box shows a small "[Enter] skip" hint.
- 12/01/26 (not committed): the final zone cheese sits in a glass case on a metal pedestal (`Scenes/props/cheese_case.tscn`, `Scripts/glass_case.gd`) instead of the cable spool table. The case is "breakable": the Giant Fist shatters it (glass shards), and `cheese_pickup.gd` won't give the cheese until it's broken. Order is now Ratazord, then Fist the glass, then take the cheese.
- 12/01/26 (not committed): the 100th rat no longer joins by itself. It runs out beside the scientist and waits; the player uses Follow (within 5 m, or aiming at it) and only then "that makes a hundred" plays and `last_rat_joined` is set.
- 12/01/26 (not committed, waiting for review): hideout walls are flat boxes with a CC0 photo brick texture (Poly Haven `red_brick_03`, `assets/materials/brick_wall.tres`, world triplanar so bricks line up across walls, lit like everything else). Hideout decoration cut to crates, L sofa, TVs on a crate, barrels, fire barrel, lanterns and the rats. Cheese table is a plain wooden table with a plate (`Scenes/props/cheese_table.tscn`). Tube signs turn green with CLEARED once that area is done (`Scripts/zone_sign.gd`). Rat King: real jacket over a shirt (open V, lapels, gold buttons, pocket square, flaps, cuffs), MLG pixel shades, fingers, shoe soles, jewelled crown, a gold tooth. Scientist: open lab coat, lapels, pockets with pens, badge, belt, clipboard, fingers. Model generator scripts are kept locally only (excluded in `.git/info/exclude`), not in the repo.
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
