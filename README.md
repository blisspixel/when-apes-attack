# When Apes Attack (2026+ Edition) — Project Frodo

[![CI](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml/badge.svg)](https://github.com/blisspixel/when-apes-attack/actions/workflows/ci.yml)

A **Godot 4.7** passion-project revival of **When Apes Attack** (*Project Frodo*) — originally built in one frantic week at **DigiPen Summer Computer Camp in July 2000** — expanded into a full 5-act 2026+ run-and-gun action game while preserving the original July 28, 2000 game inside a crash-safe, playable Windows 98 Museum Mode.

> **Canon Lore:** Your escape pod crash-landed on **Planet Simia-9** (the Alien Monkey Planet). You're in a jetpack-powered wheelchair. The locals bleed neon-green Radioactive Potassium Plasma and evaporate in ghostly blue flames. Fight across all 5 restored biomes — from the Crash-Site Jungle to **Inside the Banana Plant (*Bananalator 336*)** and up into low-gravity Outer Space — to overthrow **KING BANANALATOR** and steal a starship home.

![Main Title Menu](docs/screenshots/01-title-menu.png)

---

## Screenshots

| Act 1: Crash Site — Monkey Jungle | Act 4: Inside the Banana Plant (*Bananalator 336*) |
| :---: | :---: |
| ![Act 1 Jungle](docs/screenshots/02-act1-jungle.png) | ![Act 4 Banana Plant](docs/screenshots/03-act4-banana-plant.png) |

| Final Act: Space Citadel vs. KING BANANALATOR | 100% Faithful July 2000 OG Mode (`Frodo.exe`) |
| :---: | :---: |
| ![Act 5 Boss](docs/screenshots/04-act5-boss.png) | ![OG 2000 Mode](docs/screenshots/05-og-2000-mode.png) |

---

## Highlights (2000 Archive → 2026+ Edition)

- **Wheelchair-Fu Movement:** Momentum roll, **Wheelie Dash (`Shift` / `LB` / `LT`)** with i-frames and ape-ramming, **Jetpack Hover (`Hold Space` / `A`)** with mid-air kill-refuel, Shotgun downward rocket-jumps, Minigun reverse-kite recoil, and **Banana Parrying** (shoot enemy thrown bananas mid-air to blast them back!).
- **Nick Seal's 4 Cut Weapons (`archive-2000/weapons.cpp`):** `[1]` Pistol '101', `[2]` Ape-Shredder Shotgun, `[3]` 300-Round Bananagun Minigun, `[4]` 999-Volt Piercing Rail Lasergun.
- **All 5 Restored Campaign Acts:** Crash-Site Jungle → Deep Alien Forest → Neo-Simian Future City → Outside (*"DOG POOP MAKES ME CRY"* sign) & Inside the Banana Plant (conveyor belts + 3 **Bananalator 336** Power Cores) → Low-Gravity Space Banana Citadel vs. 3-phase **KING BANANALATOR**.
- **Bananalator Scrap Shop:** Spend Golden Bananas between acts on 8 wheelchair/weapon upgrades (*Twin Jet-Boosters, Explosive Green Brains, Ricochet Rounds, Turbo Wheelchair Tires, Vampiric Spokes, Overclocked Arsenal, Titanium Chassis, Orbital Wheel-Slam*).
- **Full Modern Controller & QoL Support:** Twin-stick 360° aiming, tuned haptic rumble, optional ±12° aim assist, focus-navigable menus, screen shake slider, hitstop toggle, CRT scanline shader toggle, and `F11` fullscreen.
- **100% Faithful, Crash-Safe 2000 OG Mode:** Exact 640×480 / 20 FPS Windows 98 recreation of July 28, 2000 `Frodo.exe` down to its quirks and strictly original July 2000 mic-recorded WAVs (fixing the `Bullets[3]` overflow crash and adding gamepad & skippable-screen support).
- **Dual Audio Packs + Optional ElevenLabs SFX:** Plays the original 4 July 2000 WAVs (finally giving the unused `healthup.wav` a home!) layered with a 4-track procedural Chiptune-Punk OST — plus a ready-to-run ElevenLabs SFX generator for bespoke 2026+ audio.
- **Secret Easter Egg:** Try typing `andrew` anywhere in-game.

---

## Controls

| Action | Keyboard + Mouse | Gamepad (Xbox / PS / Steam Deck) |
| :--- | :--- | :--- |
| **Move** | `A` / `D` | Left Stick or D-Pad |
| **Jump / Hold Jetpack** | `Space` or `W` | `A` (Cross) |
| **Wheelie Dash / Ram** | `Shift` | `LB` (L1) or `LT` (L2) |
| **Brake / Air-Slam** | `S` | `B` (Circle) |
| **Aim & Shoot** | Mouse Cursor + Left Click *or* Arrow Keys | Right Stick (360°) + `RT` (R2) |
| **Switch Weapons** | `1`–`4` or Mouse Wheel | `RB` (R1) / `Y` (Next), `X` (Prev) |
| **Pause / Fullscreen** | `P` / `Esc` · `F11` / `Alt+Enter` | `Start` |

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

# Run headless automated smoke test across all 5 Acts + Boss + OG Mode
godot --headless --path game -- --smoke-test
```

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
- `archive-2000/` — Complete untouched July 2000 DigiPen camp source, VC++ 6.0 project, `Frodo.exe`, BMPs, cut 3200px levels, `weapons.cpp`, and WAVs

## Original July 2000 DigiPen Crew
**Andrew Piper** (Lead Programmer) · **Brennen Jones** (Programmer) · **Nick Seal** (Menu Screen Art & `weapons.cpp`) · **Raj Foro** (Frodo & Background Art) · **Russ Malloy** (Monkey Art) · **Alistar L. B. Patrick** (Game Tester)
