# When Apes Attack (2026+ Edition) — Project Frodo

A 2026+ Godot 4 passion-project revival of **When Apes Attack** (*Project Frodo*), originally built in one frantic week at DigiPen Summer Computer Camp in **July 2000**.

> **Canon Lore:** Your escape pod crash-landed on **Planet Simia-9** (the Alien Monkey Planet). You're in a jetpack-powered wheelchair. The locals bleed neon-green brains and evaporate in ghostly blue flames. Fight across all 5 cut levels — from the Crash-Site Jungle to Inside the Banana Plant (*Bananalator 336*) and up into low-gravity Outer Space — to defeat **KING BANANALATOR** and steal a starship home.

---

## Original July 2000 DigiPen Crew
- **Andrew Piper** — Lead Programmer *(psst... try typing `andrew` in-game)*
- **Brennen Jones** — Programmer
- **Nick Seal** — Menu Screen Art & unshipped `weapons.cpp`
- **Raj Foro** — Frodo & Background Art
- **Russ Malloy** — Monkey Art
- **Alistar L. B. Patrick** — Game Tester

## What's Inside This Repo
- `archive-2000/` — The untouched July 2000 camp source code, VC++ 6.0 project, compiled `Frodo.exe` (July 28, 2000), BMPs, cut 3200px backgrounds, `weapons.cpp`, and mic-recorded WAVs.
- `docs/` — Studio-grade Lore Bible (`LORE_AND_WORLD.md`), 2026+ Game Feel & Controller Design Doc (`GAME_DESIGN_2026.md`), July 2000 Forensic Notes (`ARCHIVE_2000_ANALYSIS.md`), and ElevenLabs Audio Production Guide (`AUDIO_AND_ELEVENLABS.md`).
- `scripts/build-assets.ps1` — Repeatable asset extractor that composites Win32 GDI AND-masks into spotless transparent PNG sprites and extracts the flexing/roaring boss sprites.
- `scripts/generate_elevenlabs_sfx.py` — Optional zero-dependency ElevenLabs Sound Effects API generator (`POST /v1/sound-generation`) for bespoke 2026+ Deluxe SFX (OG 2000 Mode stays 100% locked to the original mic-recorded WAVs!).
- `game/` — The **Godot 4.7** 2026+ remaster featuring:
  - **Wheelchair-Fu Movement + Modern Twin-Stick Controller Support:** Momentum roll, **Wheelie Dash (`Shift` / `LB` / `LT`)** with i-frames & ape-ramming, **Jetpack Hover (`Hold Space` / `A`)** with mid-air kill-refuel, Shotgun downward rocket-jumps, Minigun reverse-kite recoil, 360° mouse / right-stick aim, gentle aim assist, haptic rumble, and full gamepad menu navigation.
  - **Nick Seal's 4 Weapons (`weapons.cpp`):** `1` Pistol '101', `2` Ape-Shredder Shotgun, `3` 300-Round Bananagun Minigun, `4` 999-Volt Piercing Lasergun.
  - **All 5 Restored Stages:** Monkey Jungle → Deep Alien Forest → Neo-Simian Future City → Inside the Banana Plant (*DOG POOP MAKES ME CRY* sign + conveyor belts + 3 *Bananalator 336* power cores) → Low-Gravity Space Banana Citadel vs. 3-phase **KING BANANALATOR**.
  - **Between-Stage Bananalator Scrap Shop:** 8 Wheelchair upgrades purchased with Golden Bananas.
  - **Dual Audio Packs & 2026+ QoL Settings:** Switch between `2026+ Deluxe` (auto-loads ElevenLabs SFX when generated, with synth/hybrid fallback) and `2000 Classic Mic WAVs`, plus screen shake slider, hitstop toggle, rumble toggle, aim assist toggle, CRT scanlines, and `F11` fullscreen.
  - **100% Faithful 2000 OG Mode:** Exact 640×480 / 20 FPS Win98 recreation of `Frodo.exe` down to its quirks and strictly original WAVs — crash-proofed, skippable menus, and gamepad-playable.

## How to Run
```powershell
# Launch immediately in Godot 4.7+
godot --path C:\github\when-apes-attack\game

# Or open in the Godot Editor to edit scenes, shaders, and levels
godot -e --path C:\github\when-apes-attack\game
```
