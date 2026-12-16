# When Apes Attack

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)

In July 2000, a team at DigiPen Summer Computer Camp made a game in a week. A grinning guy in a wheelchair, five very fast monkeys and a strip of orange ground made it into the build. A banana factory, a city, an orbital hangar and a plan for four weapons survived in the folder.

**Original Mode** keeps the game they finished. **Campaign and Arcade** explore the game those drawings suggest.

[Roadmap and GitHub issues](docs/ROADMAP.md) · [Game direction](docs/GAME_DESIGN_2026.md) · [Three pitches and playtests](docs/DESIGN_RESEARCH.md) · [Camp archive](docs/ARCHIVE_2000_ANALYSIS.md)

![Current title menu with the July 2000 poster and separate campaign, arcade and museum choices](docs/screenshots/01-title-menu.png)

## Play

The **Wave 1 development build** adds Special Delivery, two-player Horde and a controller seat choice. [v0.4.0](https://github.com/blisspixel/when-apes-attack/releases/tag/v0.4.0) predates these changes. For candidate downloads, verification, signing limits and native test requirements see [desktop builds](docs/RELEASE_REHEARSAL.md). No store release is required to play locally.

| System | From an extracted candidate | From source with Godot 4.7.2 |
| --- | --- | --- |
| Windows x86_64 | Open `play-windows.bat` with the EXE and PCK together | Double-click `play.bat` or `open-editor.bat` |
| macOS, Apple silicon or Intel | Open `When Apes Attack.app` or use `play-macos.command` | Open `game/project.godot` in Godot and press F5 |
| Linux x86_64 | Run `./play-linux.sh` in the extracted directory | Run `godot --path game` from the repository root |

For a new source checkout, run `godot --headless --path game --import` first or let the editor import resources. Godot is unnecessary for an exported build.

## Choose a game

| Mode | Players | What to try |
| --- | --- | --- |
| **2000 OG Museum Mode** | 1 | Survive the original jungle. Ten kills gets you to level two. The monkeys get faster. |
| **Campaign** | 1 or 2 local | Roll from the crash site through six acts of Simia-9. Parry thrown bananas, find five logs, buy chair upgrades and face King Bananalator in low gravity. |
| **Arcade / Special Delivery** | 1 or 2 local | Get three boxes to the lit docks. Shoot a crowned banana back to power the express belt. Missed it? Drop down, wheelie or hover over the spill, then jump back up. |
| **Arcade / Endless Horde** | 1 or 2 local | Hold the Banana Plant floor for as long as you can. No exit objective. |

Special Delivery keeps a best score until you leave the mode. It uses a fixed loadout and leaves the campaign alone. In Campaign, Continue currently resumes solo. Stage Select starts a new run and can replace your checkpoint. Online play and the new courier story are [planned experiments](docs/ROADMAP.md).

| Arcade selection | Special Delivery |
| --- | --- |
| ![Arcade menu and the new illustration](docs/screenshots/07-arcade.png) | ![Powered belt carrying Frodo and his parcel across the factory](docs/screenshots/08-special-delivery.png) |
| **July 2000 recreation** | **Modern campaign** |
| ![Frodo and two apes on the original jungle screen](docs/screenshots/05-og-2000-mode.png) | ![Six-act campaign in the jungle](docs/screenshots/02-act1-jungle.png) |
| **Bananalator 336** | **Space Banana Citadel** |
| ![Factory power cores](docs/screenshots/03-act4-banana-plant.png) | ![King Bananalator in the orbital arena](docs/screenshots/04-act5-boss.png) |

### Original Mode controls

The Museum runs a Godot recreation at 640 × 480 with 20 simulation ticks per second. The July 28 build, project, sources, drawings and recordings remain in [archive-2000](archive-2000/). The old executable stays out of the desktop packages.

Select Start using the mouse, Left/Right and Enter, or D-pad and A. Use **A / D** to move, **Space** to jump, **arrow keys** to shoot, **P** to pause and **Esc** to leave. With a controller, move with the left stick or D-pad, jump with A, fire with the right stick, pause with Start and exit with Back. The first jump is higher on purpose. See [preserved quirks and compatibility changes](docs/ARCHIVE_2000_ANALYSIS.md).

### Campaign and Arcade controls

With one controller, choose its player when starting a two-player game. Two connected controllers have separate assignments. You can also share a keyboard.

| Action | P1 keyboard and mouse | Gamepad | P2 keyboard |
| --- | --- | --- | --- |
| Move | A / D | Left stick or D-pad | J / L |
| Jump and hold to hover | Space or W | A | I |
| Wheelie | Shift | LB or LT | O |
| Brake or drop | S | B | K |
| Aim and fire | Mouse and left click or arrows | Right stick or RT | U facing forward |
| Cycle team gear in Campaign or Horde | 1 to 4, Q / E or mouse wheel | RB / Y or X | Shared |
| Pause | P or Esc | Start on either assigned pad | P or Esc |

Press F11 or Alt+Enter for fullscreen. Settings include aim assist, vibration, screen shake, hitstop, CRT and audio. Try typing `andrew` on the main title. Original Mode and Special Delivery ignore it.

## Verify from source

These commands use separate test saves. The checkpoint and reopen tests share just their own file. Use absolute paths for receipts if you want them outside the Godot project.

```sh
godot --headless --audio-driver Dummy --path game --import
godot --headless --audio-driver Dummy --path game -- --smoke-test
godot --headless --audio-driver Dummy --path game --script ../scripts/verify_original.gd --fixed-fps 60 -- --seed=20000728 --save-path=original-test.cfg
godot --headless --audio-driver Dummy --path game -- --verify-coop --receipt-out=receipts/coop.json
godot --headless --audio-driver Dummy --path game -- --verify-delivery --receipt-out=receipts/delivery.json --save-path=receipts/delivery.cfg
godot --headless --audio-driver Dummy --path game -- --verify-chapter --seed=20000728 --receipt-dir=receipts/chapter --save-path=receipts/test_save.cfg
godot --headless --audio-driver Dummy --path game -- --verify-reopen --save-path=receipts/test_save.cfg --reopen-out=receipts/reopen.json
```

The smoke test loads all six acts. The chapter test plays through Act 1 and the shop, then checks Original Mode isolation. The original and delivery suites cover their own loops. Input is synthetic. Hardware comfort and whether people want another turn require human playtests.

More detail is in the [world reference](docs/LORE_AND_WORLD.md), [new artwork](docs/ART_DIRECTION.md), [optional sound pack](docs/AUDIO_AND_ELEVENLABS.md) and [release rehearsal](docs/RELEASE_REHEARSAL.md).

## Original July 2000 DigiPen crew

Andrew Piper (lead programmer), Brennen Jones (programmer), Nick Seal (menu art and `weapons.cpp`), Raj Foro (Frodo and backgrounds), Russ Malloy (monkeys) and Alistar L. B. Patrick (game tester).
