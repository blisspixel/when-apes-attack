# WHEN APES ATTACK (2026+ Edition) — Game Design & Feel Bible

This document captures the design principles turning a rough 1-week July 2000 camp wave shooter into a tight, replayable, genuinely exhilarating 2026+ 2D action platformer & run-and-gun.

---

## 1. Core Design Pillars

### Pillar 1: "Wheelchair-Fu" — Make the Absurd Premise the Best Mechanic
Rather than treating Frodo's wheelchair as a static sprite box, every movement verb celebrates being **a rocket-powered maniac on wheels**:
- **Momentum + Brake (`S` / `B`):** Rolling carries smooth inertia; holding Brake on the floor anchors your tires against weapon recoil.
- **Coyote Time (120ms) & Jump Buffering (120ms):** Platforming feels snappy and forgiving (inspired by *Celeste*).
- **Jetpack Hover + Aerial Kill-Refuel (`Hold Space` / `A`):** Jetpack fuel drains steadily in the air, recharges rapidly on the ground, and **every mid-air kill immediately refunds 30% fuel** — creating an addictive *Ultrakill / Downwell* sky-juggling flow state.
- **Wheelie Dash (`Shift` / `LB` / `LT`):** Grants brief invulnerability frames (i-frames), pops Frodo into a tilted wheelie with cyan afterimages, and **rams monkeys for 36 damage + heavy launch** (healing +10 HP with *Vampiric Spokes*).
- **Recoil as Mobility:** Downward Shotgun blasts rocket-jump Frodo higher; Minigun recoil skates him backward while mowing down pursuing swarms.

### Pillar 2: High-Feedback Arcade Juice (Without Visual Mud)
Inspired by *Metal Slug*, *Broforce*, *Pizza Tower*, and *Nuclear Throne*:
- **Hitstop (30–90ms micro-freeze):** Triggered on Wheelie Rams, Banana Parries, Bananalator Core blasts, and Boss phase breaks — never on weak chips so combat never feels sluggish.
- **Damped Trauma Camera Shake:** Squared trauma falloff (`trauma² * 18px`) scaled by the user's **Screen Shake Intensity** QoL slider (0%–100%).
- **Readable MS-Paint-Punk Silhouettes:** Original hand-drawn thick black outlines are preserved in `hit_flash.gdshader`, so even palette-tinted Cyber Apes and Bomber Apes pop cleanly against busy 2000 backgrounds.
- **Banana Parrying:** Shooting an enemy's thrown spinning banana mid-air reverses it into a cyan high-speed projectile that blasts apes for 45 damage and awards `+75 BANANA PARRY!`.

### Pillar 3: Risk-Reward Escalation & Replayability
- **Style & Combo Meter (`D → C → B → A → S → APE-SHIT!`):** Decays after 3.6s without a kill; ramps score multiplier up to `4.0×` and subtly boosts music tempo at `10+` combo.
- **Bananalator Scrap Shop (Light Roguelite Progression):** Enemies drop Golden Bananas; between acts Frodo spends them on 8 distinct wheelchair/weapon mutations (*Twin Jet-Boosters, Explosive Green Brains, Ricochet Rounds, Turbo Wheelchair Tires, Vampiric Spokes, Overclocked Arsenal, Titanium Chassis, Orbital Wheel-Slam*).
- **Two Distinct, Clearly Separated Ways to Play:**
  - **2026+ Modern Remake (Deluxe Mode):** Full 6-act campaign (Acts 1–5 + Final Act 6 Boss), 1P & 2P Couch Co-Op, Stage Select, Endless Horde, Scrap Shop Upgrades, Twin-Stick/Mouse 360° aiming, Per-Seat Haptics, Comic Cutscenes, Lore Terminals, and Deluxe Audio.
  - **July 2000 Historical Original Archive (2000 Camp Museum Mode):** Isolated 100% faithful 640×480 / 20 FPS Windows 98 recreation of `Frodo.exe` — crash-proofed, controller-playable, strictly locked to the original July 2000 WAVs, and never mutating 2026+ campaign progress or checkpoints.

---

## 2. Modern 2026+ Controller & Ergonomics Spec

