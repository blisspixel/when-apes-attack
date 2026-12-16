# When Apes Attack (2026+ Edition) — Project Frodo

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)

A **Godot 4.7** passion-project revival of **When Apes Attack** (*Project Frodo*) — originally built in one frantic week at **DigiPen Summer Computer Camp in July 2000** — expanded into a full **6-Act 1P / 2P Local Co-Op** run-and-gun action game with Act Mid-Bosses, comic-panel cutscenes, hidden Lore Terminals, and a crash-safe Windows 98 Museum Mode preserving the exact July 28, 2000 build.

> **Canon Lore:** Your escape pod crash-landed on **Planet Simia-9** (the Alien Monkey Planet). You're in a jetpack-powered wheelchair. The locals bleed neon-green Radioactive Potassium Plasma and evaporate in ghostly blue flames. Fight across all 6 Planet Simia-9 acts — from the Crash-Site Jungle through **Inside the Banana Plant (*Bananalator 336*)** and up the **Orbital Banana Elevator** into the low-gravity **Space Banana Citadel** — to overthrow **KING BANANALATOR** and steal a starship home.

![Main Title Menu](docs/screenshots/01-title-menu.png)

---

## Screenshots

| Act 1: Crash Site — Monkey Jungle | Act 4: Inside the Banana Plant (*Bananalator 336*) |
| :---: | :---: |
| ![Act 1 Jungle](docs/screenshots/02-act1-jungle.png) | ![Act 4 Banana Plant](docs/screenshots/03-act4-banana-plant.png) |

| Act 6 (Final Act): Space Citadel vs. KING BANANALATOR | Local 2P Couch Co-Op vs. Cyber-Ape Hover-Tank |
| :---: | :---: |
| ![Act 6 Boss](docs/screenshots/04-act5-boss.png) | ![2P Co-Op Mid-Boss](docs/screenshots/06-coop-midboss.png) |

| 100% Faithful July 2000 OG Mode (`Frodo.exe`) |
| :---: |
| ![OG 2000 Mode](docs/screenshots/05-og-2000-mode.png) |

---

## Highlights (2000 Archive → 2026+ Edition)

