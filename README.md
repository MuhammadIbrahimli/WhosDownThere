# Who's Down There?

*Who's Down There?* is a first-person co-op horror game for 1–4 players. Schoolchildren descend through an emergency hatch into a fictional, abandoned Soviet-style shelter beneath a block of garages. They search for old belongings, restore the power, open the fourth compartment, and try to drain the flooded lower level. Sometimes a dog flashes past a corner, or they meet someone who knows the way.

> **Four went down. Five are coming back.**

The game includes Russian and English text.

![Courtyard and main menu](docs/screenshots/01-menu.jpg)

## Gameplay

- **The expedition.** Descend through the shaft, use a flashlight, and explore doors that do not always open. Loot is heavy: two players can carry it by the handles, or one can drag it along.
- **The shelter.** The shelter is fictional but designed according to real-world standards: compartments, a wall map, a flooded lower level, a pump room, a drive belt, and a generator.
- **People.** A homeless person lives inside and can be asked questions. Pasha, Lyokha, Dima, and Sanya each have their own voices in Russian and English. A sleeping person remains a person: players cannot attack or rob them.
- **Rare events.** In "The Extra One," a double silently follows one of the children. Strange signs do not always mean anything. There is a 100-second cooldown between events.
- **Microphone.** Players can use their voice to talk to their friends and wake sleeping characters. Audio is neither recorded nor stored: only a single number representing loudness is transmitted over the network.
- **Settings.** A minimal interface with Russian and English text.

## Screenshots

These screenshots were captured using an automated walkthrough (`tests/walkthrough.gd`) in a development build running Godot 4.8 on integrated Intel Arc graphics. They do not represent the final visuals.

| | |
|---|---|
| ![Shaft](docs/screenshots/02-shaft.jpg) | ![Shelter map](docs/screenshots/03-plan.jpg) |
| *Descending through the shaft.* | *The shelter map on the wall marks the lower level as flooded.* |
| ![Lights](docs/screenshots/04-light.jpg) | ![Person on the floor](docs/screenshots/05-man-on-floor.jpg) |
| *The children restored the power: “Oh, the lights are on!”* | *A person on the floor. A line from his voice-over: “Hey! Watch where you're stepping!”* |
| ![Chest](docs/screenshots/07-chest.jpg) | ![Blue door](docs/screenshots/08-blue-door.jpg) |
| *A chest filled with finds.* | *A blue door with a handwheel.* |
| ![Expedition summary](docs/screenshots/06-summary.jpg) | |
| *Summary: “What we brought back.”* | |

## Controls

| Key | Action |
|---|---|
| W A S D | Move |
| Shift | Sprint |
| Ctrl | Crouch |
| Mouse | Look around |
| E | Pick up, open, or interact |
| G | Drop an item |
| F | Flashlight |
| Tab | Backpack |
| M | Shelter map |
| Q | Ask a question |
| R | Roll call |
| V | Talk to friends (microphone) |
| 1–4 | Select a dialogue response |
| Esc | Pause and settings |

## Getting started

Requires **Godot 4.8 stable** (standard version, not .NET) and Windows 10/11.

1. Open the project folder in Godot 4.8 using the `project.godot` file.
2. Press F5. The main scene is `scenes/main/main.tscn`.

To export the game as an `.exe`, install the Godot 4.8 export templates. The `Windows x64` export preset is in `export_presets.cfg`. Builds are written to `build/` and are not committed to the repository.

### Multiplayer

The game uses a host-authoritative network model: the host makes gameplay decisions for all players, and solo play is a host with one player. Connections use ENet on **UDP port 7000**. Players are intended to connect over a local network or directly to the host's IP address. Multiplayer has only been tested using two game windows on one PC; play across separate PCs has not yet been verified. Steam is not required: future Steam integration will be limited to the transport layer.

## Testing

The automated test suites can be run in parallel by group:

```powershell
godot --headless --path . --script res://tests/run_tests.gd -- 1
godot --headless --path . --script res://tests/run_tests.gd -- 2
godot --headless --path . --script res://tests/run_tests.gd -- 3
```

Run network tests one at a time while port 7000 is available. Checks that are not automated—graphics, sound, microphone, multiplayer on two PCs, and playtesting with real people—are documented in `qa/TEST_PLAN.md`.

## Development status

The project is currently at stage **P1**, with **P1-11** as the latest build ("The Extra One," character voices, and heavy loot). See [planning/STATUS.md](planning/STATUS.md) for details.

- Automatically verified: automated tests, a complete keyboard-controlled expedition in the project and exported build, and networking between two game instances.
- Not yet verified: how the game sounds and feels to real players, whether it is frightening in practice, multiplayer across two separate PCs, and four-player sessions.

## Project structure

| Path | Contents |
|---|---|
| `scenes/`, `scripts/` | Godot scenes and GDScript code |
| `assets/` | Models, textures, sound effects, and voices. License information is in [assets/ASSET_REGISTER.csv](assets/ASSET_REGISTER.csv) |
| `localization/` | Russian and English text (`.po` files), generated from `tools/texts.py` |
| `tools/` | Audio (`tools/sounds`), voice (`tools/voice`), and text scripts |
| `tests/` | Automated tests and screenshot scripts |
| `docs/` | Concept, design, technical documentation, and content guidelines |
| `planning/` | Status, tasks, backlog, and decisions (`DECISIONS.md`) |
| `qa/` | Test plan |
| `references/` | Real-world facts and sources. Reference images are stored locally and are not included in the game |

Key documentation:

| File | Contents |
|---|---|
| [docs/CONCEPT.md](docs/CONCEPT.md) | Current concept and market analysis |
| [docs/BRIEF.md](docs/BRIEF.md) | Game idea and go/no-go criteria |
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Expedition loop, noise, and loot |
| [docs/ENCOUNTERS.md](docs/ENCOUNTERS.md) | Rare events, encounters, conversations, and sleep |
| [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md) | Networking, microphone, and voice |
| [docs/TECHNICAL_DESIGN.md](docs/TECHNICAL_DESIGN.md) | Godot architecture |
| [docs/LEVEL_DESIGN.md](docs/LEVEL_DESIGN.md) | Shelter rooms |
| [docs/REAL_FACTS.md](docs/REAL_FACTS.md) | How real shelters are built, with sources |
| [docs/UI_UX.md](docs/UI_UX.md), [docs/ART_AUDIO.md](docs/ART_AUDIO.md) | Interface, visual style, and sound |

## Content guidelines

- The city, shelters, people, and documents are fictional. The game does not use real addresses, site plans, or entry methods.
- No close-up gore or dismemberment.
- The dog cannot be injured or killed. There are no weapons in the game.

## Repository status

This repository is public. No license has been selected; all rights are reserved by the author. Third-party assets are used only under a confirmed license (CC0 or explicit permission), as documented in `assets/ASSET_REGISTER.csv`.
