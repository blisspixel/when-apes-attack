# When Apes Attack

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/blisspixel/when-apes-attack)](https://github.com/blisspixel/when-apes-attack/releases/latest)

In July 2000, a team at DigiPen Summer Computer Camp made a game in a week: a grinning guy in a wheelchair, five very fast monkeys and a strip of orange ground. **Original Mode** preserves the game they finished, while **Campaign and Arcade** explore the six-act trip to orbit suggested by the sketches left in the folder.

[Play](#play) · [Modes](#modes) · [Screenshots](#screenshots) · [Controls](#controls) · [Verify](#verify-from-source) · [Docs](#documentation)

![Title menu with Campaign selected beside the modern cover](docs/screenshots/01-title-menu.png)

## Play

**[Download the latest release (`v0.19.0`)](https://github.com/blisspixel/when-apes-attack/releases/latest)** — completes a deep **security & file-integrity audit** (symlink-safe save reads, atomic `.tmp` cleanup across saves/exports/ghosts), eliminates remaining **zero-vector knockback/aim & HUD tween-cleanup bugs**, cleans up lingering branches/PRs, and preserves byte-for-byte reproducible desktop & single-threaded Web builds with Sigstore provenance.

Windows builds are unsigned and macOS builds use an ad hoc signature without notarization; read the [release verification and launch guide](docs/RELEASE_REHEARSAL.md) before opening a download.

| System | From an extracted release | From source with Godot 4.8 |
| --- | --- | --- |
| Windows x86_64 | Open `play-windows.bat` with the EXE and PCK together | Double-click `play.bat` or `open-editor.bat` |
| macOS, Apple silicon or Intel | Open `When Apes Attack.app` or use `play-macos.command` | Open `game/project.godot` in Godot and press F5 |
| Linux x86_64 or ARM64 | Run `./play-linux.sh` in the extracted directory | Run `godot --path game` from the repository root |
| Web (single-threaded) | Serve `when-apes-attack-web.zip` over HTTP (no COOP/COEP headers needed) | Export the `Web` preset in Godot 4.8 or run `python scripts/rehearse_web.py` |

Linux source builds require glibc 2.34 or later. On Windows, set `GODOT_BIN` to override engine discovery. On a fresh source checkout, run `godot --headless --path game --import` or open the project in the editor once before launching.

## Modes

| Mode | Players | Summary |
| --- | --- | --- |
| **Play Original** | 1 | Authentic 640 × 480, 20 Hz July 2000 camp recreation (`archive-2000/` untouched). |
| **Campaign** | 1 or 2 local | Six-act trip across Simia-9 with upgrades, banana parry counters, mid-boss rules and co-op revives. |
| **Special Delivery** | 1 or 2 local | Deliver three parcels across the Banana Plant; bounce a banana to power the express belt or take the low road. |
| **The Last Tree Cup** | 1 or 2 local rivals | Lob, wheelie-drive or drop-shot over a striped orbital court where scored points sprout springy saplings. |
| **Canopy Rally** | 1 or 2 local rivals | Six drivers, three freight roads, split-screen multiplayer, drift sparks, slipstreams and item boxes. |
| **Time trial** | 1 | 1,800 m express run under 42 s with a persistent local ghost and live 600 m / 1,200 m split deltas. |
| **Endless Horde** | 1 or 2 local | Survive waves on the Banana Plant floor solo or together. |
| **Lookout 3D** | 1 | Offline 3D planetary globe, collectible souvenirs and Freight Watch minigame (keys, pointer or optional camera). |
| **Field trials** | 1 or 2 local | Loading Bay, Handoff line & Power steal, Tree Cup (spring vs plain court), Last Post, Truck chase + depot bookmark, Switch/Open belt and Sound check. |
| **Benchmark** | Automatic | Automated 1,800 m pass reporting average FPS, 99th-percentile frame time and missed 60 Hz frames. |
| **Stage Practice** | 1 | Jump into any act without replacing Continue. On `main`, try the [Wheelie Parry drill](docs/MODES_AND_CONTROLS.md#wheelie-parry-drill) for one throw at a time. |

See [Modes, controls and gallery](docs/MODES_AND_CONTROLS.md) for boss counter tactics, full mode guides and accessibility options.

## Screenshots

| July 2000 recreation | Modern campaign |
| --- | --- |
| ![Frodo and two apes on the original jungle screen](docs/screenshots/05-og-2000-mode.png) | ![Six-act campaign in the jungle](docs/screenshots/02-act1-jungle.png) |
| **Special Delivery** | **Split-screen Canopy Rally** |
| ![Powered belt carrying Frodo and his parcel across the factory](docs/screenshots/08-special-delivery.png) | ![Two drivers on Royal Freight Road](docs/screenshots/15-rally.png) |

Browse all 24 scenes and UI captures in the [screenshot gallery](docs/MODES_AND_CONTROLS.md#screenshot-gallery).

## Controls

| Action | P1 keyboard & mouse | Gamepad | P2 keyboard |
| --- | --- | --- | --- |
| Move | `A` / `D` | Left stick or D-pad | `J` / `L` |
| Jump & hold to hover | `Space` or `W` | `A` | `I` |
| Wheelie | `Shift` | `LB` or `LT` | `O` |
| Brake, drop or Loading Bay toss | `S` | `B` | `K` |
| Aim & fire | Mouse + Left Click or Arrows | Right stick, R3 or `RT` | `U` (forward) |
| Cycle gear / Ghost toggle (Trial) | `1`–`4`, `Q`/`E`, Scroll / `G` | `RB` / `Y` or `X` | Shared / — |
| Pause / Back | `P` or `Esc` | `Start` / `B` | `P` or `Esc` |

Remap keyboards and controllers in **Controls**, switch between Hold and Tap hover per rider, and adjust flashes, camera shake, hitstop, CRT and audio levels in **Settings**. Full bindings, Original Mode inputs and Canopy Rally controls live in [Modes, controls and gallery](docs/MODES_AND_CONTROLS.md#campaign-and-arcade-controls).

On `main`, open [Controls > Controller & deadzone tester](docs/MODES_AND_CONTROLS.md#controller-and-deadzone-tester) to check drift and try both riders' hover settings. Only **Save changes** applies the preview.

For optional feedback, open [Controls > Playtest note & feedback](docs/MODES_AND_CONTROLS.md#playtest-notes). Save locally on desktop or copy the note to review it first. The blank GitHub form includes no session details. The prefilled option shares the note with GitHub when the browser opens.

## Verify from source

Requires Python 3.11+, Node.js and Godot 4.8 (use the console binary on Windows):

```sh
python scripts/playthrough.py --godot godot
python -m unittest discover -s scripts
node --test scripts/test_lookout.cjs
godot --headless --fixed-fps 60 --path scripts/relay_lab --quit-after 2400 --script res://verify.gd
```

Automated runs import a disposable copy, test all six acts, Campaign solo/co-op, Original isolation, checkpoints, Arcade modes, Field trials, Lookout 3D, doc integrity, static asset/reachability invariants and precision kinematics. Human playtesting and physical hardware checks remain tracked separately in the [playtest guide](docs/PLAYTESTING.md) and [roadmap](docs/ROADMAP.md).

## Documentation

| Document | Focus |
| --- | --- |
| [Modes, controls & gallery](docs/MODES_AND_CONTROLS.md) | Full player guide, boss counters, Field trials, controls and screenshots |
| [Roadmap](docs/ROADMAP.md) | Release milestones, production waves and open evidence gates |
| [10x Design vision](docs/TEN_X_VISION.md) | Core loop analysis, six 10x elevation pillars and scope filters |
| [Game direction](docs/GAME_DESIGN_2026.md) | Six-act modern campaign vision and mechanic pillars |
| [Last Post](docs/LAST_POST.md) | Eight-stop prototype layout, jump math and accessibility choices |
| [Playtesting](docs/PLAYTESTING.md) | Automated verification inventory, counts and human field protocols |
| [Release rehearsal](docs/RELEASE_REHEARSAL.md) | Cross-platform export checks, checksums and signing posture |
| [Archive 2000 analysis](docs/ARCHIVE_2000_ANALYSIS.md) | Preserved DigiPen camp source, quirks and isolation rules |
| [Design research](docs/DESIGN_RESEARCH.md) | Playtest hypotheses, comparisons and field note cards |
| [Route study](docs/ROUTE_STUDY.md) | Integrators, Lookout 3D projection and road rendering notes |
| [Studio review](docs/STUDIO_REVIEW.md) | Early prototype critique and encounter sketches |
| [Lore & world](docs/LORE_AND_WORLD.md) | Characters, Simia-9 locations and Fig's bench thread |
| [Art direction](docs/ART_DIRECTION.md) | Key art palette, comic proportions and readability targets |
| [Audio & ElevenLabs](docs/AUDIO_AND_ELEVENLABS.md) | Built-in synth audio and optional offline voice/SFX generation |

## Original July 2000 DigiPen crew

Andrew Piper (lead programmer), Brennen Jones (programmer), Nick Seal (menu art and `weapons.cpp`), Raj Foro (Frodo and backgrounds), Russ Malloy (monkeys) and Alistar L. B. Patrick (game tester).