- **Wheelchair-Fu Movement + Act 1 Teaching Encounter:** Momentum roll, **Wheelie Dash (`Shift` / `LB` / `LT`)** with i-frames and ape-ramming, **Jetpack Hover (`Hold Space` / `A`)** with mid-air kill-refuel, Shotgun downward rocket-jumps, Minigun reverse-kite recoil, and **Banana Parrying** (shoot enemy thrown bananas mid-air to blast them back!). Act 1's opening clearing features a recoverable, non-lethal *Crash-Site Plasma Vent & Banana-Shock Barrier* encounter with physics-derived preview cues that teaches Hover and Wheelie Dash along the main path.
- **Nick Seal's 4 Cut Weapons (`archive-2000/weapons.cpp`):** `[1]` Pistol '101', `[2]` Ape-Shredder Shotgun, `[3]` 300-Round Bananagun Minigun, `[4]` 999-Volt Piercing Rail Lasergun.
- **6-Act Campaign + Act Mid-Bosses:** Act 1 Crash-Site Jungle (*Palm-Cannon Silverback*) → Act 2 Deep Alien Forest (*Vine-Stalker Mecha-Chimp*) → Act 3 Neo-Simian Future City (*Cyber-Ape Hover-Tank*) → Act 4 Outside (*"DOG POOP MAKES ME CRY"* sign) & Inside the Banana Plant (conveyor belts + 3 Power Cores + *Bananalator 336 Overdrive*) → Act 5 Bonus Biome: **Orbital Banana Elevator** (*Orbital Elevator Warden*) → Act 6 (Final Act) Low-Gravity **Space Banana Citadel** vs. 3-phase **KING BANANALATOR**.
- **Local 2-Player Couch Co-Op (Per-Seat Controller Ownership):** Drop straight into 2P Co-Op from the title menu! Player 2 joins as neon-cyan **TURBO-CHAIR P2** on their own assigned gamepad or shared keyboard (`I/J/K/L + U/O`), backed by explicit per-seat device ownership (arbitrary non-0/1 pad IDs with strict wrong-seat isolation across gameplay, cutscenes, and overlays), **either-seat `Start` pause** with actor attribution, a graceful **controller disconnect & reassign prompt** (press any button on a replacement pad or continue on keyboard), dynamic midpoint/zoom camera, scaled enemy waves, and **Proximity Team Revives**.
- **MS-Paint-Punk Comic Cutscenes & Hidden Lore Terminals:** Skippable comic-strip story beats (*Crash Landing*, *Banana Plant Perimeter*, *Starship Escape*) plus 5 hidden **Simia-9 Lore Terminals** perched on high platforms across Acts 1–5.
- **Bananalator Scrap Shop:** Spend Golden Bananas between acts on 8 wheelchair/weapon upgrades (*Twin Jet-Boosters, Explosive Green Brains, Ricochet Rounds, Turbo Wheelchair Tires, Vampiric Spokes, Overclocked Arsenal, Titanium Chassis, Orbital Wheel-Slam*).
- **Full Modern Controller & QoL Support:** Twin-stick 360° aiming, per-seat haptic rumble, optional ±12° aim assist, deterministic focus-navigable menus, screen shake slider, hitstop toggle, CRT scanline shader toggle, and `F11` fullscreen.
- **Separated 2026+ Modern Remake vs. July 2000 Historical Original Archive:** The title menu cleanly separates the **2026+ Modern Remake** from the isolated **July 2000 Historical Original Archive** (`2000 OG Museum Mode`) — an exact 640×480 / 20 FPS Windows 98 recreation of July 28, 2000 `Frodo.exe` down to its quirks and strictly original July 2000 mic-recorded WAVs (fixing the `Bullets[3]` overflow crash, adding gamepad & skippable-screen support, and never altering 2026+ campaign progress or checkpoints).
- **Dual Audio Packs + Optional ElevenLabs SFX:** Plays the original 4 July 2000 WAVs (finally giving the unused `healthup.wav` a home!) layered with a 4-track procedural Chiptune-Punk OST — plus a ready-to-run ElevenLabs SFX generator for 13 bespoke 2026+ audio cues.
- **Secret Easter Egg:** Try typing `andrew` anywhere in-game.

---

## Controls

| Action | P1 Keyboard + Mouse | P1 / P2 Gamepad (Per-Seat) | P2 Shared Keyboard |
| :--- | :--- | :--- | :--- |
| **Move** | `A` / `D` | Left Stick or D-Pad | `J` / `L` |
| **Jump / Hold Jetpack** | `Space` or `W` | `A` (Cross) | `I` |
| **Wheelie Dash / Ram** | `Shift` | `LB` (L1) or `LT` (L2) | `O` |
| **Brake / Air-Slam** | `S` | `B` (Circle) | `K` |
| **Aim & Shoot** | Mouse Cursor + Left Click *or* Arrow Keys | Right Stick (360°) + `RT` (R2) | `U` |
| **Switch Weapons** | `1`–`4`, `Q` / `E`, or Mouse Wheel | `RB` (R1) / `Y` (Next), `X` (Prev) · Team Arsenal | Shared Team Arsenal |
| **Pause / Fullscreen** | `P` / `Esc` · `F11` / `Alt+Enter` | `Start` (Either Seat) | `P` / `Esc` |

---

## Quick Start

Requires **Godot 4.7+** (`godot` in PATH):

```powershell
# Launch immediately
godot --path game
# (Or double-click play.bat on Windows)

# Open in the Godot 4 Editor
godot -e --path game
# (Or double-click open-editor.bat on Windows)
```