| Action | Keyboard + Mouse | Modern Gamepad (Xbox / PS / Steam Deck) |
| :--- | :--- | :--- |
| **Move** | `A` / `D` | Left Stick or D-Pad |
| **Jump / Hold Jetpack** | `Space` or `W` | `A` (Cross) |
| **Wheelie Dash / Ram** | `Shift` | `LB` (L1) or `LT` (L2) |
| **Brake / Air-Slam** | `S` | `B` (Circle) |
| **Aim** | Mouse Cursor (360°) or Arrow Keys (8-way) | Right Stick (360°) |
| **Fire** | Left Mouse or Arrow Keys | `RT` (R2) or Right Stick Tilt |
| **Switch Weapons** | `1`–`4`, `Q` / `E`, or Mouse Wheel | `RB` (R1) / `Y` (Next), `X` (Prev) · Team Arsenal |
| **Pause** | `P` or `Esc` | `Start` (Menu/Options · Either Seat) |
| **Fullscreen** | `F11` or `Alt+Enter` | Settings Menu |

### Controller Polish & Per-Seat Couch Co-Op Ownership
- **Per-Seat Controller Ownership (`SeatInput`):** Seat 0 (P1) and Seat 1 (P2) bind explicitly to arbitrary Godot joypad device IDs (not hardcoded to `0` and `1`), enforcing strict wrong-seat isolation across gameplay movement, shooting, weapon cycling, cutscenes, and pause/modal overlays while keeping P2 shared keyboard (`I/J/K/L + U/O`) intact.
- **Either-Seat Pause & Disconnect/Reassign Flow:** Either active seat can pause via `Start`, displaying which seat paused alongside the current seat ownership summary (`P1: PAD #X · P2: PAD #Y`). If an assigned pad disconnects mid-run, the game automatically pauses and opens a disconnect/reassign prompt where pressing any button on an unassigned controller reclaims the seat (blocking theft by the other seat's controller) or lets players continue on keyboard.
- **Per-Seat Haptic Rumble (`Input.start_joy_vibration`):** Tuned weak/strong motor pulses routed to each player's assigned controller per weapon, dash ram, damage taken, and Boss ground slams (toggleable in Settings).
- **Gentle Aim Assist (Optional QoL):** When aiming with Right Stick or 8-way Arrows, softly bends shots within ±12° toward nearby enemies or destructible targets so gamepad play feels just as lethal as mouse aim.
- **Deterministic Focus Navigation:** Every menu, Stage Select, Scrap Shop card, Settings row, and Pause overlay defines explicit focus neighbors and auto-focuses for seamless zero-mouse navigation.

---

## 3. Quality-of-Life (QoL), Act 1 Onboarding & Verification Architecture
- **Recoverable Act 1 Hover & Wheelie Teaching Encounter (`act1_encounter.gd`):** Placed directly along Act 1's opening ground clearing (`x = 280..860`), pairing a cycling *Crash-Site Plasma Vent* (teaches Jetpack Hover) with a *Banana-Shock Barrier* (teaches Wheelie Dash i-frame breaches). Both draw live physics-derived preview arcs/lanes computed directly from `player.gd` constants and deliver non-lethal, zero-softlock solid-ground knockback on mis-timed attempts.
- **Persistent Settings & Stats (`user://when_apes_attack_save.cfg`):** High score, best combo, campaign checkpoint, discovered lore, master/SFX/music volumes, screen shake slider (0–100%), hitstop toggle, rumble toggle, aim assist toggle, CRT scanline toggle, audio pack selector (`2026+ Deluxe` vs `2000 Original Mic`), and fullscreen toggle. Supports `--save-path=` and `--seed=` CLI overrides for isolated reproducible runs.
- **Dynamic Control Hints:** Automatically switches on-screen hints between Keyboard/Mouse and Gamepad based on the last active seat input device.
- **Crash-Free 2000 OG Preservation:** Keeps every beloved July 2000 quirk (20 FPS tick, constant muzzle flash, first-jump height bug, supersonic level-up monkeys, strict bullet boxes, one-sided hurtbox) while eliminating the `Bullets[3]` out-of-bounds crash and making Controls/Credits screens skippable on click or button press.
- **Verification Receipts & Scope Separation:** Automated checks intentionally separate five distinct layers of evidence:
  1. **Boot Smoke Probe (`--smoke-test`):** Fast headless load check across all 6 Acts, 2P Co-Op, Andrew Mode, and 2000 Museum Mode (does not claim playable completion).
  2. **Co-Op Ownership Oracle (`--verify-coop`):** Real input-pipeline verification of synthetic non-0/1 per-seat ownership, wrong-seat isolation, either-seat pause, and disconnect/reassign flow; emits `coop_receipt.json` (physical hardware testing remains tracked separately).
  3. **Playable Chapter Receipt (`--verify-chapter`):** Deterministic 1.0x real-input playthrough verifying the Negative Twin (cannot skip Act 1 locked exit gate), Act 1 Hover/Wheelie teaching beats + recovery/repeat, Act 1 objective + mid-boss + Scrap Shop -> Act 2 progression, and isolated July 2000 Museum entry/return; emits `chapter_receipt.json`, `chapter_receipt.md`, and `chapter_replay.json`.
  4. **Cross-Process Save-and-Reopen + Packaged Rehearsal (`--verify-reopen` + `scripts/rehearse_packaged_linux.sh`):** Boots a fresh process from Title against the saved checkpoint, verifies persisted Act 2 unlock / Act 1 clear / Continue Campaign / zero Museum save contamination / corrupt-save recovery, and qualifies an exported Linux Desktop (`x86_64`) candidate archive from a fresh isolated unpack including missing-PCK failure proof (`docs/RELEASE_REHEARSAL.md`).
  5. **Human Fun Verdict & Historical Fidelity:** Automated receipts never substitute for human playtest fun judgment or physical controller testing, and July 2000 historical fidelity and asset provenance remain separate gates.

---

## 4. Roadmap Status

### Shipped (v0.1 – v0.3)
- **Full 6-Act Campaign + Bonus Biome:** Acts 1–4 restored from July 2000 backgrounds, Act 5 *Orbital Banana Elevator*, and Final Act 6 *Space Banana Citadel* vs. 3-phase *KING BANANALATOR*.
- **Local 2-Player Couch Co-Op:** *TURBO-CHAIR P2* with per-seat controller ownership, either-seat pause, disconnect/reassign prompt, shared keyboard fallback, dynamic midpoint/zoom camera, and Proximity Team Revives.
- **Act Mid-Bosses & Bananalator 336 Overdrive:** Unique mid-bosses across Acts 1–5 (*Palm-Cannon Silverback*, *Vine-Stalker Mecha-Chimp*, *Cyber-Ape Hover-Tank*, *Bananalator 336 Overdrive*, *Orbital Elevator Warden*).
- **Comic Cutscenes, Lore Terminals & Act 1 Teaching Encounter:** Skippable MS-Paint-Punk story beats, 5 hidden Simia-9 Lore Terminals, and the recoverable Act 1 Hover/Wheelie teaching clearing.
- **Automated Verification Receipts & Packaged Linux Rehearsal in CI:** Headless boot smoke probe, Co-Op ownership/pause oracle, deterministic 1.0x playable chapter receipts + replay traces, cross-process save-and-reopen verification (`--verify-reopen`), and full Linux Desktop (`x86_64`) packaged first-chapter rehearsal (`game/export_presets.cfg`, `scripts/rehearse_packaged_linux.sh`, `docs/RELEASE_REHEARSAL.md`) archived on every CI run.

### Post-v0.3 Roadmap
- **ElevenLabs Deluxe SFX Pack (`#1`):** Generate, audition, and ship the 13 bespoke `game/assets/sfx_deluxe/*.mp3` cues (keeping 2000 Museum Mode strictly locked to the original July 2000 WAVs).
- **Destructible Cover & Environmental Traps:** Collapsing palm bridges, Future City laser gates, and Banana Vat acid spills.
- **Additional Export Presets & Explicitly Approved Store Publish:** Windows `.exe` / Steam Deck / HTML5 web export presets, physical controller playtest sign-off, provenance sign-off, and a separate explicitly approved itch.io publish step.
