# When Apes Attack

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)

In July 2000, a team at DigiPen Summer Computer Camp made a game in a week. A grinning guy in a wheelchair, five very fast monkeys and a strip of orange ground made it into the build. A banana factory, a city, an orbital hangar and a plan for four weapons survived in the folder.

**Original Mode** keeps the game they finished. **Campaign and Arcade** explore the game those drawings suggest.

[Roadmap and GitHub issues](docs/ROADMAP.md) · [Game direction](docs/GAME_DESIGN_2026.md) · [Research and playtests](docs/DESIGN_RESEARCH.md) · [Camp archive](docs/ARCHIVE_2000_ANALYSIS.md) · [Studio review and next levels](docs/STUDIO_REVIEW.md)

![Current title menu with the July 2000 poster and separate campaign, arcade and museum choices](docs/screenshots/01-title-menu.png)

## Play

**[Download the latest release](https://github.com/blisspixel/when-apes-attack/releases/latest)**. Version 0.5.0 adds the relay, court, downhill time trial, a new opening comic and the Silverback reversal. Choose the archive for your system. The Windows build is unsigned and the Mac build uses an ad hoc signature without notarization. See [verification and launch guidance](docs/RELEASE_REHEARSAL.md) before opening a download.

| System | From an extracted candidate | From source with Godot 4.7.2 |
| --- | --- | --- |
| Windows x86_64 | Open `play-windows.bat` with the EXE and PCK together | Double-click `play.bat` or `open-editor.bat` |
| macOS, Apple silicon or Intel | Open `When Apes Attack.app` or use `play-macos.command` | Open `game/project.godot` in Godot and press F5 |
| Linux x86_64 | Run `./play-linux.sh` in the extracted directory | Run `godot --path game` from the repository root |

For a new source checkout, run `godot --headless --path game --import` first or let the editor import resources. Godot is unnecessary for an exported build.

## Choose a game

| Mode | Players | What to try |
| --- | --- | --- |
| **Play Original** | 1 | Survive the original jungle. Ten kills gets you to level two. The monkeys get faster. |
| **Campaign** | 1 or 2 local | Roll from the crash site through six acts of Simia-9. Parry thrown bananas, find five logs, buy chair upgrades and face King Bananalator in low gravity. |
| **Arcade / Special Delivery** | 1 or 2 local | Get three boxes to the lit docks. Shoot a crowned banana back to power the express belt. Missed it? Drop down, wheelie or hover over the spill, then jump back up. |
| **Arcade / The Last Tree Cup** | 1 or 2 local rivals | Lob on contact, wheelie to drive deep or hover to drop short. Aim for three marked stripes solo. In versus, each point plants a springy sapling on the other side. First to three wins. |
| **Arcade / Re-Entry** | 1 | Steer down 1,800 metres of orbital highway in under 42 seconds. Chain rings, ride the blue strips, brake or hop over cargo. |
| **Arcade / Endless Horde** | 1 or 2 local | Hold the Banana Plant floor for as long as you can. No exit objective. |

A fresh profile highlights Campaign. Continue gets focus when there is an Act 2 or later checkpoint. Highlight **Play Original** to see the July 2000 poster, then select it to open the camp game. Both games are on the main menu.

In Campaign, send a banana back at the Palm-Cannon Silverback. When the red ring pops out, either rider has 1.5 seconds to wheelie in and steal it. Ordinary damage still works. The new comics advance with Space, A or click. Esc or B skips them.

Special Delivery, the Cup and Re-Entry leave campaign progress alone. Relay scores and downhill times last until you exit that mode. Continue resumes solo. **Stage Select can replace the campaign checkpoint.** Online play and a full rebuild of the six acts are [future work](docs/ROADMAP.md).

| Arcade selection | Special Delivery |
| --- | --- |
| ![Arcade menu and the new illustration](docs/screenshots/07-arcade.png) | ![Powered belt carrying Frodo and his parcel across the factory](docs/screenshots/08-special-delivery.png) |
| **Downhill from orbit** | **The Last Tree Cup** |
| ![Re-Entry descending toward the planet from behind the chair](docs/screenshots/11-reentry.png) | ![Two rivals and the lunar garden](docs/screenshots/09-last-tree-cup.png) |
| **The new opening comic** | **The July 2000 menu poster** |
| ![A delivery error](docs/screenshots/10-crash-site.png) | ![Choosing Play Original restores the camp poster](docs/screenshots/12-play-original.png) |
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

Press F11 or Alt+Enter for fullscreen. Settings include aim assist, vibration, screen shake, hitstop, CRT and audio. Try typing `andrew` on the main title. Original Mode, Special Delivery, the Cup and Re-Entry ignore it. In the Cup use Right Arrow or RT to serve. In Re-Entry press Space or A to start.

## Verify from source

Run the [automated playthroughs](docs/PLAYTESTING.md) with Python 3.11 or newer and Godot 4.7.2. Use the console executable on Windows.

```sh
python scripts/playthrough.py --godot godot
python -m unittest scripts.test_playthrough
```

The first command imports a disposable copy, boots all six acts and exercises the original game, the Silverback, a real first chapter and checkpoint reopen, co-op and the three new arcade games. It writes a JSON summary, logs and receipts under `builds/playthrough-*`. The controls are simulated. The later campaign acts have smoke coverage. The [playtest plan](docs/DESIGN_RESEARCH.md#playtest-field-notes) covers human feedback.

More detail is in the [world reference](docs/LORE_AND_WORLD.md), [new artwork](docs/ART_DIRECTION.md), [optional sound pack](docs/AUDIO_AND_ELEVENLABS.md) and [release rehearsal](docs/RELEASE_REHEARSAL.md).

## Original July 2000 DigiPen crew

Andrew Piper (lead programmer), Brennen Jones (programmer), Nick Seal (menu art and `weapons.cpp`), Raj Foro (Frodo and backgrounds), Russ Malloy (monkeys) and Alistar L. B. Patrick (game tester).