### Automated Headless Verification Suites
Every CI run executes all four independent verification suites against the repository checkout (`validate-game`) plus a full packaged Linux Desktop export and isolated first-chapter rehearsal (`packaged-rehearsal`), uploading all JSON/Markdown receipts, replay trace, and candidate archive as workflow artifacts:

```powershell
# 1. Boot Smoke Probe across all 6 Acts + 2P Co-Op + Andrew Mode + 2000 OG Mode
godot --headless --audio-driver Dummy --path game -- --smoke-test

# 2. Couch Co-Op Per-Seat Ownership, Wrong-Seat Isolation, Either-Seat Pause & Disconnect/Reassign Oracle
godot --headless --audio-driver Dummy --path game -- --verify-coop --receipt-out=receipts/coop_receipt.json

# 3. 1.0x Playable Chapter Receipt + Negative-Twin Locked Gate + Act 1 Hover/Wheelie Encounter + Isolated Museum Mode
godot --headless --audio-driver Dummy --path game -- --verify-chapter --seed=20000728 --receipt-dir=receipts/chapter --save-path=receipts/test_save.cfg

# 4. Cross-Process Save-and-Reopen Verifier (reads save from step 3, checks Title/Stage Select unlocks, Museum isolation, Continue -> Act 2 & corrupt-save recovery)
godot --headless --audio-driver Dummy --path game -- --verify-reopen --save-path=receipts/test_save.cfg --reopen-out=receipts/reopen_receipt.json
```

### Packaged Linux Desktop First-Chapter Rehearsal (Issue #7)
To reproduce the full Linux x86_64 export (`game/export_presets.cfg`), missing-PCK failure check, fresh isolated unpack, cross-process save/reopen, and receipt generation locally on Linux or WSL2:

```bash
bash scripts/rehearse_packaged_linux.sh --out-dir /tmp/packaged-rehearsal
```

See [docs/RELEASE_REHEARSAL.md](docs/RELEASE_REHEARSAL.md) for evidence class separation (`repo_fixture` vs `packaged_synthetic_input` vs `real_controller`), provenance separation, and release gating rules.

### Optional: Generate Custom 2026+ Deluxe SFX via ElevenLabs
OG 2000 Mode stays locked to the authentic July 2000 WAVs; 2026+ Deluxe Mode auto-loads any generated `.mp3` cues in `game/assets/sfx_deluxe/`:

```powershell
$env:ELEVENLABS_API_KEY = "sk_your_key_here"
python scripts/generate_elevenlabs_sfx.py
godot --headless --path game --import
```

---

## Documentation & Archive
- [docs/LORE_AND_WORLD.md](docs/LORE_AND_WORLD.md) — Canon Planet Simia-9 Lore & World Bible
- [docs/GAME_DESIGN_2026.md](docs/GAME_DESIGN_2026.md) — 2026+ Mechanics, Game-Feel, Controller & Roadmap Spec
- [docs/ARCHIVE_2000_ANALYSIS.md](docs/ARCHIVE_2000_ANALYSIS.md) — Forensic Analysis of the July 28, 2000 DigiPen Build
- [docs/AUDIO_AND_ELEVENLABS.md](docs/AUDIO_AND_ELEVENLABS.md) — Dual Audio Architecture & ElevenLabs Cue Sheet
- [docs/RELEASE_REHEARSAL.md](docs/RELEASE_REHEARSAL.md) - Packaged Linux First-Chapter Rehearsal & Release Qualification Spec
- `archive-2000/` — Complete untouched July 2000 DigiPen camp source, VC++ 6.0 project, `Frodo.exe`, BMPs, cut 3200px levels, `weapons.cpp`, and WAVs

## Original July 2000 DigiPen Crew
**Andrew Piper** (Lead Programmer) · **Brennen Jones** (Programmer) · **Nick Seal** (Menu Screen Art & `weapons.cpp`) · **Raj Foro** (Frodo & Background Art) · **Russ Malloy** (Monkey Art) · **Alistar L. B. Patrick** (Game Tester)
