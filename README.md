# Rat King

A 3D puzzle platformer about a mutated lab rat with a crown and a bad attitude. You're the **Rat King**, and your army of rats is the only way through the scientist's lab: recruit them, then command them to become bridges, stacks, a car, a giant fist and, at 100 rats, the **Ratazord**. Break into the final chamber and steal back the cheese.

Made with Godot 4.7 by **The Muckslinger Gang**: Raven Jaime, Carlos Mendoza and Maximus Fernandez.

## How to play

**Goal:** clear the lab wings, build your army to 100 rats, get past the scientist and bring the cheese home to the hideout.

| Area | What's there |
|---|---|
| Tutorial | Recruit your first rats and learn levers, pressure plates, keys, cages, Stack and Bridge |
| Hideout | The hub: four tubes lead to the tutorial, the left wing, the right wing and the sealed final zone |
| Left Zone | Two pressure plates, an electrified pit, a cage and a lever on a ledge |
| Right Zone | A timed button with a spike slalom, a key on a ledge, a cage and a door |
| Final Zone | Cracked walls, a live-floor hall, the scientist and the cheese |

- Walk up to rats or free them from cages to **recruit** them. The HUD shows how many rats you have.
- Hold **Q** to open the **command wheel** and give your rats orders. Bigger commands need more rats:

| Command | Rats needed | What it does |
|---|---|---|
| Follow | – | Rats follow you in single file |
| Stay | – | Rats stay where they are |
| Go To | – | Rats move to where you're aiming |
| Stack | 4 | Rats pile up so you can climb higher |
| Bridge | 6 | Rats form a bridge over a pit |
| Vehicle | 20 | Ride the Rat Car: faster, and floor hazards can't hurt you (it can't jump) |
| Fist | 30 | A Giant Fist that smashes cracked walls |
| Ratazord | 100 | A giant rat mech |

- Aim at one rat to command only that rat, or **left click** rats to tag a group. Otherwise every rat obeys.
- A ghost preview shows where a Bridge or Stack will go: green means OK, red means not enough rats or no room.
- Hazards (spikes, electric floors) send you back to the last safe spot.
- The Rat King and the scientist talk you through the game, fully voiced. Press **E** or **Enter** to skip a line.
- **Esc** pauses the game and shows Resume, Settings, Main Menu and Quit Game over the frozen level.
- Bringing the cheese back to the hideout table shows the win screen, where you can **keep playin** or return to the **main menu**.

### Controls

| Key | Action |
|---|---|
| W / A / S / D | Move |
| Mouse | Look around |
| Space | Jump |
| Hold right mouse | Aim (zooms in) |
| Scroll wheel | Zoom the camera |
| V | First person view |
| E | Interact (levers, buttons, keys, cages, tubes, cheese) / skip dialogue |
| Hold Q | Command wheel: move onto a slice and let go to pick it. Let go in the middle or right click to cancel |
| Left mouse | Tag a rat |
| Esc | Pause menu |
| F11 | Fullscreen |

**Settings** (on the title screen and in the pause menu) has SFX, Voice and Music volume, a fullscreen toggle and the controls list.

## Project layout

| Folder | Contents |
|---|---|
| `Scenes/` | Player, rats, interactables, menus and HUD |
| `Scenes/levels/` | Tutorial, hideout, left zone, right zone and final zone |
| `Scenes/props/` | Cheese case, cheese table, tube walls and signs |
| `Scripts/` | GDScript for everything in `Scenes/` |
| `assets/models/` | 3D models (characters, lab and hideout kits, props) |
| `assets/sfx/` | Music, sound effects and voice-overs |
| `assets/ui/` | Dialogue portraits, HUD icons and signs |
| `assets/materials/`, `assets/textures/` | Brick wall, pipe and wood materials |
| `blender/` | Blender source files for the models |
| `tools/` | Model import script (`post_import.gd`) |
| `docs/` | Progress log, bug list and voice script |

## Credits and attribution

**Team:** Raven Jaime, Carlos Mendoza, Maximus Fernandez.

**Third-party assets**

- **In-game music** (`assets/sfx/BGM/BackgroundMusic1.mp3`): "Quirky Jazz". Source: https://opengameart.org/content/quirky-jazz
- **Main menu music** (`assets/sfx/BGM/MainMenuMusic.mp3`): "Catchy Swing". Source: https://opengameart.org/content/catchy-swing
- **Sound effects from Pixabay** (`assets/sfx/InteractableSFX/`), used under the Pixabay Content License:
  - **Cage open** (`CageOpenSFX.mp3`): "Opening Metal Door". Source: https://pixabay.com/sound-effects/opening-metal-door-199581/
  - **Command wheel selection** (`CommandSelectionSFX.mp3`): "Soft Subtle UI Pop SFX". Source: https://pixabay.com/sound-effects/film-special-effects-soft-subtle-ui-pop-sfx-348820/
  - **Gate / door open and close** (`GateOpenCloseSFX.mp3`): "Steam Burst".
  - **Pipe enter** (`PipeSFX.wav`): a suction whoosh sound.
  - **Lever flip** (`LeverFlickedSFX.mp3`): "Flashlight Click 2". Source: https://pixabay.com/sound-effects/technology-flashlight-click-2-487811/
  - **Key pickup** (`KeyCollectionSFX.mp3`): "Clear Notification". Source: https://pixabay.com/sound-effects/film-special-effects-clear-notification-355970/
  - **Button press** (`ButtonPressSFX.mp3`): "Button Press Beep". Source: https://pixabay.com/sound-effects/film-special-effects-button-press-beep-269718/
- **Brick wall texture** (`assets/textures/red_brick_03_diff_1k.jpg`): "Red Brick 03" from Poly Haven, released under CC0 (public domain). Source: https://polyhaven.com/a/red_brick_03
- **Rat and key HUD icons** (`assets/ui/icons/`): "Rat" and "Old key" from Microsoft Fluent Emoji, used under the MIT License. License: `assets/ui/icons/LICENSE-fluentui-emoji.txt`. Source: https://github.com/microsoft/fluentui-emoji
- **Biohazard symbol** (`assets/ui/signs/`): "Biohazard symbol" by Silsor, Wikimedia Commons, public domain. Source: https://commons.wikimedia.org/wiki/File:Biohazard_symbol.svg

## Use of generative AI

The assignment requires crediting any generative AI assistance.

An AI coding assistant (Claude, by Anthropic, used through Claude Code) helped with parts of this project under the team's direction and review:

- **Code:**  Used a level-building script used to lay out the first versions of the levels which the team then edited by hand. Also helped in editing the codebase in manager scripts, command wheel, dialogue scripts, fixes with interactable objects like the glass case, and minor bug fixes during testing
- **Art:** Blender scripts that help iterate Rat King and Scientist models. The portrait render script. 
- **Writing:** Used in creating this README
